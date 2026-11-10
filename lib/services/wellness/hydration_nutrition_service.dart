import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:anime_waifu/core/constants.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';

/// 💧 Hydration & Nutrition Tracking Service
///
/// Voice-logged meals and water intake with nutritional analysis.
class HydrationNutritionService {
  HydrationNutritionService._();
  static final HydrationNutritionService instance =
      HydrationNutritionService._();

  final List<NutritionLog> _nutritionLogs = [];
  final List<HydrationLog> _hydrationLogs = [];

  int _totalMealsLogged = 0;
  int _totalWaterIntakeMl = 0;
  DateTime? _lastAnalysis;

  static const String _storageKey = 'hydration_nutrition_v1';
  static const int _maxHistory = 365; // 1 year of data

  // V20 — user-configurable goals (persisted via PrefsKeys, edited in UI).
  static const int defaultWaterGoalMl = 2500;
  static const int defaultCalorieGoalKcal = 2000;

  /// Current user-configured daily water goal (ml).
  int getWaterGoalMl() {
    try {
      return PrefsCache.instance.getInt(PrefsKeys.hydrationGoalMl) ??
          defaultWaterGoalMl;
    } catch (e) {
      return defaultWaterGoalMl;
    }
  }

  /// Current user-configured daily calorie goal (kcal).
  int getCalorieGoalKcal() {
    try {
      return PrefsCache.instance.getInt(PrefsKeys.calorieGoalKcal) ??
          defaultCalorieGoalKcal;
    } catch (e) {
      return defaultCalorieGoalKcal;
    }
  }

  /// Persist user-configured goals (clamped to sane ranges).
  Future<void> setGoals({int? waterMl, int? calorieKcal}) async {
    try {
      if (waterMl != null) {
        await PrefsCache.instance.setInt(
          PrefsKeys.hydrationGoalMl,
          waterMl.clamp(500, 5000),
        );
      }
      if (calorieKcal != null) {
        await PrefsCache.instance.setInt(
          PrefsKeys.calorieGoalKcal,
          calorieKcal.clamp(800, 5000),
        );
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[HydrationNutrition] Goal save error: $e');
    }
  }

  Future<void> initialize() async {
    await _loadData();
    if (kDebugMode)
      AppLogger.debug(
        'Auto',
        '[HydrationNutrition] Initialized with $_totalMealsLogged meals logged',
      );
  }

  /// Log a meal via voice input (simplified - in reality would use NLP to parse)
  Future<void> logMeal({
    required String description,
    required int calories,
    required double protein,
    required double carbs,
    required double fat,
    required double fiber,
    required double sugar,
  }) async {
    final log = NutritionLog(
      timestamp: DateTime.now(),
      description: description,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: fiber,
      sugar: sugar,
    );

    _nutritionLogs.insert(0, log);
    if (_nutritionLogs.length > _maxHistory) {
      _nutritionLogs.removeLast();
    }

    _totalMealsLogged++;
    _lastAnalysis = DateTime.now();

    await _saveData();

    if (kDebugMode)
      AppLogger.debug(
        'Auto',
        '[HydrationNutrition] Meal logged: $description ($calories cal)',
      );
  }

  /// Log water intake
  Future<void> logWaterIntake(int amountMl, [DateTime? timestamp]) async {
    if (amountMl <= 0) return;

    final log = HydrationLog(timestamp: timestamp ?? DateTime.now(), amountMl: amountMl);

    _hydrationLogs.insert(0, log);
    if (_hydrationLogs.length > _maxHistory) {
      _hydrationLogs.removeLast();
    }

    _totalWaterIntakeMl += amountMl;
    _lastAnalysis = DateTime.now();

    await _saveData();

    if (kDebugMode)
      AppLogger.debug(
        'Auto',
        '[HydrationNutrition] Water logged: $amountMl ml',
      );
  }

  String getNutritionInsights() {
    if (_nutritionLogs.isEmpty) {
      return 'Start logging your meals to get nutrition insights!';
    }

    final today = DateTime.now();
    final todayLogs = _nutritionLogs
        .where(
          (log) =>
              log.timestamp.year == today.year &&
              log.timestamp.month == today.month &&
              log.timestamp.day == today.day,
        )
        .toList();

    if (todayLogs.isEmpty) {
      return 'Log some meals today to get daily nutrition insights.';
    }

    final totalCalories = todayLogs.fold<int>(
      0,
      (sum, log) => sum + log.calories,
    );
    final totalProtein = todayLogs.fold<double>(
      0,
      (sum, log) => sum + log.protein,
    );
    final totalCarbs = todayLogs.fold<double>(0, (sum, log) => sum + log.carbs);
    final totalFat = todayLogs.fold<double>(0, (sum, log) => sum + log.fat);

    final buffer = StringBuffer();
    buffer.writeln('🍽️ Today\'s Nutrition:');
    buffer.writeln('• Calories: $totalCalories kcal');
    buffer.writeln('• Protein: ${totalProtein.toStringAsFixed(1)}g');
    buffer.writeln('• Carbs: ${totalCarbs.toStringAsFixed(1)}g');
    buffer.writeln('• Fat: ${totalFat.toStringAsFixed(1)}g');

    // Simple feedback based on general guidelines
    if (totalCalories < 1200) {
      buffer.writeln('⚠️ Calorie intake seems low for most adults');
    } else if (totalCalories > 2500) {
      buffer.writeln('⚠️ Calorie intake seems high for most adults');
    }

    if (totalProtein < 50) {
      buffer.writeln(
        '💡 Consider increasing protein intake for muscle maintenance',
      );
    }

    return buffer.toString();
  }

  String getHydrationInsights() {
    if (_hydrationLogs.isEmpty) {
      return 'Start logging your water intake to get hydration insights!';
    }

    final today = DateTime.now();
    final todayLogs = _hydrationLogs
        .where(
          (log) =>
              log.timestamp.year == today.year &&
              log.timestamp.month == today.month &&
              log.timestamp.day == today.day,
        )
        .toList();

    final totalToday = todayLogs.fold<int>(0, (sum, log) => sum + log.amountMl);

    final buffer = StringBuffer();
    buffer.writeln('💧 Today\'s Hydration:');
    buffer.writeln('• Water Intake: $totalToday ml');

    if (totalToday < 1500) {
      buffer.writeln('⚠️ Below recommended intake (2L/day)');
      buffer.writeln('💡 Try drinking a glass of water every hour');
    } else if (totalToday < 2000) {
      buffer.writeln('💡 Getting close to goal! Aim for 2000ml+ daily');
    } else {
      buffer.writeln('🌟 Excellent hydration! Keep it up');
    }

    return buffer.toString();
  }

  String getDailyRecommendations() {
    final recommendations = <String>[];

    // Hydration recommendation
    final today = DateTime.now();
    final todayWater = _hydrationLogs
        .where(
          (log) =>
              log.timestamp.year == today.year &&
              log.timestamp.month == today.month &&
              log.timestamp.day == today.day,
        )
        .fold<int>(0, (sum, log) => sum + log.amountMl);

    if (todayWater < 1500) {
      recommendations.add('Drink 500ml of water now to start hydrating');
    } else if (todayWater < 2000) {
      recommendations.add(
        'Have another glass of water to reach your daily goal',
      );
    }

    // Nutrition recommendation
    final todayMeals = _nutritionLogs
        .where(
          (log) =>
              log.timestamp.year == today.year &&
              log.timestamp.month == today.month &&
              log.timestamp.day == today.day,
        )
        .toList();

    if (todayMeals.isEmpty) {
      recommendations.add('Log your first meal of the day');
    } else {
      final totalCalories = todayMeals.fold<int>(
        0,
        (sum, log) => sum + log.calories,
      );
      if (totalCalories < 800 && today.hour > 12) {
        // If it's afternoon and low calories
        recommendations.add(
          'Consider a nutritious lunch to fuel your afternoon',
        );
      }
    }

    if (recommendations.isEmpty) {
      recommendations.add('You\'re doing great with hydration and nutrition!');
    }

    return '🎯 Daily Recommendations: ${recommendations.join(' • ')}';
  }

  List<NutritionLog> getRecentMeals({int limit = 10}) {
    return List.unmodifiable(_nutritionLogs.take(limit));
  }

  List<HydrationLog> getRecentWaterLogs({int limit = 10}) {
    return List.unmodifiable(_hydrationLogs.take(limit));
  }

  int getTodayWaterIntakeMl() {
    final today = DateTime.now();
    return _hydrationLogs
        .where(
          (log) =>
              log.timestamp.year == today.year &&
              log.timestamp.month == today.month &&
              log.timestamp.day == today.day,
        )
        .fold<int>(0, (sum, log) => sum + log.amountMl);
  }

  int getTodayCalories() {
    final today = DateTime.now();
    return _nutritionLogs
        .where(
          (log) =>
              log.timestamp.year == today.year &&
              log.timestamp.month == today.month &&
              log.timestamp.day == today.day,
        )
        .fold<int>(0, (sum, log) => sum + log.calories);
  }

  Future<void> _saveData() async {
    try {
      final prefs = PrefsCache.instance;
      final data = {
        'nutritionLogs': _nutritionLogs
            .take(50)
            .map((l) => l.toJson())
            .toList(),
        'hydrationLogs': _hydrationLogs
            .take(50)
            .map((l) => l.toJson())
            .toList(),
        'totalMealsLogged': _totalMealsLogged,
        'totalWaterIntakeMl': _totalWaterIntakeMl,
        'lastAnalysis': _lastAnalysis?.toIso8601String(),
      };
      await prefs.setString(_storageKey, jsonEncode(data));
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[HydrationNutrition] Save error: $e');
    }
  }

  Future<void> _loadData() async {
    try {
      final prefs = PrefsCache.instance;
      final jsonString = prefs.getString(_storageKey);

      if (jsonString != null && jsonString.isNotEmpty) {
        final decoded = jsonDecode(jsonString);
        if (decoded is! Map) return;
        final data = Map<String, dynamic>.from(decoded);

        _nutritionLogs.clear();
        final rawNutrition = data['nutritionLogs'];
        if (rawNutrition is List) {
          _nutritionLogs.addAll(
            rawNutrition
                .whereType<Map<dynamic, dynamic>>()
                .map(
                  (l) =>
                      NutritionLog.fromJson(Map<String, dynamic>.from(l)),
                ),
          );
        }

        _hydrationLogs.clear();
        final rawHydration = data['hydrationLogs'];
        if (rawHydration is List) {
          _hydrationLogs.addAll(
            rawHydration
                .whereType<Map<dynamic, dynamic>>()
                .map(
                  (l) =>
                      HydrationLog.fromJson(Map<String, dynamic>.from(l)),
                ),
          );
        }

        _totalMealsLogged = (data['totalMealsLogged'] as num?)?.toInt() ?? 0;
        _totalWaterIntakeMl =
            (data['totalWaterIntakeMl'] as num?)?.toInt() ?? 0;

        if (data['lastAnalysis'] != null) {
          _lastAnalysis =
              DateTime.tryParse(data['lastAnalysis'].toString());
        }
      }
    } catch (e) {
      if (kDebugMode)
        AppLogger.debug('Auto', '[HydrationNutrition] Load error: $e');
    }
  }
}

class NutritionLog {
  final DateTime timestamp;
  final String description;
  final int calories; // kcal
  final double protein; // grams
  final double carbs; // grams
  final double fat; // grams
  final double fiber; // grams
  final double sugar; // grams

  NutritionLog({
    required this.timestamp,
    required this.description,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.sugar,
  });

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'description': description,
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
    'fiber': fiber,
    'sugar': sugar,
  };

  factory NutritionLog.fromJson(Map<String, dynamic> json) => NutritionLog(
    timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
        DateTime.now(),
    description: json['description']?.toString() ?? '',
    calories: (json['calories'] as num?)?.toInt() ?? 0,
    protein: (json['protein'] as num?)?.toDouble() ?? 0.0,
    carbs: (json['carbs'] as num?)?.toDouble() ?? 0.0,
    fat: (json['fat'] as num?)?.toDouble() ?? 0.0,
    fiber: (json['fiber'] as num?)?.toDouble() ?? 0.0,
    sugar: (json['sugar'] as num?)?.toDouble() ?? 0.0,
  );
}

class HydrationLog {
  final DateTime timestamp;
  final int amountMl; // milliliters

  HydrationLog({required this.timestamp, required this.amountMl});

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toIso8601String(),
    'amountMl': amountMl,
  };

  factory HydrationLog.fromJson(Map<String, dynamic> json) => HydrationLog(
    timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
        DateTime.now(),
    amountMl: (json['amountMl'] as num?)?.toInt() ?? 0,
  );
}
