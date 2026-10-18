import 'package:flutter/foundation.dart';
import 'package:anime_waifu/core/assets/asset_manifest.dart';

/// Limits for a single asset category.
class CategoryBudgetLimit {
  final int maxPerFileBytes;
  final int maxCategoryTotalBytes;

  const CategoryBudgetLimit({
    required this.maxPerFileBytes,
    required this.maxCategoryTotalBytes,
  });
}

/// Budget violation finding.
class BudgetViolation {
  final String assetId;
  final String category;
  final int actualBytes;
  final int maxAllowedBytes;
  final String message;

  const BudgetViolation({
    required this.assetId,
    required this.category,
    required this.actualBytes,
    required this.maxAllowedBytes,
    required this.message,
  });

  @override
  String toString() => 'BudgetViolation($category - $assetId: ${actualBytes}B > ${maxAllowedBytes}B: $message)';
}

/// Budget enforcement report.
class AssetBudgetReport {
  final bool isWithinBudget;
  final int totalInstallBytes;
  final int maxInstallBudgetBytes;
  final List<BudgetViolation> violations;

  const AssetBudgetReport({
    required this.isWithinBudget,
    required this.totalInstallBytes,
    required this.maxInstallBudgetBytes,
    this.violations = const [],
  });
}

/// ASSET-003: Defines and enforces image and audio size budgets for install and download packages.
class AssetBudget {
  /// Default install package total budget: 120 MB
  static const int defaultMaxInstallBudget = 120 * 1024 * 1024;

  /// Default on-demand download package budget: 35 MB
  static const int defaultMaxDownloadPackageBudget = 35 * 1024 * 1024;

  final int maxInstallBudget;
  final int maxDownloadPackageBudget;
  final Map<String, CategoryBudgetLimit> categoryLimits;

  AssetBudget({
    this.maxInstallBudget = defaultMaxInstallBudget,
    this.maxDownloadPackageBudget = defaultMaxDownloadPackageBudget,
    Map<String, CategoryBudgetLimit>? categoryLimits,
  }) : categoryLimits = categoryLimits ??
            {
              'image': const CategoryBudgetLimit(
                maxPerFileBytes: 2 * 1024 * 1024, // 2MB max per image
                maxCategoryTotalBytes: 50 * 1024 * 1024, // 50MB image budget
              ),
              'audio': const CategoryBudgetLimit(
                maxPerFileBytes: 3 * 1024 * 1024, // 3MB max per audio
                maxCategoryTotalBytes: 40 * 1024 * 1024, // 40MB audio budget
              ),
              'model': const CategoryBudgetLimit(
                maxPerFileBytes: 15 * 1024 * 1024, // 15MB max per model
                maxCategoryTotalBytes: 30 * 1024 * 1024, // 30MB model budget
              ),
            };

  /// Validates an entire asset manifest against the configured budgets.
  AssetBudgetReport evaluate(AssetManifest manifest) {
    final violations = <BudgetViolation>[];
    int totalBytes = 0;
    final categoryTotals = <String, int>{};

    for (final entry in manifest.entries) {
      totalBytes += entry.bytes;
      categoryTotals[entry.kind] = (categoryTotals[entry.kind] ?? 0) + entry.bytes;

      final limit = categoryLimits[entry.kind];
      if (limit != null && entry.bytes > limit.maxPerFileBytes) {
        violations.add(BudgetViolation(
          assetId: entry.id,
          category: entry.kind,
          actualBytes: entry.bytes,
          maxAllowedBytes: limit.maxPerFileBytes,
          message: 'Asset ${entry.id} (${entry.bytes} bytes) exceeds per-file limit of ${limit.maxPerFileBytes} bytes',
        ));
      }
    }

    // Check category totals
    for (final entry in categoryTotals.entries) {
      final kind = entry.key;
      final actualCatBytes = entry.value;
      final limit = categoryLimits[kind];
      if (limit != null && actualCatBytes > limit.maxCategoryTotalBytes) {
        violations.add(BudgetViolation(
          assetId: '<category-total:$kind>',
          category: kind,
          actualBytes: actualCatBytes,
          maxAllowedBytes: limit.maxCategoryTotalBytes,
          message: 'Total $kind assets ($actualCatBytes bytes) exceeds category budget of ${limit.maxCategoryTotalBytes} bytes',
        ));
      }
    }

    // Check overall total
    if (totalBytes > maxInstallBudget) {
      violations.add(BudgetViolation(
        assetId: '<install-package-total>',
        category: 'package',
        actualBytes: totalBytes,
        maxAllowedBytes: maxInstallBudget,
        message: 'Total install package ($totalBytes bytes) exceeds install budget of $maxInstallBudget bytes',
      ));
    }

    return AssetBudgetReport(
      isWithinBudget: violations.isEmpty,
      totalInstallBytes: totalBytes,
      maxInstallBudgetBytes: maxInstallBudget,
      violations: violations,
    );
  }

  /// Verifies if an on-demand download package is within acceptable download budget.
  bool isDownloadPackageWithinBudget(int packageBytes) {
    return packageBytes <= maxDownloadPackageBudget;
  }

  /// Preserved stub interface.
  void enforceBudget() {}
}
