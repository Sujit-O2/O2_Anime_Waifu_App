import re

with open("lib/core/storage_migration.dart", "r") as f:
    content = f.read()

# Replace catch (e) { AppLogger.warn/debug ... } with catch (e, st) { AppLogger.error ... }
# It's better to just do targeted regex replacements for the catch blocks.
content = re.sub(r'catch \(e\) \{\s+AppLogger\.warn\(([^,]+),\s*([^)]+)\);\s*(?:AppLogger\.debug\([^)]+\);\s*)?(return false;|return null;|pending\.add\([^)]+\);)?\s*\}', r'catch (e, st) {\n      AppLogger.error(\1, \2, error: e, stackTrace: st);\n      \3\n    }', content)

# Clean up empty lines that might have been left
content = re.sub(r'\n\s*\n\s*\}', '\n    }', content)

with open("lib/core/storage_migration.dart", "w") as f:
    f.write(content)
