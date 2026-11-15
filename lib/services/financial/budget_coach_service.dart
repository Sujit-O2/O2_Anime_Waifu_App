import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:convert';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'dart:async';

/// 💰 Budget Coach Service
///
/// Analyze spending patterns, suggest savings strategies.
class BudgetCoachService {
  String _money(num amount) => '₹${amount.toStringAsFixed(2)}';

  BudgetCoachService._();
  static final BudgetCoachService instance = BudgetCoachService._();

  final List<Budget> _budgets = [];
  final List<Transaction> _transactions = [];
  final List<Category> _categories = [];
  final List<SavingsGoal> _savingsGoals = [];

  int _totalTransactions = 0;
  double _totalSpent = 0;
  double _totalSaved = 0;

  static const String _storageKey = 'budget_coach_v1';
  static const String _dbStorageKey = 'financial_budget_coach';
  static const String _legacyTrackerKey = 'budget_transactions';
  static const String _legacyMigratedKey = 'budget_tracker_migrated_to_coach';
  static const int _maxTransactions = 1000;

  Future<void> initialize() async {
    await AppDB.instance.recordUsage('budget_coach');
    await _loadData();
    await _loadFromFirestore();
    await _migrateLegacyBudgetTracker();
    AppLogger.debug(
      'BudgetCoach',
      'Initialized with $_totalTransactions transactions',
    );

    // Initialize default categories if empty
    if (_categories.isEmpty) {
      _initializeDefaultCategories();
    }
  }

  void _initializeDefaultCategories() {
    final defaultCategories = [
      Category(name: 'Housing', budget: 0, color: '#FF6B6B'),
      Category(name: 'Food & Dining', budget: 0, color: '#4ECDC4'),
      Category(name: 'Transportation', budget: 0, color: '#45B7D1'),
      Category(name: 'Utilities', budget: 0, color: '#96CEB4'),
      Category(name: 'Entertainment', budget: 0, color: '#FFEAA7'),
      Category(name: 'Shopping', budget: 0, color: '#DDA0DD'),
      Category(name: 'Healthcare', budget: 0, color: '#98D8C8'),
      Category(name: 'Personal Care', budget: 0, color: '#F7DC6F'),
      Category(name: 'Education', budget: 0, color: '#BB8FCE'),
      Category(name: 'Savings', budget: 0, color: '#85C1E9'),
      Category(name: 'Debt Payment', budget: 0, color: '#F1948A'),
      Category(name: 'Other', budget: 0, color: '#D5D8DC'),
    ];

    _categories.addAll(defaultCategories);
  }

  Future<Budget> createBudget({
    required String name,
    required double amount,
    required DateTime startDate,
    required DateTime endDate,
    required List<String> categories,
  }) async {
    final budget = Budget(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      amount: amount,
      startDate: startDate,
      endDate: endDate,
      categories: categories,
      status: BudgetStatus.active,
      createdAt: DateTime.now(),
    );

    _budgets.insert(0, budget);

    await _saveData();

    AppLogger.debug('BudgetCoach', 'Created budget: $name');
    return budget;
  }

  Future<Transaction> addTransaction({
    required String description,
    required double amount,
    required String category,
    required DateTime date,
    required TransactionType type,
    String? notes,
  }) async {
    final transaction = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      description: description,
      amount: amount,
      category: category,
      date: date,
      type: type,
      notes: notes,
      createdAt: DateTime.now(),
    );

    _transactions.insert(0, transaction);
    _totalTransactions++;

    if (type == TransactionType.expense) {
      _totalSpent += amount;
    } else {
      _totalSaved += amount;
    }

    await _saveData();

    AppLogger.debug(
      'BudgetCoach',
      'Added transaction: $description (${_money(amount)})',
    );
    return transaction;
  }

  Future<Transaction> importTransaction(Transaction transaction) async {
    if (_transactions.any((t) => t.id == transaction.id)) {
      return transaction;
    }

    _transactions.insert(0, transaction);
    _totalTransactions = _transactions.length;
    _recalculateTotals();
    await _saveData();
    return transaction;
  }

  Future<int> importTransactions(Iterable<Transaction> transactions) async {
    var imported = 0;
    for (final transaction in transactions) {
      if (_transactions.any((t) => t.id == transaction.id)) continue;
      _transactions.insert(0, transaction);
      imported++;
    }

    if (imported > 0) {
      _transactions.sort((a, b) => b.date.compareTo(a.date));
      if (_transactions.length > _maxTransactions) {
        _transactions.removeRange(_maxTransactions, _transactions.length);
      }
      _totalTransactions = _transactions.length;
      _recalculateTotals();
      await _saveData();
    }

    return imported;
  }

  Future<SavingsGoal> createSavingsGoal({
    required String name,
    required double targetAmount,
    required DateTime targetDate,
    required String description,
  }) async {
    final goal = SavingsGoal(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      targetAmount: targetAmount,
      currentAmount: 0,
      targetDate: targetDate,
      description: description,
      status: GoalStatus.inProgress,
      createdAt: DateTime.now(),
    );

    _savingsGoals.insert(0, goal);

    await _saveData();

    AppLogger.debug('BudgetCoach', 'Created savings goal: $name');
    return goal;
  }

  Future<SavingsGoal> addGoal({
    required String name,
    required double targetAmount,
    DateTime? targetDate,
    String? description,
  }) async {
    return createSavingsGoal(
      name: name,
      targetAmount: targetAmount,
      targetDate: targetDate ?? DateTime.now().add(const Duration(days: 90)),
      description: description ?? 'Savings goal for $name',
    );
  }

  List<SavingsGoal> getGoals() => List.unmodifiable(_savingsGoals);

  Future<void> updateSavingsGoalProgress(String goalId, double amount) async {
    final goalIndex = _savingsGoals.indexWhere((g) => g.id == goalId);
    if (goalIndex == -1) return;

    final goal = _savingsGoals[goalIndex];
    final newAmount = goal.currentAmount + amount;

    _savingsGoals[goalIndex] = goal.copyWith(
      currentAmount: newAmount,
      status: newAmount >= goal.targetAmount
          ? GoalStatus.completed
          : GoalStatus.inProgress,
    );

    await _saveData();

    AppLogger.debug('BudgetCoach', 'Updated savings goal: $goalId');
  }

  Future<void> addCategory(String name, double budget, String color) async {
    if (_categories.any((c) => c.name.toLowerCase() == name.toLowerCase())) {
      return; // Category already exists
    }

    final category = Category(name: name, budget: budget, color: color);
    _categories.add(category);

    await _saveData();

    AppLogger.debug('BudgetCoach', 'Added category: $name');
  }

  Future<void> updateCategoryBudget(String categoryName, double budget) async {
    final categoryIndex = _categories.indexWhere((c) => c.name == categoryName);
    if (categoryIndex == -1) return;

    _categories[categoryIndex] = _categories[categoryIndex].copyWith(
      budget: budget,
    );

    await _saveData();

    AppLogger.debug(
      'BudgetCoach',
      'Updated budget for $categoryName: ${_money(budget)}',
    );
  }

  List<Transaction> getTransactionsByDateRange(DateTime start, DateTime end) {
    return _transactions
        .where(
          (t) =>
              t.date.isAfter(start.subtract(const Duration(days: 1))) &&
              t.date.isBefore(end.add(const Duration(days: 1))),
        )
        .toList();
  }

  List<Transaction> getTransactionsByCategory(String category) {
    return _transactions.where((t) => t.category == category).toList();
  }

  List<Transaction> getRecentTransactions({int limit = 10}) {
    return _transactions.take(limit).toList();
  }

  List<Category> getCategories() => List.unmodifiable(_categories);

  List<Transaction> getAllTransactions() => List.unmodifiable(_transactions);

  double getCategorySpending(
    String category, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    var filteredTransactions = _transactions.where(
      (t) => t.category == category && t.type == TransactionType.expense,
    );

    if (startDate != null) {
      filteredTransactions = filteredTransactions.where(
        (t) => t.date.isAfter(startDate),
      );
    }

    if (endDate != null) {
      filteredTransactions = filteredTransactions.where(
        (t) => t.date.isBefore(endDate),
      );
    }

    return filteredTransactions.fold<double>(0, (total, t) => total + t.amount);
  }

  double getTotalIncome({DateTime? startDate, DateTime? endDate}) {
    var incomeTransactions = _transactions.where(
      (t) => t.type == TransactionType.income,
    );

    if (startDate != null) {
      incomeTransactions = incomeTransactions.where(
        (t) => t.date.isAfter(startDate),
      );
    }

    if (endDate != null) {
      incomeTransactions = incomeTransactions.where(
        (t) => t.date.isBefore(endDate),
      );
    }

    return incomeTransactions.fold<double>(0, (total, t) => total + t.amount);
  }

  double getTotalExpenses({DateTime? startDate, DateTime? endDate}) {
    var expenseTransactions = _transactions.where(
      (t) => t.type == TransactionType.expense,
    );

    if (startDate != null) {
      expenseTransactions = expenseTransactions.where(
        (t) => t.date.isAfter(startDate),
      );
    }

    if (endDate != null) {
      expenseTransactions = expenseTransactions.where(
        (t) => t.date.isBefore(endDate),
      );
    }

    return expenseTransactions.fold<double>(0, (total, t) => total + t.amount);
  }

  Map<String, double> getSpendingByCategory({
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final spending = <String, double>{};

    for (final category in _categories) {
      final amount = getCategorySpending(
        category.name,
        startDate: startDate,
        endDate: endDate,
      );
      if (amount > 0) {
        spending[category.name] = amount;
      }
    }

    return spending;
  }

  String getBudgetAnalysis() {
    if (_transactions.isEmpty) {
      return 'No transactions recorded yet. Start tracking your expenses to get insights!';
    }

    final thisMonth = DateTime.now();
    final monthStart = DateTime(thisMonth.year, thisMonth.month, 1);
    final monthEnd = DateTime(thisMonth.year, thisMonth.month + 1, 0);

    final monthlyIncome = getTotalIncome(
      startDate: monthStart,
      endDate: monthEnd,
    );
    final monthlyExpenses = getTotalExpenses(
      startDate: monthStart,
      endDate: monthEnd,
    );
    final monthlySavings = monthlyIncome - monthlyExpenses;

    final spendingByCategory = getSpendingByCategory(
      startDate: monthStart,
      endDate: monthEnd,
    );

    final buffer = StringBuffer();
    buffer.writeln('💰 Monthly Budget Analysis');
    buffer.writeln('');
    buffer.writeln('Income: ${_money(monthlyIncome)}');
    buffer.writeln('Expenses: ${_money(monthlyExpenses)}');
    buffer.writeln('Savings: ${_money(monthlySavings)}');
    buffer.writeln('');

    if (monthlyIncome > 0) {
      final savingsRate = (monthlySavings / monthlyIncome * 100)
          .toStringAsFixed(1);
      buffer.writeln('Savings Rate: $savingsRate%');
      buffer.writeln('');
    }

    if (spendingByCategory.isNotEmpty) {
      buffer.writeln('Spending by Category:');
      final sortedCategories = spendingByCategory.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      for (final entry in sortedCategories) {
        final percentage = monthlyExpenses > 0
            ? (entry.value / monthlyExpenses * 100).toStringAsFixed(1)
            : '0';
        buffer.writeln('• ${entry.key}: ${_money(entry.value)} ($percentage%)');
      }
    }

    return buffer.toString();
  }

  String getSavingsRecommendations() {
    if (_transactions.isEmpty) {
      return 'Start tracking your income and expenses to get savings recommendations!';
    }

    final recommendations = <String>[];
    final thisMonth = DateTime.now();
    final monthStart = DateTime(thisMonth.year, thisMonth.month, 1);
    final monthEnd = DateTime(thisMonth.year, thisMonth.month + 1, 0);

    final monthlyIncome = getTotalIncome(
      startDate: monthStart,
      endDate: monthEnd,
    );
    final monthlyExpenses = getTotalExpenses(
      startDate: monthStart,
      endDate: monthEnd,
    );
    final spendingByCategory = getSpendingByCategory(
      startDate: monthStart,
      endDate: monthEnd,
    );

    // Check savings rate
    if (monthlyIncome > 0) {
      final monthlySavings = monthlyIncome - monthlyExpenses;
      final savingsRate = monthlySavings / monthlyIncome;
      if (savingsRate < 0.1) {
        recommendations.add(
          'Try to save at least 10% of your income (${_money(monthlyIncome * 0.1)})',
        );
      } else if (savingsRate < 0.2) {
        recommendations.add(
          'Good progress! Aim to save 20% of your income (${_money(monthlyIncome * 0.2)})',
        );
      }
    }

    // Identify high-spending categories
    if (spendingByCategory.isNotEmpty) {
      final sortedCategories = spendingByCategory.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      final topCategory = sortedCategories.first;
      final topCategorySpending = topCategory.value;

      if (topCategorySpending > monthlyIncome * 0.3) {
        recommendations.add(
          'Consider reducing ${topCategory.key} expenses (currently ${_money(topCategorySpending)})',
        );
      }

      // Check for dining/entertainment overspending
      final diningCategories = ['Food & Dining', 'Entertainment', 'Shopping'];
      double leisureSpending = 0;
      for (final category in diningCategories) {
        leisureSpending += spendingByCategory[category] ?? 0;
      }

      if (leisureSpending > monthlyIncome * 0.2) {
        recommendations.add(
          'Leisure spending is high (${_money(leisureSpending)}). Consider budget-friendly alternatives.',
        );
      }
    }

    // General recommendations
    recommendations.add('Automate savings transfers to make saving effortless');
    recommendations.add('Review subscriptions and cancel unused services');
    recommendations.add('Use the 30-day rule for non-essential purchases');

    if (recommendations.length <= 3) {
      recommendations.add(
        'You\'re doing well! Keep tracking your expenses to maintain good habits',
      );
    }

    return '💡 Savings Recommendations:\n${recommendations.map((r) => '• $r').join('\n')}';
  }

  String getSpendingTrends() {
    if (_transactions.length < 2) {
      return 'Need more transaction data to analyze spending trends.';
    }

    final buffer = StringBuffer();
    buffer.writeln('📊 Spending Trends Analysis');
    buffer.writeln('');

    // Analyze last 3 months
    final now = DateTime.now();
    final months = <DateTime>[];
    for (int i = 0; i < 3; i++) {
      final month = DateTime(now.year, now.month - i, 1);
      months.add(month);
    }

    for (final month in months) {
      final monthEnd = DateTime(month.year, month.month + 1, 0);
      final income = getTotalIncome(startDate: month, endDate: monthEnd);
      final expenses = getTotalExpenses(startDate: month, endDate: monthEnd);

      buffer.writeln('${month.month}/${month.year}:');
      buffer.writeln('  Income: ${_money(income)}');
      buffer.writeln('  Expenses: ${_money(expenses)}');
      buffer.writeln('  Net: ${_money(income - expenses)}');
      buffer.writeln('');
    }

    return buffer.toString();
  }

  String getFinancialHealthScore() {
    if (_transactions.isEmpty) {
      return 'No transaction data available to calculate financial health score.';
    }

    final thisMonth = DateTime.now();
    final monthStart = DateTime(thisMonth.year, thisMonth.month, 1);
    final monthEnd = DateTime(thisMonth.year, thisMonth.month + 1, 0);

    final monthlyIncome = getTotalIncome(
      startDate: monthStart,
      endDate: monthEnd,
    );
    final monthlyExpenses = getTotalExpenses(
      startDate: monthStart,
      endDate: monthEnd,
    );

    double score = 100;

    // Deduct points for high expense-to-income ratio
    if (monthlyIncome > 0) {
      final expenseRatio = monthlyExpenses / monthlyIncome;
      if (expenseRatio > 0.9)
        score -= 30;
      else if (expenseRatio > 0.7)
        score -= 20;
      else if (expenseRatio > 0.5)
        score -= 10;
    }

    // Deduct points for no savings goals
    if (_savingsGoals.isEmpty) score -= 10;

    // Deduct points for incomplete savings goals
    final incompleteGoals = _savingsGoals
        .where((g) => g.status != GoalStatus.completed)
        .length;
    if (incompleteGoals > 0) score -= 5;

    // Deduct points for high spending in discretionary categories
    final spendingByCategory = getSpendingByCategory(
      startDate: monthStart,
      endDate: monthEnd,
    );
    final discretionarySpending =
        (spendingByCategory['Entertainment'] ?? 0) +
        (spendingByCategory['Shopping'] ?? 0);
    if (monthlyIncome > 0 && discretionarySpending > monthlyIncome * 0.2) {
      score -= 10;
    }

    score = score.clamp(0, 100);

    String rating;
    if (score >= 80)
      rating = 'Excellent';
    else if (score >= 60)
      rating = 'Good';
    else if (score >= 40)
      rating = 'Fair';
    else
      rating = 'Needs Improvement';

    return '🏦 Financial Health Score: ${score.toStringAsFixed(0)}/100 ($rating)';
  }

  Future<void> _saveData() async {
    try {
      final prefs = PrefsCache.instance;
      final data = {
        'budgets': _budgets.map((b) => b.toJson()).toList(),
        'transactions': _transactions
            .take(_maxTransactions)
            .map((t) => t.toJson())
            .toList(),
        'categories': _categories.map((c) => c.toJson()).toList(),
        'savingsGoals': _savingsGoals.map((g) => g.toJson()).toList(),
        'totalTransactions': _totalTransactions,
        'totalSpent': _totalSpent,
        'totalSaved': _totalSaved,
      };
      await prefs.setString(_storageKey, jsonEncode(data));
      await AppDB.instance.setMap(_dbStorageKey, data);
      await AppDB.instance.saveFeatureStats(
        'budget_coach',
        totalPlayed: _totalTransactions,
        extra: {
          'income': getTotalIncome(),
          'expenses': getTotalExpenses(),
          'balance': getTotalIncome() - getTotalExpenses(),
          'lastSyncedAt': DateTime.now().toIso8601String(),
        },
      );
      // Sync to Firestore in background
      unawaited(_syncToFirestore(data));
    } catch (e) {
      AppLogger.debug('BudgetCoach', 'Save error: $e');
    }
  }

  Future<void> _syncToFirestore(Map<String, dynamic> data) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('budget_data')
          .doc('coach')
          .set({
            ...data,
            'lastSynced': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e) {
      AppLogger.debug('BudgetCoach', 'Firestore sync error: $e');
    }
  }

  Future<void> _loadFromFirestore() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('budget_data')
          .doc('coach')
          .get();
      if (!doc.exists) return;
      final data = doc.data();
      if (data == null) return;
      // Only use Firestore data if it's newer than local
      final firestoreTs = (data['lastSynced'] as Timestamp?)?.toDate();
      if (firestoreTs != null) {
        final prefs = PrefsCache.instance;
        final localRaw = prefs.getString(_storageKey);
        if (localRaw != null && localRaw.isNotEmpty && localRaw.length > 100)
          return;
      }
      // Load from Firestore
      _budgets.clear();
      final rawBudgets = data['budgets'];
      if (rawBudgets is List) {
        _budgets.addAll(
          rawBudgets
              .whereType<Map<dynamic, dynamic>>()
              .map((b) => Budget.fromJson(Map<String, dynamic>.from(b))),
        );
      }
      _transactions.clear();
      final rawTxns = data['transactions'];
      if (rawTxns is List) {
        _transactions.addAll(
          rawTxns
              .whereType<Map<dynamic, dynamic>>()
              .map((t) => Transaction.fromJson(Map<String, dynamic>.from(t))),
        );
      }
      _categories.clear();
      final rawCats = data['categories'];
      if (rawCats is List) {
        _categories.addAll(
          rawCats
              .whereType<Map<dynamic, dynamic>>()
              .map((c) => Category.fromJson(Map<String, dynamic>.from(c))),
        );
      }
      _savingsGoals.clear();
      final rawGoals = data['savingsGoals'];
      if (rawGoals is List) {
        _savingsGoals.addAll(
          rawGoals
              .whereType<Map<dynamic, dynamic>>()
              .map((g) => SavingsGoal.fromJson(Map<String, dynamic>.from(g))),
        );
      }
      _totalTransactions =
          (data['totalTransactions'] as num?)?.toInt() ?? _transactions.length;
      _totalSpent = (data['totalSpent'] as num?)?.toDouble() ?? 0;
      _totalSaved = (data['totalSaved'] as num?)?.toDouble() ?? 0;
      _recalculateTotals();
    } catch (e) {
      AppLogger.debug('BudgetCoach', 'Firestore load error: $e');
    }
  }

  Future<void> _loadData() async {
    try {
      final prefs = PrefsCache.instance;
      final dbData = await AppDB.instance.getMap(_dbStorageKey);
      final jsonString = dbData.isNotEmpty
          ? jsonEncode(dbData)
          : prefs.getString(_storageKey);

      if (jsonString != null && jsonString.isNotEmpty) {
        final decoded = jsonDecode(jsonString);
        if (decoded is! Map) return;
        final data = Map<String, dynamic>.from(decoded);

        _budgets.clear();
        final rawBudgets = data['budgets'];
        if (rawBudgets is List) {
          _budgets.addAll(
            rawBudgets
                .whereType<Map<dynamic, dynamic>>()
                .map((b) => Budget.fromJson(Map<String, dynamic>.from(b))),
          );
        }

        _transactions.clear();
        final rawTxns = data['transactions'];
        if (rawTxns is List) {
          _transactions.addAll(
            rawTxns
                .whereType<Map<dynamic, dynamic>>()
                .map((t) => Transaction.fromJson(Map<String, dynamic>.from(t))),
          );
        }

        _categories.clear();
        final rawCats = data['categories'];
        if (rawCats is List) {
          _categories.addAll(
            rawCats
                .whereType<Map<dynamic, dynamic>>()
                .map((c) => Category.fromJson(Map<String, dynamic>.from(c))),
          );
        }

        _savingsGoals.clear();
        final rawGoals = data['savingsGoals'];
        if (rawGoals is List) {
          _savingsGoals.addAll(
            rawGoals
                .whereType<Map<dynamic, dynamic>>()
                .map((g) => SavingsGoal.fromJson(Map<String, dynamic>.from(g))),
          );
        }

        _totalTransactions =
            (data['totalTransactions'] as num?)?.toInt() ?? _transactions.length;
        _totalSpent = (data['totalSpent'] as num?)?.toDouble() ?? 0;
        _totalSaved = (data['totalSaved'] as num?)?.toDouble() ?? 0;
        _recalculateTotals();
      }
    } catch (e) {
      AppLogger.debug('BudgetCoach', 'Load error: $e');
    }
  }

  Future<void> _migrateLegacyBudgetTracker() async {
    try {
      final prefs = PrefsCache.instance;
      if (prefs.getBool(_legacyMigratedKey) == true) return;

      final raw = prefs.getString(_legacyTrackerKey);
      if (raw == null || raw.isEmpty) {
        await prefs.setBool(_legacyMigratedKey, true);
        return;
      }

      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        await prefs.setBool(_legacyMigratedKey, true);
        return;
      }
      final migrated = decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((item) {
            final map = Map<String, dynamic>.from(item);
            final amount = ((map['amount'] as num?)?.toDouble() ?? 0).abs();
            final time = (map['time'] as num?)?.toInt() ??
                DateTime.now().millisecondsSinceEpoch;
            final isExpense = map['isExpense'] == true;
            final label = (map['label'] ?? map['cat'] ?? 'Migrated transaction')
                .toString();
            final category = _normalizeLegacyCategory(
              (map['cat'] ?? '').toString(),
            );
            return Transaction(
              id: 'legacy_budget_${time}_${amount.toStringAsFixed(2)}',
              description: label,
              amount: amount,
              category: category,
              date: DateTime.fromMillisecondsSinceEpoch(time),
              type: isExpense
                  ? TransactionType.expense
                  : TransactionType.income,
              notes: 'Migrated from legacy budget data',
              createdAt: DateTime.now(),
            );
          })
          .where((tx) => tx.amount > 0);

      await importTransactions(migrated);
      await prefs.setBool(_legacyMigratedKey, true);
    } catch (e) {
      AppLogger.debug('BudgetCoach', 'Legacy migration error: $e');
    }
  }

  void _recalculateTotals() {
    _totalTransactions = _transactions.length;
    _totalSpent = _transactions
        .where((t) => t.type == TransactionType.expense)
        .fold<double>(0, (total, t) => total + t.amount);
    _totalSaved = _transactions
        .where((t) => t.type == TransactionType.income)
        .fold<double>(0, (total, t) => total + t.amount);
  }

  String _normalizeLegacyCategory(String category) {
    final text = category.toLowerCase();
    if (text.contains('food')) return 'Food & Dining';
    if (text.contains('transport')) return 'Transportation';
    if (text.contains('shopping')) return 'Shopping';
    if (text.contains('health')) return 'Healthcare';
    if (text.contains('education')) return 'Education';
    if (text.contains('bill')) return 'Utilities';
    if (text.contains('salary')) return 'Salary';
    if (text.contains('gift')) return 'Gift';
    if (text.contains('bonus')) return 'Bonus';
    if (text.contains('invest')) return 'Investment';
    if (text.contains('freelance')) return 'Freelance';
    return 'Other';
  }
}

class Budget {
  final String id;
  final String name;
  final double amount;
  final DateTime startDate;
  final DateTime endDate;
  final List<String> categories;
  BudgetStatus status;
  final DateTime createdAt;

  Budget({
    required this.id,
    required this.name,
    required this.amount,
    required this.startDate,
    required this.endDate,
    required this.categories,
    required this.status,
    required this.createdAt,
  });

  Budget copyWith({BudgetStatus? status}) {
    return Budget(
      id: id,
      name: name,
      amount: amount,
      startDate: startDate,
      endDate: endDate,
      categories: categories,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'startDate': startDate.toIso8601String(),
    'endDate': endDate.toIso8601String(),
    'categories': categories,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    startDate: DateTime.tryParse(json['startDate']?.toString() ?? '') ??
        DateTime.now(),
    endDate: DateTime.tryParse(json['endDate']?.toString() ?? '') ??
        DateTime.now(),
    categories: (json['categories'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        [],
    status: BudgetStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => BudgetStatus.active,
    ),
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
        DateTime.now(),
  );
}

class Transaction {
  final String id;
  final String description;
  final double amount;
  final String category;
  final DateTime date;
  final TransactionType type;
  final String? notes;
  final DateTime createdAt;

  Transaction({
    required this.id,
    required this.description,
    required this.amount,
    required this.category,
    required this.date,
    required this.type,
    this.notes,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'description': description,
    'amount': amount,
    'category': category,
    'date': date.toIso8601String(),
    'type': type.name,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
    id: json['id']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    category: json['category']?.toString() ?? 'Other',
    date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
    type: TransactionType.values.firstWhere(
      (e) => e.name == json['type'],
      orElse: () => TransactionType.expense,
    ),
    notes: json['notes']?.toString(),
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
        DateTime.now(),
  );
}

class Category {
  final String name;
  final double budget;
  final String color;

  Category({required this.name, required this.budget, required this.color});

  Category copyWith({double? budget}) {
    return Category(name: name, budget: budget ?? this.budget, color: color);
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'budget': budget,
    'color': color,
  };

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    name: json['name']?.toString() ?? '',
    budget: (json['budget'] as num?)?.toDouble() ?? 0.0,
    color: json['color']?.toString() ?? '#000000',
  );
}

class SavingsGoal {
  final String id;
  final String name;
  final double targetAmount;
  double currentAmount;
  final DateTime targetDate;
  final String description;
  GoalStatus status;
  final DateTime createdAt;

  SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.targetDate,
    required this.description,
    required this.status,
    required this.createdAt,
  });

  SavingsGoal copyWith({double? currentAmount, GoalStatus? status}) {
    return SavingsGoal(
      id: id,
      name: name,
      targetAmount: targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      targetDate: targetDate,
      description: description,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'targetAmount': targetAmount,
    'currentAmount': currentAmount,
    'targetDate': targetDate.toIso8601String(),
    'description': description,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SavingsGoal.fromJson(Map<String, dynamic> json) => SavingsGoal(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    targetAmount: (json['targetAmount'] as num?)?.toDouble() ?? 0.0,
    currentAmount: (json['currentAmount'] as num?)?.toDouble() ?? 0.0,
    targetDate: DateTime.tryParse(json['targetDate']?.toString() ?? '') ??
        DateTime.now(),
    description: json['description']?.toString() ?? '',
    status: GoalStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => GoalStatus.inProgress,
    ),
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
        DateTime.now(),
  );
}

enum BudgetStatus { active, completed, cancelled }

enum TransactionType { income, expense }

enum GoalStatus { inProgress, completed, cancelled }
