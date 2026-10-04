#!/bin/bash
sed -i 's/if (silenceMins > 5)/static const kSilenceThresholdMinutes = 5;\n    if (silenceMins > kSilenceThresholdMinutes)/g' lib/services/utilities_core/master_state_object.dart
