import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/core/di/service_locator.dart';
import 'package:anime_waifu/services/ai/ai_chef_service.dart';
import 'package:anime_waifu/utils/o2_haptics.dart';
import 'package:anime_waifu/widgets/app_cached_image.dart';
import 'package:anime_waifu/widgets/chat/markdown_message_body.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';

class AiChefPage extends StatefulWidget {
  const AiChefPage({super.key});
  @override
  State<AiChefPage> createState() => _AiChefPageState();
}

class _AiChefPageState extends State<AiChefPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  final _ingredientsCtrl = TextEditingController();
  final _chefService = AiChefService();
  String _selectedCuisine = AiChefOptions.cuisines.first;
  String _selectedDiet = AiChefOptions.diets.first;
  String _generatedRecipe = '';
  String? _formError;
  bool _loading = false;
  bool? _isOnline;
  ChefCancelToken? _cancelToken;
  int _generationId = 0;

  // U10 — rate-limit cooldown countdown.
  int _rateLimitSeconds = 0;
  Timer? _rateLimitTimer;

  List<AiChefCachedRecipe> _recent = const [];

  // U17 — rotating tappable example prompts.
  int _hintIndex = 0;
  Timer? _hintTimer;

  // U20 — AI dish image step.
  String? _dishImageUrl;
  bool _dishLoading = false;
  String? _dishError;

  late AnimationController _emptyStateCtrl;
  // U11 — controllers AND their CurvedAnimations created once, disposed together.
  final Map<int, AnimationController> _chipBounceCtrls = {};
  final Map<int, CurvedAnimation> _chipCurves = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _emptyStateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _restoreState();
    _checkOnline();
    // U17 — cycle example prompt every 3s.
    _hintTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted) return;
      setState(() {
        _hintIndex = (_hintIndex + 1) % AiChefOptions.examplePrompts.length;
      });
    });
  }

  Future<void> _restoreState() async {
    final prefs = await _chefService.loadPreferences();
    final recent = await _chefService.recentRecipes();
    if (!mounted) return;
    setState(() {
      _selectedCuisine = prefs.cuisine;
      _selectedDiet = prefs.diet;
      _recent = recent;
    });
  }

  Future<void> _checkOnline() async {
    final online = await _chefService.isOnline();
    if (!mounted) return;
    setState(() => _isOnline = online);
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _rateLimitTimer?.cancel();
    _cancelToken?.cancel();
    _ingredientsCtrl.dispose();
    // U6 — stop the repeating controller before disposing (memory leak fix).
    _emptyStateCtrl.stop();
    _emptyStateCtrl.dispose();
    for (final ctrl in _chipBounceCtrls.values) {
      ctrl.dispose();
    }
    for (final curve in _chipCurves.values) {
      curve.dispose();
    }
    super.dispose();
  }

  CurvedAnimation _getChipCurve(int index) {
    _chipBounceCtrls.putIfAbsent(
      index,
      () => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 400),
      ),
    );
    return _chipCurves.putIfAbsent(
      index,
      () => CurvedAnimation(
        parent: _chipBounceCtrls[index]!,
        curve: Curves.easeOutBack,
      ),
    );
  }

  AnimationController _getChipCtrl(int index) {
    _getChipCurve(index);
    return _chipBounceCtrls[index]!;
  }

  void _startRateLimitCooldown(int seconds) {
    _rateLimitTimer?.cancel();
    setState(() => _rateLimitSeconds = seconds);
    _rateLimitTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_rateLimitSeconds <= 1) {
        t.cancel();
        setState(() => _rateLimitSeconds = 0);
      } else {
        setState(() => _rateLimitSeconds--);
      }
    });
  }

  Future<void> _generateRecipe() async {
    // U5 — reject empty / special-characters-only submissions.
    final validation =
        AiChefService.validateIngredients(_ingredientsCtrl.text);
    if (validation != null) {
      // U19 — warning haptic on validation failure.
      unawaited(O2Haptics.warning());
      setState(() => _formError = validation);
      return;
    }
    setState(() => _formError = null);

    // U16 — offline detection before allowing Generate press.
    if (!await _chefService.isOnline()) {
      if (!mounted) return;
      setState(() => _isOnline = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: // TODO(i18n): You appear to be offline. Reconnect and retry.
Text('You appear to be offline. Reconnect and retry.'),
        ),
      );
      return;
    }

    final generation = ++_generationId;
    final token = ChefCancelToken();
    _cancelToken = token;
    final request = AiChefRequest(
      ingredients: _ingredientsCtrl.text.trim(),
      cuisine: _selectedCuisine,
      diet: _selectedDiet,
    );
    setState(() {
      _loading = true;
      _generatedRecipe = '';
      _dishImageUrl = null;
      _dishError = null;
      _isOnline = true;
    });

    try {
      final recipe = await _chefService.generateRecipe(
        request,
        apiKey: sl<AppConfig>().groqApiKey,
        cancelToken: token,
      );
      // U12 — a cancelled/superseded response never writes state.
      if (!mounted || token.isCancelled || generation != _generationId) {
        return;
      }
      setState(() {
        _generatedRecipe = recipe;
        _loading = false;
      });
      // U19 — success haptic when generation finishes.
      O2Haptics.success();
      final recent = await _chefService.recentRecipes();
      if (!mounted) return;
      setState(() => _recent = recent);
    } on AiChefException catch (e, st) {
      if (!mounted || generation != _generationId) return;
      setState(() => _loading = false);
      if (e.isCancelled) {
        // U12 — user stop is not an error surface.
        setState(() => _generatedRecipe = '');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: // TODO(i18n): Generation stopped.
Text('Generation stopped.')),
        );
      } else if (e.isRateLimited) {
        // U10 — countdown on the Generate button.
        final wait = e.retryAfterSeconds ?? 15;
        _startRateLimitCooldown(wait);
        setState(() => _generatedRecipe = 'Error: ${e.message}');
      } else {
        setState(() => _generatedRecipe = 'Error: ${e.message}');
      }
    } catch (e, st) {
      if (!mounted || generation != _generationId) return;
      setState(() {
        _loading = false;
        _generatedRecipe = 'Error: $e';
      });
    }
  }

  // U12 — explicit Stop Generation via the cancel token + generation id.
  void _stopGeneration() {
    _cancelToken?.cancel();
    _generationId++;
    if (mounted) setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: // TODO(i18n): Request stopped.
Text('Request stopped.')),
    );
  }

  Future<void> _generateDishImage() async {
    if (_generatedRecipe.isEmpty || _dishLoading) return;
    setState(() {
      _dishLoading = true;
      _dishError = null;
    });
    try {
      // U20 — reuse the app's ImageGenService; never block the recipe.
      final result =
          await AiChefService.generateDishImage(_generatedRecipe);
      if (!mounted) return;
      setState(() {
        _dishLoading = false;
        if (result != null) {
          _dishImageUrl = result.url;
        } else {
          _dishError = 'Dish image unavailable — the recipe still works.';
        }
      });
    } catch (_, st) {
      if (!mounted) return;
      setState(() {
        _dishLoading = false;
        _dishError = 'Dish image unavailable — the recipe still works.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // AutomaticKeepAliveClientMixin
    final tokens = context.appTokens;
    final theme = Theme.of(context);
    final disableAnims = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(tokens, theme),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildIngredientInput(tokens, theme),
                      const SizedBox(height: 10),
                      _buildQuickIngredients(tokens, theme),
                      const SizedBox(height: 10),
                      // U17 — tappable rotating example prompts.
                      _buildExamplePrompts(tokens, theme),
                      const SizedBox(height: 10),
                      _buildSelectors(tokens, theme),
                      const SizedBox(height: 12),
                      PremiumButton(
                        text: _loading
                            ? 'Cooking up...'
                            : _rateLimitSeconds > 0
                                ? 'Retry in ${_rateLimitSeconds}s'
                                : 'Generate Recipe',
                        icon: _loading ? null : Icons.restaurant,
                        isLoading: _loading,
                        onPressed: (_loading ||
                                _rateLimitSeconds > 0 ||
                                _isOnline == false)
                            ? null
                            : _generateRecipe,
                        width: double.infinity,
                      ),
                      // U16 — offline hint under the CTA.
                      if (_isOnline == false) ...[
                        const SizedBox(height: 6),
                        // TODO(i18n): You appear to be offline — generation is paused until you reconnect.
Text(
                          'You appear to be offline — generation is paused until you reconnect.',
                          style: GoogleFonts.outfit(
                            color: theme.colorScheme.error,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      if (_loading) ...[
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton.icon(
                            onPressed: _stopGeneration,
                            icon: const Icon(Icons.stop_circle_outlined,
                                size: 18),
                            label: const // TODO(i18n): Stop Generation
Text('Stop Generation'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      // U7 — animate recipe output height, clipped, no-anim aware.
                      AnimatedSize(
                        duration: disableAnims
                            ? Duration.zero
                            : const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        alignment: Alignment.topCenter,
                        child: ClipRect(
                          child: _generatedRecipe.isNotEmpty
                              ? _buildRecipeOutput(tokens, theme)
                              : const SizedBox.shrink(),
                        ),
                      ),
                      if (_generatedRecipe.isNotEmpty)
                        _buildDishImage(tokens, theme),
                      if (_recent.isNotEmpty && !_loading)
                        _buildRecent(tokens, theme),
                      if (_generatedRecipe.isEmpty && !_loading)
                        _buildEmptyState(tokens, theme),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppDesignTokens tokens, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: tokens.onSurface,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.restaurant, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          // TODO(i18n): AI Chef
Text(
            'AI Chef',
            style: GoogleFonts.outfit(
              color: tokens.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIngredientInput(AppDesignTokens tokens, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(4),
          child: TextField(
            controller: _ingredientsCtrl,
            maxLines: 3,
            maxLength: 500,
            style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
            decoration: InputDecoration(
              hintText:
                  'Enter ingredients, e.g. chicken, garlic, rice, soy sauce',
              hintStyle: GoogleFonts.outfit(
                color: tokens.textMuted,
                fontSize: 13,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(12),
              counterText: '',
            ),
          ),
        ),
        if (_formError != null) ...[
          const SizedBox(height: 6),
          Text(
            _formError!,
            style: GoogleFonts.outfit(
              color: theme.colorScheme.error,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildQuickIngredients(AppDesignTokens tokens, ThemeData theme) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: List.generate(AiChefOptions.quickIngredients.length, (i) {
        final ingredient = AiChefOptions.quickIngredients[i];
        final bounceCtrl = _getChipCtrl(i);
        // U11 — prebuilt CurvedAnimation created once.
        final curved = _chipCurves[i]!;
        // U8 — semantic, focusable, 48dp tap target.
        return Semantics(
          button: true,
          label: 'Add $ingredient to ingredients',
          child: AnimatedBuilder(
            animation: curved,
            builder: (context, child) {
              final bounceScale = 1.0 + sin(curved.value * pi) * 0.15;
              return Transform.scale(scale: bounceScale, child: child);
            },
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  bounceCtrl.forward(from: 0);
                  final current = _ingredientsCtrl.text;
                  _ingredientsCtrl.text = current.isEmpty
                      ? ingredient
                      : '$current, $ingredient';
                  // U8/U19 — selection feedback.
                  O2Haptics.tap();
                },
                child: Ink(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14, // ~48dp combined with text height
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: // TODO(i18n): + $ingredient
Text(
                    '+ $ingredient',
                    style: GoogleFonts.outfit(
                      color: theme.colorScheme.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  // U17 — cross-fading, tappable example prompts that fill the field.
  Widget _buildExamplePrompts(AppDesignTokens tokens, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // TODO(i18n): Try an idea:
Text(
          'Try an idea:',
          style: GoogleFonts.outfit(
            color: tokens.textMuted,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 400),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: ActionChip(
            key: ValueKey<int>(_hintIndex),
            label: Text(
              AiChefOptions.examplePrompts[
                  _hintIndex % AiChefOptions.examplePrompts.length],
              style: GoogleFonts.outfit(fontSize: 12),
            ),
            onPressed: () {
              _ingredientsCtrl.text =
                  AiChefOptions.examplePrompts[_hintIndex];
              O2Haptics.tap();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSelectors(AppDesignTokens tokens, ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: _dropdown(
            'Cuisine',
            _selectedCuisine,
            AiChefOptions.cuisines,
            (v) {
              if (v == null) return;
              setState(() => _selectedCuisine = v);
              unawaited(_chefService.savePreferences(cuisine: v));
            },
            tokens,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _dropdown(
            'Diet',
            _selectedDiet,
            AiChefOptions.diets,
            (v) {
              if (v == null) return;
              setState(() => _selectedDiet = v);
              unawaited(_chefService.savePreferences(diet: v));
            },
            tokens,
          ),
        ),
      ],
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> items,
    Function(String?) onChanged,
    AppDesignTokens tokens,
  ) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 10),
          ),
          DropdownButton<String>(
            value: items.contains(value) ? value : items.first,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: const Color(0xFF1A0025),
            style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 13),
            items: items
                .map((i) => DropdownMenuItem(value: i, child: Text(i)))
                .toList(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildRecent(AppDesignTokens tokens, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        // TODO(i18n): Recent recipes
Text(
          'Recent recipes',
          style: GoogleFonts.outfit(
            color: tokens.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final entry in _recent.take(5))
              Semantics(
                button: true,
                label: 'Restore ${entry.title}',
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _generatedRecipe = entry.recipe;
                      _dishImageUrl = null;
                      _selectedCuisine = entry.cuisine;
                      _selectedDiet = entry.diet;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: tokens.textMuted.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      entry.title.length > 28
                          ? '${entry.title.substring(0, 27)}…'
                          : entry.title,
                      style: GoogleFonts.outfit(
                        color: tokens.onSurface,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDishImage(AppDesignTokens tokens, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        if (_dishImageUrl == null)
          OutlinedButton.icon(
            onPressed: _dishLoading ? null : _generateDishImage,
            icon: _dishLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.image_outlined, size: 18),
            label: Text(
              _dishLoading ? 'Plating…' : 'Generate dish image',
              style: GoogleFonts.outfit(fontSize: 13),
            ),
          )
        else
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // TODO(i18n): 🍽️ AI dish preview
Text(
                      '🍽️ AI dish preview',
                      style: GoogleFonts.outfit(
                        color: tokens.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Regenerate image',
                      onPressed: _generateDishImage,
                      icon: Icon(
                        Icons.refresh,
                        color: tokens.textMuted,
                        size: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  // U20 — cached image widget with graceful error fallback.
                  child: AppCachedImage(
                    url: _dishImageUrl!,
                    width: double.infinity,
                    height: 220,
                  ),
                ),
              ],
            ),
          ),
        if (_dishError != null) ...[
          const SizedBox(height: 6),
          Text(
            _dishError!,
            style: GoogleFonts.outfit(
              color: tokens.textMuted,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyState(AppDesignTokens tokens, ThemeData theme) {
    return AnimatedBuilder(
      animation: _emptyStateCtrl,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    for (int i = 0; i < 8; i++)
                      Transform.translate(
                        offset: Offset(
                          sin(_emptyStateCtrl.value * 2 * pi + i * pi / 4) *
                              50,
                          cos(_emptyStateCtrl.value * 2 * pi + i * pi / 4) *
                              35,
                        ),
                        child: Opacity(
                          opacity: 0.12 +
                              0.08 *
                                  sin(_emptyStateCtrl.value * 2 * pi + i),
                          child: Text(
                            const [
                              '🍳',
                              '🍕',
                              '🍣',
                              '🌮',
                              '🥗',
                              '🍜',
                              '🍰',
                              '🥘',
                            ][i],
                            style: const TextStyle(fontSize: 28),
                          ),
                        ),
                      ),
                    Icon(
                      Icons.restaurant,
                      size: 48,
                      color: tokens.textMuted.withValues(alpha: 0.5),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // TODO(i18n): Ready to cook!
Text(
                  'Ready to cook!',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                // TODO(i18n): Add ingredients and let the AI chef work its magic
Text(
                  'Add ingredients and let the AI chef work its magic',
                  style: GoogleFonts.outfit(
                    color: tokens.textMuted.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecipeOutput(AppDesignTokens tokens, ThemeData theme) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.95 + value * 0.05,
          child: Opacity(opacity: value, child: child),
        );
      },
      child: GlassCard(
        glow: true,
        glowColor: LauncherColors.orange,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                LauncherColors.orange.withValues(alpha: 0.04),
                const Color(0xFFFF6B35).withValues(alpha: 0.02),
                Colors.transparent,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // TODO(i18n): 🍳 Generated Recipe
Text(
                    '🍳 Generated Recipe',
                    style: GoogleFonts.outfit(
                      color: tokens.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(
                        ClipboardData(text: _generatedRecipe),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: // TODO(i18n): Recipe copied!
Text(
                            'Recipe copied!',
                            style: GoogleFonts.outfit(),
                          ),
                          backgroundColor: const Color(0xFF4CAF50),
                        ),
                      );
                    },
                    child: Icon(
                      Icons.copy,
                      color: tokens.textMuted,
                      size: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // U13 — reusable markdown body (selectable/copyable).
              MarkdownMessageBody(
                data: _generatedRecipe,
                fontSize: 14,
                textColor: tokens.onSurface,
                selectable: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
