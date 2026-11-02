#!/bin/bash

# Phase 4 Test Script
# Run this to verify all Phase 4 features before building

echo "=========================================="
echo "Phase 4 Feature Verification Script"
echo "=========================================="
echo ""

# Color codes
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Counters
PASSED=0
FAILED=0
TOTAL=0

# Function to run a test
run_test() {
    local test_name="$1"
    local command="$2"
    
    TOTAL=$((TOTAL + 1))
    echo -n "Testing: $test_name... "
    
    if eval "$command" > /dev/null 2>&1; then
        echo -e "${GREEN}PASS${NC}"
        PASSED=$((PASSED + 1))
        return 0
    else
        echo -e "${RED}FAIL${NC}"
        FAILED=$((FAILED + 1))
        return 1
    fi
}

echo "1. Checking Flutter environment..."
run_test "Flutter installed" "flutter --version"
run_test "Dart installed" "dart --version"
echo ""

echo "2. Checking project structure..."
run_test "vrm_companion_overlay.dart exists" "test -f lib/widgets/vrm/vrm_companion_overlay.dart"
run_test "vrm_model_service.dart exists" "test -f lib/services/vrm/vrm_model_service.dart"
run_test "vrm_animation_service.dart exists" "test -f lib/services/vrm/vrm_animation_service.dart"
run_test "vrm_overlay_settings.dart exists" "test -f lib/core/providers/vrm_overlay_settings.dart"
echo ""

echo "3. Checking imports in vrm_companion_overlay.dart..."
run_test "VrmModelService import" "grep -q 'import.*vrm_model_service' lib/widgets/vrm/vrm_companion_overlay.dart"
run_test "VrmAnimationService import" "grep -q 'import.*vrm_animation_service' lib/widgets/vrm/vrm_companion_overlay.dart"
run_test "VrmOverlaySettings import" "grep -q 'import.*vrm_overlay_settings' lib/widgets/vrm/vrm_companion_overlay.dart"
echo ""

echo "4. Checking Phase 4 methods..."
run_test "_toggleFullScreen method" "grep -q '_toggleFullScreen' lib/widgets/vrm/vrm_companion_overlay.dart"
run_test "_takeScreenshot method" "grep -q '_takeScreenshot' lib/widgets/vrm/vrm_companion_overlay.dart"
run_test "_loadCustomModel method" "grep -q '_loadCustomModel' lib/widgets/vrm/vrm_companion_overlay.dart"
run_test "_showSettings method" "grep -q '_showSettings' lib/widgets/vrm/vrm_companion_overlay.dart"
echo ""

echo "5. Checking UI elements..."
run_test "ActionButton widget" "grep -q '_ActionButton' lib/widgets/vrm/vrm_companion_overlay.dart"
run_test "ModelSelectionSheet widget" "grep -q '_ModelSelectionSheet' lib/widgets/vrm/vrm_companion_overlay.dart"
run_test "VrmSettingsSheet widget" "grep -q '_VrmSettingsSheet' lib/widgets/vrm/vrm_companion_overlay.dart"
run_test "SwitchTile widget" "grep -q '_SwitchTile' lib/widgets/vrm/vrm_companion_overlay.dart"
echo ""

echo "6. Checking service implementations..."
run_test "VrmModelService.getAvailableModels" "grep -q 'getAvailableModels' lib/services/vrm/vrm_model_service.dart"
run_test "VrmAnimationService.play" "grep -q 'Future<void> play' lib/services/vrm/vrm_animation_service.dart"
run_test "VrmOverlaySettings.trackExpand" "grep -q 'trackExpand' lib/core/providers/vrm_overlay_settings.dart"
echo ""

echo "7. Running static analysis..."
ANALYSIS_OUTPUT=$(flutter analyze lib/widgets/vrm/vrm_companion_overlay.dart lib/services/vrm/ lib/core/providers/vrm_overlay_settings.dart 2>&1)
if echo "$ANALYSIS_OUTPUT" | grep -q "error"; then
    echo -e "${RED}Static analysis found errors${NC}"
    echo "$ANALYSIS_OUTPUT" | grep "error"
    FAILED=$((FAILED + 1))
else
    echo -e "${GREEN}Static analysis: 0 errors${NC}"
    PASSED=$((PASSED + 1))
fi
echo ""

echo "8. Checking documentation..."
run_test "Phase 4 issues doc exists" "test -f docs/vrm_model_view_phase4_issues.md"
run_test "Test summary doc exists" "test -f docs/PHASE4_BUILD_TEST_SUMMARY.md"
run_test "Manual test guide exists" "test -f docs/PHASE4_MANUAL_TEST_GUIDE.md"
echo ""

echo "=========================================="
echo "Test Results"
echo "=========================================="
echo -e "${GREEN}Passed: $PASSED${NC}"
echo -e "${RED}Failed: $FAILED${NC}"
echo -e "Total: $TOTAL"
echo ""

# Calculate percentage
if [ $TOTAL -gt 0 ]; then
    PERCENTAGE=$((PASSED * 100 / TOTAL))
    echo "Success Rate: ${PERCENTAGE}%"
fi

echo ""

# Final recommendation
if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}✅ All checks passed! Ready to build.${NC}"
    echo ""
    echo "Next steps:"
    echo "1. Run: flutter build apk --release"
    echo "2. Or run: flutter run"
    echo "3. Test on device using PHASE4_MANUAL_TEST_GUIDE.md"
    exit 0
else
    echo -e "${RED}❌ Some checks failed. Please review.${NC}"
    echo ""
    echo "Failed tests need to be fixed before building."
    exit 1
fi
