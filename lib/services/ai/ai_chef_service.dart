/// U2/U3 — Typed request model + dedicated AI Chef service.
///
/// Owns all networking for [AiChefPage] so the widget never touches
/// `http` directly: timeout handling (U1), typed request body (U2),
/// recipe caching (U4), ingredient validation (U5), 429 handling (U10),
/// cancellation (U12), API-key validation (U14), persisted
/// preferences (U15), offline detection (U16) and dish-image prompts (U20).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:anime_waifu/core/api_config.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/connectivity_service.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/services/utilities_core/image_gen_service.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';
import 'package:anime_waifu/services/ai/kilo_gateway_service.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// U18 — Configurable constant lists (single source of truth for the page).
abstract final class AiChefOptions {
  static const List<String> cuisines = [
    'Any',
    'Italian',
    'Japanese',
    'Mexican',
    'Indian',
    'Thai',
    'Chinese',
    'Mediterranean',
    'Korean',
  ];
  static const List<String> diets = [
    'None',
    'Vegetarian',
    'Vegan',
    'Keto',
    'Gluten-Free',
    'Low-Carb',
  ];
  static const List<String> quickIngredients = [
    'Chicken',
    'Rice',
    'Pasta',
    'Eggs',
    'Tofu',
    'Salmon',
    'Beef',
    'Shrimp',
  ];

  /// U17 — Rotating example prompts shown as tappable chips.
  static const List<String> examplePrompts = [
    'quick 15-min pasta',
    'high-protein breakfast',
    'vegan dinner under 400 kcal',
    'creamy garlic chicken',
    '30-minute ramen',
  ];
}

/// U2 — Strongly typed recipe request (replaces manual JSON in the widget).
class AiChefRequest {
  const AiChefRequest({
    required this.ingredients,
    this.cuisine = 'Any',
    this.diet = 'None',
    this.servings,
  });

  final String ingredients;
  final String cuisine;
  final String diet;
  final int? servings;

  Map<String, Object?> _body(String model, {required bool groq}) => {
    'model': model,
    'messages': AiRequestContextLimiter.limitConversationText([
      {
        'role': 'system',
        'content':
            'You are a professional chef. Generate detailed recipes with '
            'clear steps, ingredients list, cooking times, and tips. '
            'Format with emojis and clear sections.',
      },
      {
        'role': 'user',
        'content':
            'Create a $cuisine recipe'
            '${diet != 'None' ? ' ($diet)' : ''}'
            '${servings != null ? ' for $servings servings' : ''} '
            'using these ingredients: ${ingredients.trim()}',
      },
    ]),
    'temperature': 0.6,
    if (groq) 'max_completion_tokens': 1500 else 'max_tokens': 1500,
  };

  /// Serializes to the Kilo `/chat/completions` body.
  Map<String, Object?> toKiloBody({String? model}) =>
      _body(model ?? KiloGatewayService.defaultModel, groq: false);

  /// Serializes to the Groq `/chat/completions` body (the default path).
  Map<String, Object?> toGroqBody({String? model}) =>
      _body(model ?? ApiConfig.defaultModel, groq: true);
}

/// U2 — Tolerant parser for the LLM's recipe payload.
///
/// The Groq chat envelope is not schema-enforced: models may wrap JSON in
/// markdown fences, add a preamble, omit fields, or answer with plain
/// markdown. This parser accepts all of those and always returns a typed
/// [ChefRecipeResponse] or throws a clear [AiChefException].
class ChefRecipeResponse {
  const ChefRecipeResponse({required this.recipe, this.title, this.notes});

  final String recipe;
  final String? title;
  final String? notes;

  /// Parses the raw `content` string of a chat completion message.
  static ChefRecipeResponse parse(String content) {
    var text = content.trim();
    if (text.isEmpty) {
      throw const AiChefException(
        'The chef returned an empty recipe. Please try again.',
      );
    }
    // Strip a leading fenced block wrapper if the whole thing is fenced.
    final fenced = RegExp(r'^```(?:json|markdown)?\s*([\s\S]*?)\s*```$');
    final fenceMatch = fenced.firstMatch(text);
    if (fenceMatch != null) text = (fenceMatch.group(1) ?? '').trim();

    // Try JSON when the payload looks like a JSON object anywhere in the text.
    final braceStart = text.indexOf('{');
    final jsonCandidate = (braceStart != -1)
        ? text.substring(braceStart, text.lastIndexOf('}') + 1)
        : null;
    if (jsonCandidate != null && jsonCandidate.length > 2) {
      final map = decodeAiOutput(jsonCandidate);
      if (map['error'] != true) {
        final recipeField =
            _asString(map['recipe']) ??
            _asString(map['markdown']) ??
            _asString(map['content']) ??
            _asString(map['text']) ??
            _asString(map['answer']);
        if (recipeField != null && recipeField.trim().isNotEmpty) {
          return ChefRecipeResponse(
            recipe: recipeField.trim(),
            title: _asString(map['title']) ?? _asString(map['name']),
            notes: _asString(map['notes']) ?? _asString(map['tips']),
          );
        }
      }
    }
    // Also accept JSON wrapped in ``` fences embedded mid-text.
    final fenceAnywhere = RegExp(r'```(?:json)?\s*([\s\S]*?)```');
    final inner = fenceAnywhere.firstMatch(content)?.group(1)?.trim();
    if (inner != null && inner.isNotEmpty && inner != text) {
      final map = decodeAiOutput(inner);
      if (map['error'] != true) {
        final recipeField =
            _asString(map['recipe']) ??
            _asString(map['markdown']) ??
            _asString(map['content']);
        if (recipeField != null && recipeField.trim().isNotEmpty) {
          return ChefRecipeResponse(
            recipe: recipeField.trim(),
            title: _asString(map['title']),
            notes: _asString(map['notes']),
          );
        }
      }
    }
    return ChefRecipeResponse(recipe: text);
  }

  /// C54 — Decodes AI output JSON.
  /// Wraps `jsonDecode` in a `try...catch (e, stackTrace)` block catching `FormatException`.
  /// If caught, returns a fallback map `{ "error": true }`.
  static Map<String, dynamic> decodeAiOutput(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return {'error': true};
    } on FormatException catch (e) {
      AppLogger.warn('AiChef', 'Failed to parse AI output JSON: $e');
      return {'error': true};
    } catch (e) {
      return {'error': true};
    }
  }

  /// C54 — Alias for [decodeAiOutput].
  static Map<String, dynamic> parseAiJson(String raw) => decodeAiOutput(raw);

  static String? _asString(Object? v) {
    if (v is String) return v;
    if (v is num || v is bool) return v.toString();
    return null;
  }

  /// Tolerantly extracts the assistant message from a raw Groq
  /// `/chat/completions` response body (missing/wrong-typed fields → null).
  static String? parseGroqContent(String body) {
    try {
      final data = jsonDecode(body);
      if (data is! Map) return null;
      final choices = data['choices'];
      if (choices is! List || choices.isEmpty) return null;
      final first = choices.first;
      if (first is! Map) return null;
      final message = first['message'];
      if (message is! Map) return null;
      final content = message['content'];
      return content is String ? content : null;
    } catch (e) {
      return null;
    }
  }
}

/// U12 — Lightweight cancellation token (no dio dependency).
class ChefCancelToken {
  bool _cancelled = false;
  final List<void Function()> _listeners = [];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final l in List.of(_listeners)) {
      try {
        l();
      } catch (e, st) {
        AppLogger.error('Error', '', e, st);
      }
    }
  }

  void addListener(void Function() listener) => _listeners.add(listener);
  void removeListener(void Function() listener) => _listeners.remove(listener);

  void throwIfCancelled() {
    if (_cancelled) throw const AiChefException.cancelled();
  }
}

/// Typed failure for recipe generation (U10 distinguishes rate limiting).
class AiChefException implements Exception {
  const AiChefException(
    this.message, {
    this.isRateLimited = false,
    this.isCancelled = false,
    this.isRetryable = false,
    this.retryAfterSeconds,
  });

  const AiChefException.cancelled()
    : message = 'Generation stopped.',
      isRateLimited = false,
      isCancelled = true,
      isRetryable = false,
      retryAfterSeconds = null;

  final String message;
  final bool isRateLimited;
  final bool isCancelled;
  final bool isRetryable;
  final int? retryAfterSeconds;

  @override
  String toString() => 'AiChefException: $message';
}

/// One cached recipe entry (U4).
class AiChefCachedRecipe {
  const AiChefCachedRecipe({
    required this.title,
    required this.recipe,
    required this.cuisine,
    required this.diet,
  });

  final String title;
  final String recipe;
  final String cuisine;
  final String diet;

  Map<String, String> toJson() => {
    'title': title,
    'recipe': recipe,
    'cuisine': cuisine,
    'diet': diet,
  };

  static AiChefCachedRecipe? fromJson(Map<String, dynamic> json) {
    final recipe = json['recipe']?.toString();
    if (recipe == null || recipe.isEmpty) return null;
    return AiChefCachedRecipe(
      title: json['title']?.toString() ?? 'Recipe',
      recipe: recipe,
      cuisine: json['cuisine']?.toString() ?? 'Any',
      diet: json['diet']?.toString() ?? 'None',
    );
  }
}

/// U3 — Dedicated service owning all AI Chef I/O (UI performs no network).
class AiChefService {
  AiChefService({http.Client? client}) : _client = client;

  final http.Client? _client;

  static const String _kRecentKey = 'ai_chef_recent_recipes_v1';
  // U15 — reuse the recipe_recommender_page preference namespace so both
  // screens share dietary/cuisine selections.
  static const String _kDietKey = 'recipe_pref_diet_v1';
  static const String _kCuisineKey = 'recipe_pref_cuisine_v1';
  static const int _kMaxCached = 20;
  static const int _kMaxIngredientsLength = 500;

  // Degraded in-memory store when PrefsCache is unavailable (U4).
  static final List<AiChefCachedRecipe> _memoryRecent = [];
  static final Map<String, String> _memoryPrefs = {};

  /// Matches letters/digits across Latin + CJK scripts.
  static final RegExp _kContentChar = RegExp(
    r'[A-Za-z0-9\u00C0-\u024F\u1E00-\u1EFF\u3040-\u30FF\u4E00-\u9FFF]',
  );

  /// U5 — Returns an error message when [raw] is not submittable, else null.
  static String? validateIngredients(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Please enter at least one ingredient.';
    if (trimmed.length > _kMaxIngredientsLength) {
      return 'Too long — keep ingredients under $_kMaxIngredientsLength characters.';
    }
    if (_kContentChar.allMatches(trimmed).length < 2) {
      return 'Add real ingredients — special characters alone won’t cook.';
    }
    return null;
  }

  /// U16 — Cheap pre-flight connectivity check via [ConnectivityService].
  Future<bool> isOnline() => ConnectivityService.instance.isOnline;

  /// U4 — resolve PrefsCache or fall back to the in-memory store.
  Future<SharedPreferences?> _prefs() async {
    try {
      return await PrefsCache.ensureInitialized();
    } catch (e, st) {
      AppLogger.error('AiChef', 'PrefsCache unavailable, using memory', e, st);
      return null;
    }
  }

  /// Generates a recipe via Groq by default, falling back to the keyless
  /// Kilo gateway when no Groq key is configured (or `AI_PROVIDER=kilo`).
  ///
  /// Throws [AiChefException] for validation (U5/U14), timeouts (U1/U9),
  /// socket errors (U1), rate limiting (U10) and cancellation (U12).
  Future<String> generateRecipe(
    AiChefRequest request, {
    String apiKey = '',
    String? apiUrl,
    ChefCancelToken? cancelToken,
    Duration? timeout,
  }) async {
    final validation = validateIngredients(request.ingredients);
    if (validation != null) throw AiChefException(validation);
    cancelToken?.throwIfCancelled();

    // U12 — a per-request client we can close on cancel (no dio available).
    final client = _client ?? CertificatePinningClient();
    final ownsClient = _client == null;
    void onCancel() => client.close();
    cancelToken?.addListener(onCancel);

    final config = AppConfig();
    final groqKey = apiKey.trim().isNotEmpty
        ? apiKey.trim()
        : config.groqApiKey.trim();
    final useGroq = groqKey.isNotEmpty && !config.preferKiloGateway;
    final uri = Uri.parse(
      useGroq
          ? config.aiApiUrl
          : KiloGatewayService.instance.effectiveBaseUrl,
    );
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (useGroq) 'Authorization': 'Bearer $groqKey',
    };
    final requestBody = useGroq
        ? request.toGroqBody(model: config.aiModel)
        : request.toKiloBody();
    // U9 — app-wide configurable timeout (ApiConfig.chefTimeout).
    final limit = timeout ?? ApiConfig.chefTimeout;

    try {
      http.Response? _resp;
      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          _resp = await client
              .post(uri, headers: headers, body: jsonEncode(requestBody))
              .timeout(limit);
          break;
        } on TimeoutException {
          if (attempt == 3) rethrow;
          await Future.delayed(Duration(seconds: 1 << (attempt - 1)));
        } on SocketException {
          if (attempt == 3) rethrow;
          await Future.delayed(Duration(seconds: 1 << (attempt - 1)));
        }
      }
      final resp = _resp!;
      cancelToken?.throwIfCancelled();

      // U10 — explicit 429 handling with Retry-After support.
      if (resp.statusCode == 429) {
        final retryAfter = parseRetryAfter(resp.headers);
        throw AiChefException(
          retryAfter != null
              ? 'Rate limited — retry in ${retryAfter}s.'
              : 'Rate limited — please wait a moment and retry.',
          isRateLimited: true,
          isRetryable: true,
          retryAfterSeconds: retryAfter,
        );
      }
      // U10 — 5xx retryable, other 4xx non-retryable with a clear message.
      if (resp.statusCode >= 500 && resp.statusCode < 600) {
        throw AiChefException(
          'Recipe server error (HTTP ${resp.statusCode}) — retryable. Please try again in a moment.',
          isRetryable: true,
        );
      }
      if (resp.statusCode >= 400 && resp.statusCode < 500) {
        throw AiChefException(
          resp.statusCode == 401 || resp.statusCode == 403
              ? 'The recipe service rejected the API key (HTTP ${resp.statusCode}). Check your key in Settings.'
              : 'Recipe request rejected (HTTP ${resp.statusCode}). Check the request and try again.',
        );
      }
      if (resp.statusCode != 200) {
        throw AiChefException(
          'Recipe request failed (HTTP ${resp.statusCode}). Please try again.',
        );
      }

      final content = ChefRecipeResponse.parseGroqContent(resp.body);
      if (content == null || content.trim().isEmpty) {
        throw const AiChefException(
          'The chef returned an empty recipe. Please try again.',
        );
      }
      final recipe = ChefRecipeResponse.parse(content).recipe;
      await saveRecipe(request, recipe);
      return recipe;
    } on AiChefException {
      rethrow;
    } on TimeoutException catch (e, st) {
      // U1 — timeout surfaced with its own message.
      AppLogger.error('AiChef', 'Recipe request timed out', e, st);
      throw const AiChefException(
        'The request timed out. Check your connection and try again.',
        isRetryable: true,
      );
    } on SocketException catch (e, st) {
      // U1 — socket errors get a friendly offline message.
      AppLogger.error('AiChef', 'Socket error during recipe request', e, st);
      throw const AiChefException(
        'No connection — you appear to be offline. Reconnect and retry.',
        isRetryable: true,
      );
    } on http.ClientException catch (e, st) {
      if (cancelToken?.isCancelled == true) {
        AppLogger.error('AiChef', 'Request aborted by user', e, st);
        throw const AiChefException.cancelled();
      }
      AppLogger.error('AiChef', 'HTTP client error', e, st);
      throw AiChefException('Network error: ${e.message}');
    } catch (e, st) {
      if (cancelToken?.isCancelled == true) {
        throw const AiChefException.cancelled();
      }
      AppLogger.error('AiChef', 'Unexpected recipe error', e, st);
      throw AiChefException('Something went wrong: $e');
    } finally {
      cancelToken?.removeListener(onCancel);
      if (ownsClient) client.close();
    }
  }

  /// U10 — Retry-After parsing helper (seconds or HTTP-date, case-insensitive).
  static int? parseRetryAfter(Map<String, String> headers) {
    String? raw;
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'retry-after') {
        raw = entry.value;
        break;
      }
    }
    if (raw == null) return null;
    final seconds = int.tryParse(raw.trim());
    if (seconds != null) return seconds < 0 ? 0 : seconds;
    try {
      final when = HttpDate.parse(raw);
      final delta = when.difference(DateTime.now().toUtc()).inSeconds;
      return delta < 0 ? 0 : delta;
    } catch (e) {
      return null;
    }
  }

  /// U4 — Persists a generated recipe (most-recent-first, capped at 20).
  Future<void> saveRecipe(AiChefRequest request, String recipe) async {
    try {
      final prefs = await _prefs();
      final raw =
          prefs?.getStringList(_kRecentKey) ??
          _memoryRecent.map((e) => jsonEncode(e.toJson())).toList();
      final entries = <AiChefCachedRecipe?>[
        AiChefCachedRecipe(
          title: recipeTitle(recipe),
          recipe: recipe,
          cuisine: request.cuisine,
          diet: request.diet,
        ),
        for (final item in raw)
          () {
            try {
              final d = jsonDecode(item);
              if (d is Map) {
                return AiChefCachedRecipe.fromJson(
                  Map<String, dynamic>.from(d),
                );
              }
            } catch (_) { /* skip corrupt stored entry; keep defaults */ }
            return null;
          }(),
      ].whereType<AiChefCachedRecipe>().take(_kMaxCached).toList();
      final seen = <String>{};
      final unique = entries.where((e) => seen.add(e.recipe)).toList();
      if (prefs != null) {
        await prefs.setStringList(
          _kRecentKey,
          unique.map((e) => jsonEncode(e.toJson())).toList(),
        );
      } else {
        _memoryRecent
          ..clear()
          ..addAll(unique);
      }
    } catch (e, st) {
      AppLogger.error('AiChef', 'Failed to cache recipe', e, st);
    }
  }

  /// U4 — Returns cached recipes, newest first.
  Future<List<AiChefCachedRecipe>> recentRecipes() async {
    try {
      final prefs = await _prefs();
      if (prefs == null) return List.unmodifiable(_memoryRecent);
      final raw = prefs.getStringList(_kRecentKey) ?? <String>[];
      return raw
          .map((item) {
            try {
              final d = jsonDecode(item);
              if (d is Map) {
                return AiChefCachedRecipe.fromJson(
                  Map<String, dynamic>.from(d),
                );
              }
            } catch (e) {
              return null;
            }
            return null;
          })
          .whereType<AiChefCachedRecipe>()
          .toList();
    } catch (e, st) {
      AppLogger.error('AiChef', 'Failed to load cached recipes', e, st);
      return const [];
    }
  }

  /// U15 — Restores persisted cuisine/diet selections (shared namespace).
  Future<({String cuisine, String diet})> loadPreferences() async {
    final fallback = (
      cuisine: AiChefOptions.cuisines.first,
      diet: AiChefOptions.diets.first,
    );
    try {
      final prefs = await _prefs();
      if (prefs == null) {
        return (
          cuisine: _memoryPrefs[_kCuisineKey] ?? fallback.cuisine,
          diet: _memoryPrefs[_kDietKey] ?? fallback.diet,
        );
      }
      return (
        cuisine: prefs.getString(_kCuisineKey) ?? fallback.cuisine,
        diet: prefs.getString(_kDietKey) ?? fallback.diet,
      );
    } catch (e) {
      return fallback;
    }
  }

  /// U15 — Persists cuisine/diet so re-selection isn't required.
  Future<void> savePreferences({String? cuisine, String? diet}) async {
    try {
      final prefs = await _prefs();
      if (prefs == null) {
        if (cuisine != null) _memoryPrefs[_kCuisineKey] = cuisine;
        if (diet != null) _memoryPrefs[_kDietKey] = diet;
        return;
      }
      if (cuisine != null) await prefs.setString(_kCuisineKey, cuisine);
      if (diet != null) await prefs.setString(_kDietKey, diet);
    } catch (e, st) {
      AppLogger.error('AiChef', 'Failed to persist preferences', e, st);
    }
  }

  /// Derives a short title from the first meaningful recipe line.
  static String recipeTitle(String recipe) {
    for (final line in const LineSplitter().convert(recipe)) {
      final clean = line.replaceAll(RegExp(r'[#*_>`\-!]'), '').trim();
      if (clean.length >= 3) {
        return clean.length > 60 ? '${clean.substring(0, 57)}…' : clean;
      }
    }
    return 'Saved recipe';
  }

  /// U20 — Builds the dish-image prompt for the current recipe via
  /// [ImageGenService] (the app's existing image API).
  static String dishImagePrompt(String recipe) {
    final title = recipeTitle(recipe);
    return '$title, plated gourmet dish, professional food photography, '
        'warm cinematic lighting, appetizing, high detail';
  }

  /// U20 — Generates the dish image using the shared [ImageGenService].
  static Future<ImageGenResult?> generateDishImage(String recipe) =>
      ImageGenService.generateImage(dishImagePrompt(recipe));

  /// C54 — Decodes AI output JSON.
  /// Wraps `jsonDecode` in a `try...catch (e, stackTrace)` block catching `FormatException`.
  /// If caught, returns a fallback map `{ "error": true }`.
  static Map<String, dynamic> decodeAiOutput(String raw) =>
      ChefRecipeResponse.decodeAiOutput(raw);

  /// C54 — Alias for [decodeAiOutput].
  static Map<String, dynamic> parseAiJson(String raw) =>
      ChefRecipeResponse.decodeAiOutput(raw);
}
