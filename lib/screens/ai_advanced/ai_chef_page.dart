import 'package:anime_waifu/core/di/service_locator.dart';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/widgets/premium_ui_kit.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/constants.dart';
import 'package:anime_waifu/core/app_config.dart';
import 'package:anime_waifu/services/security/certificate_pinning_client.dart';

class AiChefPage extends StatefulWidget {
  const AiChefPage({super.key});
  @override
  State<AiChefPage> createState() => _AiChefPageState();
}

class _AiChefPageState extends State<AiChefPage> with TickerProviderStateMixin {
  final _ingredientsCtrl = TextEditingController();
  String _selectedCuisine = 'Any';
  String _selectedDiet = 'None';
  String _generatedRecipe = '';
  bool _loading = false;

  late AnimationController _emptyStateCtrl;
  final Map<int, AnimationController> _chipBounceCtrls = {};

  static const _cuisines = ['Any', 'Italian', 'Japanese', 'Mexican', 'Indian', 'Thai', 'Chinese', 'Mediterranean', 'Korean'];
  static const _diets = ['None', 'Vegetarian', 'Vegan', 'Keto', 'Gluten-Free', 'Low-Carb'];
  static const _quickIngredients = ['Chicken', 'Rice', 'Pasta', 'Eggs', 'Tofu', 'Salmon', 'Beef', 'Shrimp'];

  @override
  void initState() {
    super.initState();
    _emptyStateCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  }

  @override
  void dispose() {
    _ingredientsCtrl.dispose();
    _emptyStateCtrl.dispose();
    for (final ctrl in _chipBounceCtrls.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  AnimationController _getChipBounceCtrl(int index) {
    _chipBounceCtrls.putIfAbsent(index, () => AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    ));
    return _chipBounceCtrls[index]!;
  }

  Future<void> _generateRecipe() async {
    if (_ingredientsCtrl.text.trim().isEmpty) return;
    setState(() {
      _loading = true;
      _generatedRecipe = '';
    });

    try {
      final resp = await secureHttpClient.post(
        Uri.parse(ApiConfig.groqChatUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${sl<AppConfig>().groqApiKey}'
        },
        body: jsonEncode({
          'model': 'openai/gpt-oss-120b',
          'messages': [
            {'role': 'system', 'content': 'You are a professional chef. Generate detailed recipes with clear steps, ingredients list, cooking times, and tips. Format with emojis and clear sections.'},
            {'role': 'user', 'content': 'Create a $_selectedCuisine recipe ${_selectedDiet != 'None' ? '($_selectedDiet)' : ''} using these ingredients: ${_ingredientsCtrl.text.trim()}'}
          ],
          'temperature': 0.6,
          'max_tokens': 1500,
        }),
      ).timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (mounted) setState(() => _generatedRecipe = data['choices']?[0]?['message']?['content'] ?? 'No recipe generated.');
      }
    } catch (e) {
      if (mounted) setState(() => _generatedRecipe = 'Error: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [tokens.panelMuted, tokens.panel, tokens.panelMuted]),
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
                      _buildSelectors(tokens, theme),
                      const SizedBox(height: 12),
                      PremiumButton(text: _loading ? 'Cooking up...' : 'Generate Recipe', icon: _loading ? null : Icons.restaurant, isLoading: _loading, onPressed: _loading ? null : _generateRecipe, width: double.infinity),
                      const SizedBox(height: 16),
                      if (_generatedRecipe.isNotEmpty) _buildRecipeOutput(tokens, theme),
                      if (_generatedRecipe.isEmpty && !_loading) _buildEmptyState(tokens, theme),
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
          IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.arrow_back_ios_new, color: tokens.onSurface, size: 20)),
          const SizedBox(width: 8),
          Icon(Icons.restaurant, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text('AI Chef', style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 20, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildIngredientInput(AppDesignTokens tokens, ThemeData theme) {
    return GlassCard(
      padding: const EdgeInsets.all(4),
      child: TextField(
        controller: _ingredientsCtrl,
        maxLines: 3,
        style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Enter your ingredients...\n\nExample: chicken, garlic, rice, soy sauce',
          hintStyle: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 13),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(12),
        ),
      ),
    );
  }

  Widget _buildQuickIngredients(AppDesignTokens tokens, ThemeData theme) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: List.generate(_quickIngredients.length, (i) {
        final ingredient = _quickIngredients[i];
        final bounceCtrl = _getChipBounceCtrl(i);
        return GestureDetector(
          onTap: () {
            bounceCtrl.forward(from: 0);
            final current = _ingredientsCtrl.text;
            _ingredientsCtrl.text = current.isEmpty ? ingredient : '$current, $ingredient';
            HapticFeedback.lightImpact();
          },
          child: AnimatedBuilder(
            animation: bounceCtrl,
            builder: (context, child) {
              final bounceScale = 1.0 + sin(bounceCtrl.value * pi) * 0.15;
              return Transform.scale(
                scale: bounceScale,
                child: child,
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
              ),
              child: Text('+ $ingredient', style: GoogleFonts.outfit(color: theme.colorScheme.primary, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSelectors(AppDesignTokens tokens, ThemeData theme) {
    return Row(
      children: [
        Expanded(child: _dropdown('Cuisine', _selectedCuisine, _cuisines, (v) => setState(() => _selectedCuisine = v!), tokens)),
        const SizedBox(width: 12),
        Expanded(child: _dropdown('Diet', _selectedDiet, _diets, (v) => setState(() => _selectedDiet = v!), tokens)),
      ],
    );
  }

  Widget _dropdown(String label, String value, List<String> items, Function(String?) onChanged, AppDesignTokens tokens) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 10)),
          DropdownButton<String>(
            value: value,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: const Color(0xFF1A0025),
            style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 13),
            items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
            onChanged: onChanged,
          ),
        ],
      ),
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
                          sin(_emptyStateCtrl.value * 2 * pi + i * pi / 4) * 50,
                          cos(_emptyStateCtrl.value * 2 * pi + i * pi / 4) * 35,
                        ),
                        child: Opacity(
                          opacity: 0.12 + 0.08 * sin(_emptyStateCtrl.value * 2 * pi + i),
                          child: Text(
                            ['🍳', '🍕', '🍣', '🌮', '🥗', '🍜', '🍰', '🥘'][i],
                            style: const TextStyle(fontSize: 28),
                          ),
                        ),
                      ),
                    Icon(Icons.restaurant, size: 48, color: tokens.textMuted.withValues(alpha: 0.5)),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Ready to cook!', style: GoogleFonts.outfit(color: tokens.textMuted, fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('Add ingredients and let the AI chef work its magic', style: GoogleFonts.outfit(color: tokens.textMuted.withValues(alpha: 0.7), fontSize: 12)),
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
      duration: const Duration(milliseconds: 600),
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
                  Text('🍳 Generated Recipe', style: GoogleFonts.outfit(color: tokens.onSurface, fontWeight: FontWeight.w700, fontSize: 16)),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: _generatedRecipe));
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Recipe copied!', style: GoogleFonts.outfit()), backgroundColor: const Color(0xFF4CAF50)));
                    },
                    child: Icon(Icons.copy, color: tokens.textMuted, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(_generatedRecipe, style: GoogleFonts.outfit(color: tokens.onSurface, fontSize: 14, height: 1.6)),
            ],
          ),
        ),
      ),
    );
  }
}
