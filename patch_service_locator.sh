#!/bin/bash
cat << 'PYTHON' > patch.py
import re
with open("lib/core/di/service_locator.dart", "r") as f:
    content = f.read()

# Add import
if "master_state_object.dart" not in content:
    content = "import 'package:anime_waifu/services/utilities_core/master_state_object.dart';\n" + content

# Register in initServiceLocator
if "MasterStateObject" not in content:
    content = content.replace(
        "sl.registerLazySingleton<ImageUnderstandingService>(() => ImageUnderstandingService());",
        "sl.registerLazySingleton<ImageUnderstandingService>(() => ImageUnderstandingService());\n  sl.registerLazySingleton<MasterStateObject>(() => MasterStateObject());"
    )

with open("lib/core/di/service_locator.dart", "w") as f:
    f.write(content)
PYTHON
python3 patch.py
