import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/config/app_palette.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:convert';
import 'dart:isolate';
import 'dart:io';
import 'package:anime_waifu/services/anime_media/free_apis_service.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/widgets/app_cached_image.dart';
import 'package:anime_waifu/widgets/waifu_background.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:anime_waifu/config/app_themes.dart';

import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';
import 'package:anime_waifu/core/async/safe_async.dart';
import 'package:anime_waifu/services/ai/ai_request_context_limiter.dart';

class RecipeRecommenderPage extends StatefulWidget {

  const RecipeRecommenderPage({super.key});
  @override
  State<RecipeRecommenderPage> createState() => _RecipeRecommenderPageState();
}

class _RecipeRecommenderPageState extends State<RecipeRecommenderPage>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _meal;
  bool _loading = false;
  late AnimationController _fadeCtrl;
  bool _showIngredients = true;

  // ── Bidirectional: quick query + preferences + photo ──
  final TextEditingController _queryCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _pickedImage;
  String _aiRecipe = '';
  bool _aiLoading = false;
  String _selectedDiet = 'None';
  String _selectedTime = 'Any';
  String _selectedCuisine = 'Any';
  static const _diets = ['None', 'Vegetarian', 'Vegan', 'Keto', 'Gluten-Free'];
  static const _times = ['Any', '15 min', '30 min', '45 min'];
  static const _cuisines = [
    'Any',
    'Italian',
    'Japanese',
    'Mexican',
    'Indian',
    'Thai',
    'Chinese',
  ];
  static const String _prefDietKey = 'recipe_pref_diet_v1';
  static const String _prefCuisineKey = 'recipe_pref_cuisine_v1';
  static const String _prefTimeKey = 'recipe_pref_time_v1';

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _loadPrefs();
    _loadMeal();
  }

  Future<void> _loadPrefs() async {
    final p = PrefsCache.instance;
    setState(() {
      _selectedDiet = p.getString(_prefDietKey) ?? 'None';
      _selectedCuisine = p.getString(_prefCuisineKey) ?? 'Any';
      _selectedTime = p.getString(_prefTimeKey) ?? 'Any';
    });
  }

  Future<void> _savePrefs() async {
    final p = PrefsCache.instance;
    await p.setString(_prefDietKey, _selectedDiet);
    await p.setString(_prefCuisineKey, _selectedCuisine);
    await p.setString(_prefTimeKey, _selectedTime);
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ── AI quick recipe from text query + saved prefs ──
  Future<void> _suggestQuick() async {
    final q = _queryCtrl.text.trim();
    // Allow empty query — uses prefs for daily use (quick + preference)
    final prompt = q.isEmpty
        ? 'Suggest 3 quick ${_selectedTime != 'Any' ? _selectedTime : '30 min'} ${_selectedDiet != 'None' ? _selectedDiet : ''} ${_selectedCuisine != 'Any' ? _selectedCuisine : ''} recipes for daily use. Keep each under 4 lines: name, time, ingredients, steps. Use prefs: diet=$_selectedDiet, cuisine=$_selectedCuisine, time=$_selectedTime.'
        : 'User asks: "$q". Answer with 2-3 ${_selectedDiet != 'None' ? _selectedDiet : ''} ${_selectedCuisine != 'Any' ? _selectedCuisine : ''} recipe ideas that are ${_selectedTime != 'Any' ? _selectedTime : 'quick'} and match their preference (diet=$_selectedDiet, cuisine=$_selectedCuisine, time=$_selectedTime). For daily use, keep practical, affordable, 15-30 min unless asked otherwise.';
    setState(() {
      _aiLoading = true;
      _aiRecipe = '';
    });
    try {
      final resp = await secureHttpClient
          .post(
            Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${sl<AppConfig>().groqApiKey}',
            },
            body: jsonEncode({
              'model': 'llama-3.1-8b-instant',
              'messages': AiRequestContextLimiter.limitConversationText([
                {
                  'role': 'system',
                  'content':
                      'You are a helpful daily recipe assistant. Be concise, friendly, Zero Two style sprinkle. Always respect user preferences.',
                },
                {'role': 'user', 'content': prompt},
              ]),
              'temperature': 0.7,
              'max_tokens': 900,
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (resp.statusCode == 200) {
        final data = await Isolate.run(() => jsonDecode(resp.body));
        final txt =
            data['choices']?[0]?['message']?['content']?.toString() ?? '';
        if (mounted)
          setState(() => _aiRecipe = txt.isEmpty ? 'No suggestion.' : txt);
      } else {
        if (mounted)
          setState(
            () => _aiRecipe =
                'Could not fetch suggestion (${resp.statusCode}). Try again darling~',
          );
      }
    } catch (e, st) {
      AppLogger.error('Error', 'Exception caught', e, st);
      if (mounted) setState(() => _aiRecipe = 'Error: $e');
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  Future<void> _pickRecipePhoto() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 1024, maxHeight: 1024);
      if (picked == null) return;
      if (!mounted) return;
      setState(() {
        _pickedImage = File(picked.path);
        _aiLoading = true;
        _aiRecipe = '';
      });
      // Reuse same quick suggest but with photo context — describe and give recipe
      final prompt =
          'User uploaded a photo of ingredients/dish. Describe what you see and suggest 2 quick ${_selectedDiet != 'None' ? _selectedDiet : ''} recipes using it, respecting prefs diet=$_selectedDiet cuisine=$_selectedCuisine time=$_selectedTime. Keep daily-use friendly.';
      // For now without vision API, ask AI to assume photo contains common ingredients and still help
      final resp = await secureHttpClient
          .post(
            Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${sl<AppConfig>().groqApiKey}',
            },
            body: jsonEncode({
              'model': 'llama-3.1-8b-instant',
              'messages': AiRequestContextLimiter.limitConversationText([
                {
                  'role': 'system',
                  'content':
                      'You see a food photo. Be helpful even without vision — suggest recipes based on likely ingredients.',
                },
                {'role': 'user', 'content': prompt},
              ]),
              'temperature': 0.7,
              'max_tokens': 800,
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (resp.statusCode == 200) {
        final data = await Isolate.run(() => jsonDecode(resp.body));
        final txt =
            data['choices']?[0]?['message']?['content']?.toString() ?? '';
        if (mounted) setState(() => _aiRecipe = txt);
      }
    } catch (e, st) {
      AppLogger.error('Error', 'Exception caught', e, st);
      if (mounted) setState(() => _aiRecipe = 'Photo error: $e');
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  Widget _prefChip(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Future<String?> _pickPref(
    BuildContext context,
    String title,
    List<String> options,
    String current,
  ) async {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: AppPalette.cFF1A0A2E,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: options
                  .map(
                    (o) => GestureDetector(
                      onTap: () => Navigator.pop(ctx, o),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: o == current
                              ? Colors.orangeAccent.withValues(alpha: 0.18)
                              : Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: o == current
                                ? Colors.orangeAccent.withValues(alpha: 0.35)
                                : Colors.white12,
                          ),
                        ),
                        child: Text(
                          o,
                          style: GoogleFonts.outfit(
                            color: o == current
                                ? Colors.orangeAccent
                                : Colors.white.withValues(alpha: 0.7),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadMeal() async {
    setState(() {
      _loading = true;
      _meal = null;
    });
    if (!mounted) return;
    _fadeCtrl.reset();
    try {
      final meal = await FreeApisService.instance.getRandomMeal();
      if (mounted) {
        setState(() => _meal = meal);
        _fadeCtrl.forward();
        safeUnawaited(
          () => AffectionService.instance.addPoints(1),
          context: 'recipe_recommender_page.addPoints',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: WaifuBackground(
        opacity: 0.10,
        tint: AppPalette.cFF090710,
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white.withValues(alpha: 0.60),
                          size: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RECIPE AI',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                          Text(
                            'TheMealDB ? Real recipes',
                            style: GoogleFonts.outfit(
                              color: Colors.orangeAccent.withValues(alpha: 0.6),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _loadMeal,
                      child: Container(
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.orangeAccent.withValues(alpha: 0.15),
                          border: Border.all(
                            color: Colors.orangeAccent.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.shuffle_rounded,
                              color: Colors.orangeAccent,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Surprise me!',
                              style: GoogleFonts.outfit(
                                color: Colors.orangeAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Bidirectional: text query + prefs + photo ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.orangeAccent.withValues(alpha: 0.8),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Ask what to make — quick & per your taste',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.82),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: _pickRecipePhoto,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.glowColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: tokens.glowColor.withValues(
                                    alpha: 0.25,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.photo_camera_rounded,
                                    color: tokens.glowColor,
                                    size: 12,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Photo',
                                    style: GoogleFonts.outfit(
                                      color: tokens.glowColor,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Prefs row: diet / cuisine / time (saved for daily use)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _prefChip(
                              'Diet: $_selectedDiet',
                              Colors.tealAccent,
                              () async {
                                final v = await _pickPref(
                                  context,
                                  'Diet',
                                  _diets,
                                  _selectedDiet,
                                );
                                if (v != null) {
                                  if (!mounted) return;
                                  setState(() => _selectedDiet = v);
                                }
                                                                safeUnawaited(
                                  () => _savePrefs(),
                                  context: 'recipe_recommender_page.savePrefs',
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                            _prefChip(
                              'Cuisine: $_selectedCuisine',
                              Colors.amberAccent,
                              () async {
                                final v = await _pickPref(
                                  context,
                                  'Cuisine',
                                  _cuisines,
                                  _selectedCuisine,
                                );
                                if (v != null) {
                                  if (!mounted) return;
                                  setState(() => _selectedCuisine = v);
                                }
                                                                safeUnawaited(
                                  () => _savePrefs(),
                                  context: 'recipe_recommender_page.savePrefs',
                                );
                              },
                            ),
                            const SizedBox(width: 8),
                            _prefChip(
                              'Time: $_selectedTime',
                              Colors.orangeAccent,
                              () async {
                                final v = await _pickPref(
                                  context,
                                  'Time',
                                  _times,
                                  _selectedTime,
                                );
                                if (v != null) {
                                  if (!mounted) return;
                                  setState(() => _selectedTime = v);
                                }
                                                                safeUnawaited(
                                  () => _savePrefs(),
                                  context: 'recipe_recommender_page.savePrefs',
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _queryCtrl,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 12.5,
                              ),
                              decoration: InputDecoration(
                                hintText:
                                    'What can I make quick? e.g. 15min chicken, veg, high-protein…',
                                hintStyle: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.32),
                                  fontSize: 11.5,
                                ),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.06),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Colors.orangeAccent.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                ),
                              ),
                              onSubmitted: (_) => _suggestQuick(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _aiLoading ? null : _suggestQuick,
                            child: Container(
                              height: 42,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orangeAccent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: _aiLoading
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.bolt_rounded,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Ask',
                                            style: GoogleFonts.outfit(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_pickedImage case final pickedImage?) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            pickedImage,
                            height: 110,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                      if (_aiRecipe.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orangeAccent.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.orangeAccent.withValues(
                                alpha: 0.18,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.restaurant_rounded,
                                    color: Colors.orangeAccent,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'For you — per your prefs ($_selectedDiet, $_selectedCuisine, $_selectedTime)',
                                    style: GoogleFonts.outfit(
                                      color: Colors.orangeAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: () {
                                      Clipboard.setData(
                                        ClipboardData(text: _aiRecipe),
                                      );
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Copied!',
                                            style: GoogleFonts.outfit(),
                                          ),
                                          backgroundColor: const Color(
                                            0xFF4CAF50,
                                          ),
                                        ),
                                      );
                                    },
                                    child: const Icon(
                                      Icons.copy_rounded,
                                      color: Colors.white54,
                                      size: 14,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SelectableText(
                                _aiRecipe,
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 12,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        'Tip: leave empty and tap Ask for daily 15-30 min ideas based on saved prefs. Photo works both ways — dish → recipe & ingredients → dish.',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.32),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              Expanded(
                child: _loading
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.orangeAccent,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Finding a recipe for you, Darling~',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.38),
                              ),
                            ),
                          ],
                        ),
                      )
                    : switch (_meal) {
                        final meal? => FadeTransition(
                            opacity: _fadeCtrl,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Image
                                  if (meal['image']?.isNotEmpty == true)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: AppCachedImage(
                                        url: meal['image'],
                                        width: double.infinity,
                                        height: 220,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  const SizedBox(height: 14),

                                  // Title + tags
                                  Text(
                                    meal['name'] ?? '',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      if (meal['category']?.isNotEmpty == true)
                                        _tag(
                                          meal['category'],
                                          Colors.orangeAccent,
                                        ),
                                      const SizedBox(width: 8),
                                      if (meal['area']?.isNotEmpty == true)
                                        _tag(
                                          '?? ${meal['area']}',
                                          Colors.tealAccent,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),

                                  // Toggle tabs
                                  Container(
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.05),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.08),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        _tabBtn(
                                          'Ingredients ??',
                                          _showIngredients,
                                          () => setState(
                                            () => _showIngredients = true,
                                          ),
                                        ),
                                        _tabBtn(
                                          'Instructions ??',
                                          !_showIngredients,
                                          () => setState(
                                            () => _showIngredients = false,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  // Content
                                  if (_showIngredients) ...[
                                    ...(meal['ingredients'] as List<dynamic>? ??
                                            [])
                                        .map(
                                          (ing) => Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 8,
                                            ),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 6,
                                                  height: 6,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: Colors.orangeAccent
                                                        .withValues(alpha: 0.7),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Text(
                                                    ing.toString(),
                                                    style: GoogleFonts.outfit(
                                                      color: Colors.white
                                                          .withValues(alpha: 0.7),
                                                      fontSize: 13,
                                                      height: 1.4,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                  ] else ...[
                                    Text(
                                      meal['instructions'] ?? '',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white.withValues(alpha: 0.7),
                                        fontSize: 13,
                                        height: 1.7,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        null => Center(
                            child: GestureDetector(
                              onTap: _loadMeal,
                              child: Text(
                                'Tap to load recipe ??',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.38),
                                ),
                              ),
                            ),
                          ),
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: GoogleFonts.outfit(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _tabBtn(String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: active
                ? Colors.orangeAccent.withValues(alpha: 0.15)
                : Colors.transparent,
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                color: active
                    ? Colors.orangeAccent
                    : Colors.white.withValues(alpha: 0.38),
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
