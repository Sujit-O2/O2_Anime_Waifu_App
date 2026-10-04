import os

files_to_fix = [
    "lib/config/app_themes.dart",
    "lib/config/launcher_colors.dart",
    "lib/config/optimized_performance.dart",
    "lib/config/v2_upgrade_kit.dart",
    "lib/core/app_config.dart",
    "lib/core/base_repository.dart",
    "lib/core/batch_operations_helper.dart",
    "lib/core/constants.dart",
    "lib/core/di/service_locator.dart",
    "lib/core/error_handler.dart"
]

for filepath in files_to_fix:
    if not os.path.exists(filepath): continue
    with open(filepath, "r") as f:
        content = f.read()

    original = content
    content = content.replace('AppLogger.error("Unhandled error", error: e, stackTrace: st);', "AppLogger.error('ErrorHandler', 'Unhandled error', e, st);")
    content = content.replace("AppLogger.error('Error caught', error: e, stackTrace: st)", "AppLogger.error('CatchBlock', 'Error caught', e, st)")

    if filepath in ["lib/config/app_themes.dart", "lib/core/app_config.dart"]:
        content = content.replace("import 'package:anime_waifu/utils/app_logger.dart';\n", "")

    if content != original:
        with open(filepath, "w") as f:
            f.write(content)
        print("Fixed", filepath)
