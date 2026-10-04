import re

with open("lib/debug/wakeword_debug.dart", "r") as f:
    code = f.read()

# Add import
if "app_logger.dart" not in code:
    code = code.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport 'package:anime_waifu/utils/app_logger.dart';")

# Fix catch block
code = re.sub(r'\} catch \(e\) \{', r'} catch (e, st) {\n      AppLogger.error(\'WakewordDebugPage._start\', error: e, stackTrace: st);', code)

# Add i18n
# Just add a few // TODO(i18n) where there are Text('
code = re.sub(r"Text\('([^']+)'\)", r"Text(/* TODO(i18n) */ '\1')", code)
code = re.sub(r"Text\('([^']+) (.*)'\)", r"Text(/* TODO(i18n) */ '\1 \2')", code) # for multi-word
# And for SnackBars
code = re.sub(r"SnackBar\(content: Text\(([^)]+)\)\)", r"SnackBar(content: Text(/* TODO(i18n) */ \1))", code)

with open("lib/debug/wakeword_debug.dart", "w") as f:
    f.write(code)
