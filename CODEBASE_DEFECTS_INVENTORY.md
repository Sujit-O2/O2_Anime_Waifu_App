# O2 Anime Waifu App — Complete Code-Level Defects Inventory

> **Total Analyzed Files**: 1,877 Dart files
> **Files with Concrete Code Issues**: 682
> **Total Line-by-Line Code Defects**: 4878
> **Status of All Issues**: `NOT FIXED` / `OPEN`

---

## Issue Classification Summary

| Category | Severity | Defect Type | Total Instances | Impact & Remediation |
| :--- | :--- | :--- | :--- | :--- |
| `ERR_BARE_CATCH` | **CRITICAL** | Silent Failure / Missing Stack | **1,173** | Generic catch blocks without stacktrace forwarding swallow runtime crashes. Replace with `on SpecificException catch(e, st)`. |
| `STYLE_HARDCODED_COLOR` | **MEDIUM** | Design Token Drift | **1,807** | Hardcoded `Color(0xFF...)` values break dark mode / AMOLED theming. Migrate to `AppDesignTokens`. |
| `SAFETY_LATE_VAR` | **MEDIUM** | Uninitialized Late Variable | **684** | Late fields accessed before assignment crash with `LateInitializationError`. Replace with nullable types or factory builders. |
| `I18N_MISSING` | **HIGH** | Untranslated Hardcoded Strings | **673** | Untranslated strings marked `TODO(i18n)` break localization for Japanese, Spanish, and German locales. Extract to `.arb`. |
| `SAFETY_BANG_OPERATOR` | **HIGH** | Force-Unwrapping Null Check | **477** | Using `!` operator causes immediate red-screen crash when values are null. Replace with `?.` or default fallbacks `??`. |
| `CODE_TODO` | **MEDIUM** | Unfinished Feature / Tech Debt | **38** | Explicit TODO, FIXME, or HACK markers indicating incomplete logic or temporary workarounds. |
| `ERR_EMPTY_CATCH` | **CRITICAL** | Completely Swallowed Exceptions | **18** | Empty `catch(e) {}` blocks where errors disappear completely without any user notification or logging. |
| `LEAK_CONTROLLER` | **CRITICAL** | Undisposed TextEditingController | **6** | Text controllers created in widgets without calling `.dispose()`, causing permanent memory leaks. |
| `PERF_RAW_PRINT` | **HIGH** | Production stdout Print | **2** | Raw `print()` statements leaking logs to adb logcat and blocking the main UI thread during I/O. |

---

## File-by-File Line-Level Defect Catalog

### `config/app_themes.dart` (189 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00001 | Line 41 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0025)` bypassing AppDesignTokens |
| DEFECT-00002 | Line 42 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A0035)` bypassing AppDesignTokens |
| DEFECT-00003 | Line 43 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0018)` bypassing AppDesignTokens |
| DEFECT-00004 | Line 44 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FF0057)` bypassing AppDesignTokens |
| DEFECT-00005 | Line 45 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x66FF0057)` bypassing AppDesignTokens |
| DEFECT-00006 | Line 46 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x99FFFFFF)` bypassing AppDesignTokens |
| DEFECT-00007 | Line 47 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xCCFFFFFF)` bypassing AppDesignTokens |
| DEFECT-00008 | Line 48 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFFFFF)` bypassing AppDesignTokens |
| DEFECT-00009 | Line 49 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFAA00FF)` bypassing AppDesignTokens |
| DEFECT-00010 | Line 51 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-00011 | Line 54 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x22FF0057)` bypassing AppDesignTokens |
| DEFECT-00012 | Line 56 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x66000000)` bypassing AppDesignTokens |
| DEFECT-00013 | Line 57 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-00014 | Line 251 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D364)` bypassing AppDesignTokens |
| DEFECT-00015 | Line 252 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-00016 | Line 253 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4FA8)` bypassing AppDesignTokens |
| DEFECT-00017 | Line 254 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B35)` bypassing AppDesignTokens |
| DEFECT-00018 | Line 255 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |
| DEFECT-00019 | Line 256 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBB52FF)` bypassing AppDesignTokens |
| DEFECT-00020 | Line 257 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF607D8B)` bypassing AppDesignTokens |
| DEFECT-00021 | Line 258 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF455A64)` bypassing AppDesignTokens |
| DEFECT-00022 | Line 591 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1744)` bypassing AppDesignTokens |
| DEFECT-00023 | Line 592 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF880E4F)` bypassing AppDesignTokens |
| DEFECT-00024 | Line 593 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0003)` bypassing AppDesignTokens |
| DEFECT-00025 | Line 594 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |
| DEFECT-00026 | Line 598 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-00027 | Line 599 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-00028 | Line 600 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF020810)` bypassing AppDesignTokens |
| DEFECT-00029 | Line 601 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF18FFFF)` bypassing AppDesignTokens |
| DEFECT-00030 | Line 605 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB76E79)` bypassing AppDesignTokens |
| DEFECT-00031 | Line 606 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3E2723)` bypassing AppDesignTokens |
| DEFECT-00032 | Line 607 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0C0808)` bypassing AppDesignTokens |
| DEFECT-00033 | Line 608 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF7E7CE)` bypassing AppDesignTokens |
| DEFECT-00034 | Line 612 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF39FF14)` bypassing AppDesignTokens |
| DEFECT-00035 | Line 613 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00C853)` bypassing AppDesignTokens |
| DEFECT-00036 | Line 614 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF010D02)` bypassing AppDesignTokens |
| DEFECT-00037 | Line 615 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFADFF2F)` bypassing AppDesignTokens |
| DEFECT-00038 | Line 619 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-00039 | Line 620 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCE93D8)` bypassing AppDesignTokens |
| DEFECT-00040 | Line 621 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080010)` bypassing AppDesignTokens |
| DEFECT-00041 | Line 622 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF80AB)` bypassing AppDesignTokens |
| DEFECT-00042 | Line 626 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6D00)` bypassing AppDesignTokens |
| DEFECT-00043 | Line 627 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD50000)` bypassing AppDesignTokens |
| DEFECT-00044 | Line 628 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0C0200)` bypassing AppDesignTokens |
| DEFECT-00045 | Line 629 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFAB00)` bypassing AppDesignTokens |
| DEFECT-00046 | Line 633 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF80D8FF)` bypassing AppDesignTokens |
| DEFECT-00047 | Line 634 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4FC3F7)` bypassing AppDesignTokens |
| DEFECT-00048 | Line 635 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF020A10)` bypassing AppDesignTokens |
| DEFECT-00049 | Line 636 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE0F7FA)` bypassing AppDesignTokens |
| DEFECT-00050 | Line 640 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-00051 | Line 641 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCD7F32)` bypassing AppDesignTokens |
| DEFECT-00052 | Line 642 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0600)` bypassing AppDesignTokens |
| DEFECT-00053 | Line 643 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFF8E1)` bypassing AppDesignTokens |
| DEFECT-00054 | Line 647 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD500F9)` bypassing AppDesignTokens |
| DEFECT-00055 | Line 648 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6200EA)` bypassing AppDesignTokens |
| DEFECT-00056 | Line 649 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0010)` bypassing AppDesignTokens |
| DEFECT-00057 | Line 650 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEA80FC)` bypassing AppDesignTokens |
| DEFECT-00058 | Line 654 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1DE9B6)` bypassing AppDesignTokens |
| DEFECT-00059 | Line 655 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF006064)` bypassing AppDesignTokens |
| DEFECT-00060 | Line 656 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00080A)` bypassing AppDesignTokens |
| DEFECT-00061 | Line 657 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF84FFFF)` bypassing AppDesignTokens |
| DEFECT-00062 | Line 663 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-00063 | Line 664 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF00FF)` bypassing AppDesignTokens |
| DEFECT-00064 | Line 665 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0E27)` bypassing AppDesignTokens |
| DEFECT-00065 | Line 666 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FFFF)` bypassing AppDesignTokens |
| DEFECT-00066 | Line 670 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE0E3FF)` bypassing AppDesignTokens |
| DEFECT-00067 | Line 671 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9D8FD1)` bypassing AppDesignTokens |
| DEFECT-00068 | Line 672 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F0B1E)` bypassing AppDesignTokens |
| DEFECT-00069 | Line 673 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFC8B6FF)` bypassing AppDesignTokens |
| DEFECT-00070 | Line 677 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-00071 | Line 678 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1744)` bypassing AppDesignTokens |
| DEFECT-00072 | Line 679 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A00)` bypassing AppDesignTokens |
| DEFECT-00073 | Line 680 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-00074 | Line 684 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D9A3)` bypassing AppDesignTokens |
| DEFECT-00075 | Line 685 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5B3)` bypassing AppDesignTokens |
| DEFECT-00076 | Line 686 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1F1F)` bypassing AppDesignTokens |
| DEFECT-00077 | Line 687 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7FFF00)` bypassing AppDesignTokens |
| DEFECT-00078 | Line 691 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFC9A961)` bypassing AppDesignTokens |
| DEFECT-00079 | Line 692 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D2D44)` bypassing AppDesignTokens |
| DEFECT-00080 | Line 693 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D0D)` bypassing AppDesignTokens |
| DEFECT-00081 | Line 694 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE5D4B1)` bypassing AppDesignTokens |
| DEFECT-00082 | Line 699 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1744)` bypassing AppDesignTokens |
| DEFECT-00083 | Line 700 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF880E4F)` bypassing AppDesignTokens |
| DEFECT-00084 | Line 701 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0003)` bypassing AppDesignTokens |
| DEFECT-00085 | Line 702 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |
| DEFECT-00086 | Line 742 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFFFFF)` bypassing AppDesignTokens |
| DEFECT-00087 | Line 746 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF5F7FB)` bypassing AppDesignTokens |
| DEFECT-00088 | Line 749 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x140F172A)` bypassing AppDesignTokens |
| DEFECT-00089 | Line 753 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF101828)` bypassing AppDesignTokens |
| DEFECT-00090 | Line 756 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF475467)` bypassing AppDesignTokens |
| DEFECT-00091 | Line 759 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF667085)` bypassing AppDesignTokens |
| DEFECT-00092 | Line 762 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F172A)` bypassing AppDesignTokens |
| DEFECT-00093 | Line 1280 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0010)` bypassing AppDesignTokens |
| DEFECT-00094 | Line 1281 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3D0014)` bypassing AppDesignTokens |
| DEFECT-00095 | Line 1282 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6B0020)` bypassing AppDesignTokens |
| DEFECT-00096 | Line 1283 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0030)` bypassing AppDesignTokens |
| DEFECT-00097 | Line 1284 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000006)` bypassing AppDesignTokens |
| DEFECT-00098 | Line 1289 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000810)` bypassing AppDesignTokens |
| DEFECT-00099 | Line 1290 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF001A3D)` bypassing AppDesignTokens |
| DEFECT-00100 | Line 1291 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A004A)` bypassing AppDesignTokens |
| DEFECT-00101 | Line 1292 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF003040)` bypassing AppDesignTokens |
| DEFECT-00102 | Line 1293 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000408)` bypassing AppDesignTokens |
| DEFECT-00103 | Line 1298 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080404)` bypassing AppDesignTokens |
| DEFECT-00104 | Line 1299 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A1018)` bypassing AppDesignTokens |
| DEFECT-00105 | Line 1300 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3D2420)` bypassing AppDesignTokens |
| DEFECT-00106 | Line 1301 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0C08)` bypassing AppDesignTokens |
| DEFECT-00107 | Line 1302 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF040202)` bypassing AppDesignTokens |
| DEFECT-00108 | Line 1307 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000A02)` bypassing AppDesignTokens |
| DEFECT-00109 | Line 1308 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF003810)` bypassing AppDesignTokens |
| DEFECT-00110 | Line 1309 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF005020)` bypassing AppDesignTokens |
| DEFECT-00111 | Line 1310 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A4000)` bypassing AppDesignTokens |
| DEFECT-00112 | Line 1311 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000800)` bypassing AppDesignTokens |
| DEFECT-00113 | Line 1316 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF060010)` bypassing AppDesignTokens |
| DEFECT-00114 | Line 1317 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0040)` bypassing AppDesignTokens |
| DEFECT-00115 | Line 1318 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3A1060)` bypassing AppDesignTokens |
| DEFECT-00116 | Line 1319 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF200030)` bypassing AppDesignTokens |
| DEFECT-00117 | Line 1320 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF040008)` bypassing AppDesignTokens |
| DEFECT-00118 | Line 1325 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF060000)` bypassing AppDesignTokens |
| DEFECT-00119 | Line 1326 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3D0000)` bypassing AppDesignTokens |
| DEFECT-00120 | Line 1327 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF5E1400)` bypassing AppDesignTokens |
| DEFECT-00121 | Line 1328 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3D0A00)` bypassing AppDesignTokens |
| DEFECT-00122 | Line 1329 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0000)` bypassing AppDesignTokens |
| DEFECT-00123 | Line 1334 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000510)` bypassing AppDesignTokens |
| DEFECT-00124 | Line 1335 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF001830)` bypassing AppDesignTokens |
| DEFECT-00125 | Line 1336 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF003050)` bypassing AppDesignTokens |
| DEFECT-00126 | Line 1337 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF001A38)` bypassing AppDesignTokens |
| DEFECT-00127 | Line 1338 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000308)` bypassing AppDesignTokens |
| DEFECT-00128 | Line 1343 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080400)` bypassing AppDesignTokens |
| DEFECT-00129 | Line 1344 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3D2600)` bypassing AppDesignTokens |
| DEFECT-00130 | Line 1345 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF604000)` bypassing AppDesignTokens |
| DEFECT-00131 | Line 1346 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3D1800)` bypassing AppDesignTokens |
| DEFECT-00132 | Line 1347 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0500)` bypassing AppDesignTokens |
| DEFECT-00133 | Line 1352 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF040006)` bypassing AppDesignTokens |
| DEFECT-00134 | Line 1353 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF180028)` bypassing AppDesignTokens |
| DEFECT-00135 | Line 1354 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF380058)` bypassing AppDesignTokens |
| DEFECT-00136 | Line 1355 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF200038)` bypassing AppDesignTokens |
| DEFECT-00137 | Line 1356 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF040006)` bypassing AppDesignTokens |
| DEFECT-00138 | Line 1361 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000604)` bypassing AppDesignTokens |
| DEFECT-00139 | Line 1362 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF002818)` bypassing AppDesignTokens |
| DEFECT-00140 | Line 1363 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF004028)` bypassing AppDesignTokens |
| DEFECT-00141 | Line 1364 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF001828)` bypassing AppDesignTokens |
| DEFECT-00142 | Line 1365 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000402)` bypassing AppDesignTokens |
| DEFECT-00143 | Line 1372 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0E27)` bypassing AppDesignTokens |
| DEFECT-00144 | Line 1373 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F1A3A)` bypassing AppDesignTokens |
| DEFECT-00145 | Line 1374 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0F2E)` bypassing AppDesignTokens |
| DEFECT-00146 | Line 1375 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F1A2E)` bypassing AppDesignTokens |
| DEFECT-00147 | Line 1376 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF050709)` bypassing AppDesignTokens |
| DEFECT-00148 | Line 1381 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F0B1E)` bypassing AppDesignTokens |
| DEFECT-00149 | Line 1382 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0F3A)` bypassing AppDesignTokens |
| DEFECT-00150 | Line 1383 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D1B4E)` bypassing AppDesignTokens |
| DEFECT-00151 | Line 1384 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF14082F)` bypassing AppDesignTokens |
| DEFECT-00152 | Line 1385 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF060409)` bypassing AppDesignTokens |
| DEFECT-00153 | Line 1390 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A00)` bypassing AppDesignTokens |
| DEFECT-00154 | Line 1391 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3D1000)` bypassing AppDesignTokens |
| DEFECT-00155 | Line 1392 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF5E1400)` bypassing AppDesignTokens |
| DEFECT-00156 | Line 1393 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3D0A00)` bypassing AppDesignTokens |
| DEFECT-00157 | Line 1394 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0000)` bypassing AppDesignTokens |
| DEFECT-00158 | Line 1399 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1F1F)` bypassing AppDesignTokens |
| DEFECT-00159 | Line 1400 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF001A2E)` bypassing AppDesignTokens |
| DEFECT-00160 | Line 1401 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F2E3A)` bypassing AppDesignTokens |
| DEFECT-00161 | Line 1402 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1F28)` bypassing AppDesignTokens |
| DEFECT-00162 | Line 1403 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF040808)` bypassing AppDesignTokens |
| DEFECT-00163 | Line 1408 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D0D)` bypassing AppDesignTokens |
| DEFECT-00164 | Line 1409 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A2E)` bypassing AppDesignTokens |
| DEFECT-00165 | Line 1410 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D2D44)` bypassing AppDesignTokens |
| DEFECT-00166 | Line 1411 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF161625)` bypassing AppDesignTokens |
| DEFECT-00167 | Line 1412 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000000)` bypassing AppDesignTokens |
| DEFECT-00168 | Line 1417 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0010)` bypassing AppDesignTokens |
| DEFECT-00169 | Line 1418 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3D0014)` bypassing AppDesignTokens |
| DEFECT-00170 | Line 1419 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6B0020)` bypassing AppDesignTokens |
| DEFECT-00171 | Line 1420 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0030)` bypassing AppDesignTokens |
| DEFECT-00172 | Line 1421 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000006)` bypassing AppDesignTokens |
| DEFECT-00173 | Line 1615 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FF1744)` bypassing AppDesignTokens |
| DEFECT-00174 | Line 1617 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x3300E5FF)` bypassing AppDesignTokens |
| DEFECT-00175 | Line 1619 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33B76E79)` bypassing AppDesignTokens |
| DEFECT-00176 | Line 1621 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x3339FF14)` bypassing AppDesignTokens |
| DEFECT-00177 | Line 1623 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33B388FF)` bypassing AppDesignTokens |
| DEFECT-00178 | Line 1625 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FF6D00)` bypassing AppDesignTokens |
| DEFECT-00179 | Line 1627 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x3380D8FF)` bypassing AppDesignTokens |
| DEFECT-00180 | Line 1629 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FFD700)` bypassing AppDesignTokens |
| DEFECT-00181 | Line 1631 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33D500F9)` bypassing AppDesignTokens |
| DEFECT-00182 | Line 1633 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x331DE9B6)` bypassing AppDesignTokens |
| DEFECT-00183 | Line 1637 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x3300FF88)` bypassing AppDesignTokens |
| DEFECT-00184 | Line 1639 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33E0E3FF)` bypassing AppDesignTokens |
| DEFECT-00185 | Line 1641 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FF4500)` bypassing AppDesignTokens |
| DEFECT-00186 | Line 1643 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x3300D9A3)` bypassing AppDesignTokens |
| DEFECT-00187 | Line 1645 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33C9A961)` bypassing AppDesignTokens |
| DEFECT-00188 | Line 1648 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FF1744)` bypassing AppDesignTokens |
| DEFECT-00189 | Line 1859 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |

### `config/launcher_colors.dart` (20 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00190 | Line 1 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(#295) Hardcoded colors — 100+ Color(0xFF...) instances sc` |
| DEFECT-00191 | Line 19 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2D6F)` bypassing AppDesignTokens |
| DEFECT-00192 | Line 20 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B9D)` bypassing AppDesignTokens |
| DEFECT-00193 | Line 21 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8B5CF6)` bypassing AppDesignTokens |
| DEFECT-00194 | Line 22 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6B21A8)` bypassing AppDesignTokens |
| DEFECT-00195 | Line 23 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF06B6D4)` bypassing AppDesignTokens |
| DEFECT-00196 | Line 24 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF59E0B)` bypassing AppDesignTokens |
| DEFECT-00197 | Line 25 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF8C00)` bypassing AppDesignTokens |
| DEFECT-00198 | Line 26 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E676)` bypassing AppDesignTokens |
| DEFECT-00199 | Line 27 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEF4444)` bypassing AppDesignTokens |
| DEFECT-00200 | Line 28 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1025)` bypassing AppDesignTokens |
| DEFECT-00201 | Line 29 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF08000F)` bypassing AppDesignTokens |
| DEFECT-00202 | Line 30 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A1025)` bypassing AppDesignTokens |
| DEFECT-00203 | Line 36 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFFFFF)` bypassing AppDesignTokens |
| DEFECT-00204 | Line 37 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xB3FFFFFF)` bypassing AppDesignTokens |
| DEFECT-00205 | Line 38 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF160B22)` bypassing AppDesignTokens |
| DEFECT-00206 | Line 39 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A1440)` bypassing AppDesignTokens |
| DEFECT-00207 | Line 40 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6B7280)` bypassing AppDesignTokens |
| DEFECT-00208 | Line 53 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x99FFFFFF)` bypassing AppDesignTokens |
| DEFECT-00209 | Line 62 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xB3FFFFFF)` bypassing AppDesignTokens |

### `config/v2_upgrade_kit.dart` (21 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00210 | Line 56 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00211 | Line 64 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00212 | Line 90 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(#37): Hardcoded legacy colors — prefer AppDesignTokens vi` |
| DEFECT-00213 | Line 94 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5B7F)` bypassing AppDesignTokens |
| DEFECT-00214 | Line 95 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF5FE2FF)` bypassing AppDesignTokens |
| DEFECT-00215 | Line 96 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFC857)` bypassing AppDesignTokens |
| DEFECT-00216 | Line 97 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF090F18)` bypassing AppDesignTokens |
| DEFECT-00217 | Line 98 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF141E2D)` bypassing AppDesignTokens |
| DEFECT-00218 | Line 99 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x66202A3D)` bypassing AppDesignTokens |
| DEFECT-00219 | Line 100 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FFFFFF)` bypassing AppDesignTokens |
| DEFECT-00220 | Line 121 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5B7F)` bypassing AppDesignTokens |
| DEFECT-00221 | Line 127 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF5FE2FF)` bypassing AppDesignTokens |
| DEFECT-00222 | Line 133 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x38FFFFFF)` bypassing AppDesignTokens |
| DEFECT-00223 | Line 401 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x1FFFFFFF)` bypassing AppDesignTokens |
| DEFECT-00224 | Line 564 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `themeColor` risked NullCheckError |
| DEFECT-00225 | Line 652 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6DD5ED)` bypassing AppDesignTokens |
| DEFECT-00226 | Line 661 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5B7F)` bypassing AppDesignTokens |
| DEFECT-00227 | Line 943 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-00228 | Line 1171 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n): */ 'Confirm action',` |
| DEFECT-00229 | Line 1175 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n): */ 'This will remove the item from the list.',` |
| DEFECT-00230 | Line 1181 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `child: const Text(/* TODO(i18n): */ 'Cancel'),` |

### `core/accessibility/a11y_localization_coordinator.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00231 | Line 326 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `template` risked NullCheckError |
| DEFECT-00232 | Line 340 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00233 | Line 349 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/account/account_identity_coordinator.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00234 | Line 358 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/ai/ai_personalization_coordinator.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00235 | Line 579 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `diet` risked NullCheckError |

### `core/animations/animation_presets.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00236 | Line 139 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-00237 | Line 169 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEEEEEE)` bypassing AppDesignTokens |
| DEFECT-00238 | Line 170 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFDDDDDD)` bypassing AppDesignTokens |
| DEFECT-00239 | Line 171 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEEEEEE)` bypassing AppDesignTokens |

### `core/animations/premium_transitions.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00240 | Line 137 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-00241 | Line 138 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleAnim` |
| DEFECT-00242 | Line 234 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-00243 | Line 235 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scale` |
| DEFECT-00244 | Line 276 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_stagger` |
| DEFECT-00245 | Line 312 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-00246 | Line 337 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `duration` risked NullCheckError |

### `core/app_bootstrapper.dart` (12 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00247 | Line 87 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00248 | Line 143 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00249 | Line 150 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00250 | Line 157 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00251 | Line 164 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00252 | Line 171 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00253 | Line 177 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00254 | Line 200 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (fcmError) {` |
| DEFECT-00255 | Line 286 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0030)` bypassing AppDesignTokens |
| DEFECT-00256 | Line 350 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00257 | Line 361 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00258 | Line 379 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/app_config.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00259 | Line 55 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/assets/asset_manifest.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00260 | Line 106 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `attribution` risked NullCheckError |

### `core/audio/voice_audio_pipeline_coordinator.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00261 | Line 519 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastSpeechDetectedAt` risked NullCheckError |
| DEFECT-00262 | Line 601 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentMicLease` risked NullCheckError |
| DEFECT-00263 | Line 604 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentMicLease` risked NullCheckError |
| DEFECT-00264 | Line 606 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentMicLease` risked NullCheckError |
| DEFECT-00265 | Line 617 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentMicLease` risked NullCheckError |
| DEFECT-00266 | Line 634 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentMicLease` risked NullCheckError |

### `core/backend/backend_hardening.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00267 | Line 158 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00268 | Line 177 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00269 | Line 187 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00270 | Line 200 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00271 | Line 208 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00272 | Line 299 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00273 | Line 312 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00274 | Line 348 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00275 | Line 364 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/base_repository.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00276 | Line 46 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00277 | Line 368 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_store` |
| DEFECT-00278 | Line 372 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `ready` |

### `core/batch_operations_helper.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00279 | Line 10 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_currentBatch` |
| DEFECT-00280 | Line 135 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00281 | Line 157 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/billing/billing_entitlement_coordinator.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00282 | Line 388 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `expirationDate` risked NullCheckError |
| DEFECT-00283 | Line 446 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `expirationDate` risked NullCheckError |
| DEFECT-00284 | Line 509 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `receipt` risked NullCheckError |
| DEFECT-00285 | Line 657 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `expirationDate` risked NullCheckError |
| DEFECT-00286 | Line 678 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00287 | Line 730 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentStoreAccount` risked NullCheckError |
| DEFECT-00288 | Line 731 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentStoreAccount` risked NullCheckError |
| DEFECT-00289 | Line 766 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00290 | Line 815 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/boot/startup_dependency_graph.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00291 | Line 246 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/boot/startup_migration_coordinator.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00292 | Line 150 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00293 | Line 197 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (resetErr) {` |

### `core/boot/startup_smoke_test_runner.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00294 | Line 41 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00295 | Line 75 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00296 | Line 104 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/cache/multi_level_cache.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00297 | Line 178 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-00298 | Line 178 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-00299 | Line 207 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00300 | Line 228 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00301 | Line 239 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00302 | Line 249 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/cache/prefs_cache.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00303 | Line 32 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00304 | Line 37 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-00305 | Line 37 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-00306 | Line 90 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-00307 | Line 95 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-00308 | Line 100 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-00309 | Line 105 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-00310 | Line 110 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-00311 | Line 115 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |

### `core/code_ideas/background_scheduler_controller.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00312 | Line 238 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00313 | Line 266 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `nextScheduledTime` risked NullCheckError |

### `core/code_ideas/process_safety_recovery_controller.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00314 | Line 340 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/connectivity_bloc.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00315 | Line 38 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `results` |
| DEFECT-00316 | Line 41 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/connectivity_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00317 | Line 18 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/di/locator.config.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00318 | Line 5 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(A17): Once the following pubspec entries are added:` |

### `core/events/app_events.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00319 | Line 40 | HIGH | `PERF_RAW_PRINT` | Raw stdout print() statement present in production source |

### `core/firestore/firestore_projection.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00320 | Line 29 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/future_ideas/companion_relationship_depth_coordinator.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00321 | Line 899 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/future_ideas/trust_education_platform_coordinator.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00322 | Line 1664 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00323 | Line 1971 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/image_cache_manager.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00324 | Line 152 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_cacheManager` risked NullCheckError |

### `core/large_blob_store.dart` (11 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00325 | Line 61 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on TimeoutException catch (e) {` |
| DEFECT-00326 | Line 74 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00327 | Line 124 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on TimeoutException catch (e) {` |
| DEFECT-00328 | Line 130 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00329 | Line 168 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on TimeoutException catch (e) {` |
| DEFECT-00330 | Line 173 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00331 | Line 196 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on TimeoutException catch (e) {` |
| DEFECT-00332 | Line 202 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00333 | Line 215 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on TimeoutException catch (e) {` |
| DEFECT-00334 | Line 220 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00335 | Line 236 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/mixins/disposal_mixins.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00336 | Line 44 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00337 | Line 55 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00338 | Line 112 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00339 | Line 163 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-00340 | Line 163 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-00341 | Line 213 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-00342 | Line 213 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-00343 | Line 223 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-00344 | Line 223 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-00345 | Line 234 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-00346 | Line 234 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-00347 | Line 243 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-00348 | Line 243 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |

### `core/network/network_integration_coordinator.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00349 | Line 488 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00350 | Line 526 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00351 | Line 659 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00352 | Line 831 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tokenRefreshCompleter` risked NullCheckError |
| DEFECT-00353 | Line 833 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tokenRefreshCompleter` risked NullCheckError |
| DEFECT-00354 | Line 864 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on MissingPluginException catch (e) {` |
| DEFECT-00355 | Line 867 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |
| DEFECT-00356 | Line 870 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/observability/crashlytics_reporter.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00357 | Line 21 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00358 | Line 61 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00359 | Line 84 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/observability/observability_navigator_observer.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00360 | Line 49 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `listener` |

### `core/platform/android_compatibility.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00361 | Line 50 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on Exception catch (e) {` |

### `core/platform/android_hardening.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00362 | Line 69 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00363 | Line 82 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on Exception catch (e) {` |
| DEFECT-00364 | Line 116 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on Exception catch (e) {` |
| DEFECT-00365 | Line 176 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00366 | Line 189 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/platform/device_integration_coordinator.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00367 | Line 398 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on MissingPluginException catch (e) {` |
| DEFECT-00368 | Line 401 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |
| DEFECT-00369 | Line 404 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/product_ideas/companion_evolution_progression_coordinator.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00370 | Line 610 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastHandoff` risked NullCheckError |
| DEFECT-00371 | Line 619 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastHandoff` risked NullCheckError |
| DEFECT-00372 | Line 622 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastHandoff` risked NullCheckError |
| DEFECT-00373 | Line 623 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastHandoff` risked NullCheckError |
| DEFECT-00374 | Line 624 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastHandoff` risked NullCheckError |
| DEFECT-00375 | Line 625 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastHandoff` risked NullCheckError |
| DEFECT-00376 | Line 634 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastHandoff` risked NullCheckError |
| DEFECT-00377 | Line 966 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `bespokeCompanionNickname` risked NullCheckError |

### `core/product_ideas/life_simulation_retention_coordinator.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00378 | Line 560 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00379 | Line 699 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `expiresAt` risked NullCheckError |
| DEFECT-00380 | Line 774 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `expiresAt` risked NullCheckError |

### `core/providers/app_providers.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00381 | Line 104 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00382 | Line 114 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/providers/auth_gate_provider.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00383 | Line 147 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00384 | Line 190 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/providers/companion_profile_provider.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00385 | Line 36 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_active` risked NullCheckError |
| DEFECT-00386 | Line 97 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00387 | Line 212 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00388 | Line 223 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_active` risked NullCheckError |

### `core/providers/persona_provider.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00389 | Line 91 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00390 | Line 96 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/providers/settings_provider.dart` (23 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00391 | Line 458 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00392 | Line 464 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00393 | Line 471 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `customChatImagePath` risked NullCheckError |
| DEFECT-00394 | Line 562 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00395 | Line 567 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00396 | Line 579 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00397 | Line 584 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00398 | Line 600 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00399 | Line 605 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00400 | Line 694 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00401 | Line 700 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00402 | Line 763 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00403 | Line 774 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00404 | Line 861 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00405 | Line 867 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00406 | Line 1189 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |
| DEFECT-00407 | Line 1195 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00408 | Line 1198 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00409 | Line 1239 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |
| DEFECT-00410 | Line 1243 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00411 | Line 1250 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00412 | Line 1513 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-00413 | Line 1517 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/qa/app_lifecycle_qa_coordinator.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00414 | Line 201 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/repositories/user_settings_repository.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00415 | Line 20 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00416 | Line 36 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/repositories/weather_repository.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00417 | Line 71 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/router/app_router.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00418 | Line 256 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Migrate to go_router` |
| DEFECT-00419 | Line 257 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Organize into sub-sections with barrel files` |
| DEFECT-00420 | Line 843 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `route` |

### `core/router/route_groups.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00421 | Line 2 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: group sub-routers` |

### `core/security/data_retention_service.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00422 | Line 201 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00423 | Line 246 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00424 | Line 262 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00425 | Line 355 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/security/restricted_environment_handler.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00426 | Line 84 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |
| DEFECT-00427 | Line 87 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00428 | Line 103 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |
| DEFECT-00429 | Line 106 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/security/secret_audit.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00430 | Line 168 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/security/secure_defaults.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00431 | Line 68 | MEDIUM | `CODE_TODO` | Technical debt marker: `/// TODO: set to `true` once `sqflite_sqlcipher` is added to pubs` |
| DEFECT-00432 | Line 165 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00433 | Line 174 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/services/animation_coordinator.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00434 | Line 75 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-00435 | Line 75 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-00436 | Line 140 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/services/asset_precache_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00437 | Line 36 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00438 | Line 53 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/services/battery_aware_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00439 | Line 75 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00440 | Line 79 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/services/device_tier_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00441 | Line 102 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/services/haptic_gate.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00442 | Line 31 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/services/memory_pressure_handler.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00443 | Line 131 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00444 | Line 142 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00445 | Line 159 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00446 | Line 175 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00447 | Line 184 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-00448 | Line 184 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |

### `core/services/storage_maintenance_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00449 | Line 33 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e2) {` |
| DEFECT-00450 | Line 57 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/services/widget_refresh_coordinator.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00451 | Line 74 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00452 | Line 100 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00453 | Line 107 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00454 | Line 114 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/state/app_state_container.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00455 | Line 384 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `scope` risked NullCheckError |
| DEFECT-00456 | Line 405 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `scope` risked NullCheckError |
| DEFECT-00457 | Line 415 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `scope` risked NullCheckError |
| DEFECT-00458 | Line 428 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `scope` risked NullCheckError |
| DEFECT-00459 | Line 438 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `scope` risked NullCheckError |
| DEFECT-00460 | Line 446 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-00461 | Line 613 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_value` |
| DEFECT-00462 | Line 646 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |

### `core/state/app_state_lifecycle_coordinator.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00463 | Line 744 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/system_prompt_builder.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00464 | Line 245 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `core/theme/app_contrast.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00465 | Line 55 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000000)` bypassing AppDesignTokens |
| DEFECT-00466 | Line 56 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFFFFF)` bypassing AppDesignTokens |

### `core/theme/app_theme_extension.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00467 | Line 120 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0025)` bypassing AppDesignTokens |
| DEFECT-00468 | Line 121 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A0035)` bypassing AppDesignTokens |
| DEFECT-00469 | Line 122 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0018)` bypassing AppDesignTokens |
| DEFECT-00470 | Line 123 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FF0057)` bypassing AppDesignTokens |
| DEFECT-00471 | Line 124 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x66FF0057)` bypassing AppDesignTokens |
| DEFECT-00472 | Line 125 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x99FFFFFF)` bypassing AppDesignTokens |
| DEFECT-00473 | Line 126 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xCCFFFFFF)` bypassing AppDesignTokens |
| DEFECT-00474 | Line 127 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFFFFF)` bypassing AppDesignTokens |
| DEFECT-00475 | Line 128 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFAA00FF)` bypassing AppDesignTokens |
| DEFECT-00476 | Line 129 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-00477 | Line 130 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x66000000)` bypassing AppDesignTokens |
| DEFECT-00478 | Line 132 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-00479 | Line 135 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x22FF0057)` bypassing AppDesignTokens |

### `core/theme/ui_ux_design_system_coordinator.dart` (36 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00480 | Line 204 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `actionLabel` risked NullCheckError |
| DEFECT-00481 | Line 299 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x1FFFFFFF)` bypassing AppDesignTokens |
| DEFECT-00482 | Line 300 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FFFFFF)` bypassing AppDesignTokens |
| DEFECT-00483 | Line 358 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6750A4)` bypassing AppDesignTokens |
| DEFECT-00484 | Line 359 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1E1A22)` bypassing AppDesignTokens |
| DEFECT-00485 | Line 514 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x1F888888)` bypassing AppDesignTokens |
| DEFECT-00486 | Line 515 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x8AFFFFFF)` bypassing AppDesignTokens |
| DEFECT-00487 | Line 619 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00488 | Line 937 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFFFFF)` bypassing AppDesignTokens |
| DEFECT-00489 | Line 938 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000000)` bypassing AppDesignTokens |
| DEFECT-00490 | Line 956 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF141218)` bypassing AppDesignTokens |
| DEFECT-00491 | Line 959 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF211F26)` bypassing AppDesignTokens |
| DEFECT-00492 | Line 962 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2B2930)` bypassing AppDesignTokens |
| DEFECT-00493 | Line 965 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF938F99)` bypassing AppDesignTokens |
| DEFECT-00494 | Line 968 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE6E1E5)` bypassing AppDesignTokens |
| DEFECT-00495 | Line 971 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFC4C7C5)` bypassing AppDesignTokens |
| DEFECT-00496 | Line 1010 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00497 | Line 1012 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-00498 | Line 1014 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF44336)` bypassing AppDesignTokens |
| DEFECT-00499 | Line 1016 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-00500 | Line 1018 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB300)` bypassing AppDesignTokens |
| DEFECT-00501 | Line 1020 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9E9E9E)` bypassing AppDesignTokens |
| DEFECT-00502 | Line 1127 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF322F35)` bypassing AppDesignTokens |
| DEFECT-00503 | Line 1128 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF5EFF7)` bypassing AppDesignTokens |
| DEFECT-00504 | Line 1145 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD0BCFF)` bypassing AppDesignTokens |
| DEFECT-00505 | Line 1246 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB300)` bypassing AppDesignTokens |
| DEFECT-00506 | Line 1248 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-00507 | Line 1250 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF757575)` bypassing AppDesignTokens |
| DEFECT-00508 | Line 1265 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00509 | Line 1419 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD0BCFF)` bypassing AppDesignTokens |
| DEFECT-00510 | Line 1625 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-00511 | Line 1652 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1E1A22)` bypassing AppDesignTokens |
| DEFECT-00512 | Line 1666 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x66FFFFFF)` bypassing AppDesignTokens |
| DEFECT-00513 | Line 1700 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD0BCFF)` bypassing AppDesignTokens |
| DEFECT-00514 | Line 1701 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCAC4D0)` bypassing AppDesignTokens |
| DEFECT-00515 | Line 1707 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79747E)` bypassing AppDesignTokens |

### `core/widgets/launcher_experience/widget_refresh_debouncer.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00516 | Line 61 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_pendingCompleter` risked NullCheckError |

### `core/widgets/optimistic_action.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00517 | Line 72 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_optimistic` |
| DEFECT-00518 | Line 92 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00519 | Line 151 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00520 | Line 240 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `core/widgets/optimized_image.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00521 | Line 255 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-00522 | Line 256 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |

### `debug/wakeword_debug.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00523 | Line 57 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `).showSnackBar(SnackBar(content: Text(/* TODO(i18n) */ msg)));` |
| DEFECT-00524 | Line 67 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `title: const Text(/* TODO(i18n) */ 'Wakeword Debug'),` |
| DEFECT-00525 | Line 116 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text(/* TODO(i18n) */ 'Start'),` |
| DEFECT-00526 | Line 121 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text(/* TODO(i18n) */ 'Stop'),` |
| DEFECT-00527 | Line 126 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text(/* TODO(i18n) */ 'Restart'),` |
| DEFECT-00528 | Line 131 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text(/* TODO(i18n) */ 'Test trigger'),` |
| DEFECT-00529 | Line 143 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No keywords available (service not initialised)` |
| DEFECT-00530 | Line 157 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `child: const Text(/* TODO(i18n) */ 'Test'),` |

### `main.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00531 | Line 160 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `models/ai_companion_profile.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00532 | Line 400 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-00533 | Line 400 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-00534 | Line 448 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4F87)` bypassing AppDesignTokens |
| DEFECT-00535 | Line 449 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF42D9F5)` bypassing AppDesignTokens |
| DEFECT-00536 | Line 450 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFC857)` bypassing AppDesignTokens |
| DEFECT-00537 | Line 451 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79E38B)` bypassing AppDesignTokens |
| DEFECT-00538 | Line 452 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB49AFF)` bypassing AppDesignTokens |
| DEFECT-00539 | Line 453 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF665C)` bypassing AppDesignTokens |
| DEFECT-00540 | Line 454 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8BD8FF)` bypassing AppDesignTokens |

### `models/manga_models.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00541 | Line 176 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `title` risked NullCheckError |

### `models/waifu_profile.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00542 | Line 275 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00543 | Line 295 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1744)` bypassing AppDesignTokens |
| DEFECT-00544 | Line 324 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7DD8FF)` bypassing AppDesignTokens |
| DEFECT-00545 | Line 353 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-00546 | Line 382 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6D00)` bypassing AppDesignTokens |

### `screens/admin/ab_testing_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00547 | Line 91 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-00548 | Line 97 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-00549 | Line 124 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-00550 | Line 212 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-00551 | Line 220 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-00552 | Line 304 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |
| DEFECT-00553 | Line 401 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-00554 | Line 1 | CRITICAL | `LEAK_CONTROLLER` | 2 TextEditingController instances in State without dispose() |

### `screens/admin/achievement_manager_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00555 | Line 73 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEAB308)` bypassing AppDesignTokens |
| DEFECT-00556 | Line 79 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEAB308)` bypassing AppDesignTokens |
| DEFECT-00557 | Line 100 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEAB308)` bypassing AppDesignTokens |
| DEFECT-00558 | Line 115 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEAB308)` bypassing AppDesignTokens |
| DEFECT-00559 | Line 174 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEAB308)` bypassing AppDesignTokens |
| DEFECT-00560 | Line 210 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |

### `screens/admin/admin_hub_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00561 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_searchController` |

### `screens/admin/admin_panel_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00562 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabCtrl` |
| DEFECT-00563 | Line 35 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00564 | Line 66 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00565 | Line 84 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/admin/crash_reporting_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00566 | Line 46 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF97316)` bypassing AppDesignTokens |
| DEFECT-00567 | Line 48 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEAB308)` bypassing AppDesignTokens |

### `screens/admin/developer_menu_screen.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00568 | Line 130 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_info` risked NullCheckError |
| DEFECT-00569 | Line 204 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `info` risked NullCheckError |
| DEFECT-00570 | Line 212 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `info` risked NullCheckError |

### `screens/admin/discord_integration_panel_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00571 | Line 55 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/admin/firebase_cleanup_panel.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00572 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-00573 | Line 116 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00574 | Line 146 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00575 | Line 324 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_deletionStatus` risked NullCheckError |
| DEFECT-00576 | Line 329 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_deletionStatus` risked NullCheckError |
| DEFECT-00577 | Line 337 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_deletionStatus` risked NullCheckError |

### `screens/admin/performance_monitoring_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00578 | Line 181 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEAB308)` bypassing AppDesignTokens |

### `screens/ai_advanced/ai_chef_page.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00579 | Line 52 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_emptyStateCtrl` |
| DEFECT-00580 | Line 210 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on AiChefException catch (e) {` |
| DEFECT-00581 | Line 227 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00582 | Line 264 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00583 | Line 588 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0025)` bypassing AppDesignTokens |
| DEFECT-00584 | Line 825 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B35)` bypassing AppDesignTokens |
| DEFECT-00585 | Line 853 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/ai_advanced/ai_content_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00586 | Line 33 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/ai_advanced/ai_copilot_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00587 | Line 311 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_sentiment` risked NullCheckError |
| DEFECT-00588 | Line 313 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_sentiment` risked NullCheckError |

### `screens/ai_advanced/ai_fashion_stylist_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00589 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_emptyStateCtrl` |
| DEFECT-00590 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_resultRevealCtrl` |
| DEFECT-00591 | Line 111 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00592 | Line 458 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/ai_advanced/ai_therapist_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00593 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_moodBreathCtrl` |
| DEFECT-00594 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_avatarGlowCtrl` |

### `screens/ai_advanced/conversation_mode_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00595 | Line 21 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |
| DEFECT-00596 | Line 22 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-00597 | Line 23 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00598 | Line 24 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-00599 | Line 25 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |

### `screens/ai_advanced/emotional_ai_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00600 | Line 31 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00601 | Line 32 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-00602 | Line 33 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-00603 | Line 34 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF44336)` bypassing AppDesignTokens |
| DEFECT-00604 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |
| DEFECT-00605 | Line 148 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_detected` risked NullCheckError |
| DEFECT-00606 | Line 164 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_detected` risked NullCheckError |
| DEFECT-00607 | Line 179 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_detected` risked NullCheckError |
| DEFECT-00608 | Line 186 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_detected` risked NullCheckError |
| DEFECT-00609 | Line 193 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_detected` risked NullCheckError |
| DEFECT-00610 | Line 235 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_trend` risked NullCheckError |
| DEFECT-00611 | Line 260 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_detected` risked NullCheckError |
| DEFECT-00612 | Line 351 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_detected` risked NullCheckError |

### `screens/ai_advanced/persona_mix_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00613 | Line 22 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B6B)` bypassing AppDesignTokens |
| DEFECT-00614 | Line 34 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9FF3)` bypassing AppDesignTokens |
| DEFECT-00615 | Line 40 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD93D)` bypassing AppDesignTokens |
| DEFECT-00616 | Line 46 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF74B9FF)` bypassing AppDesignTokens |

### `screens/ai_advanced/voice_conversation_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00617 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseController` |
| DEFECT-00618 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseAnimation` |
| DEFECT-00619 | Line 121 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00620 | Line 231 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7B2D8E)` bypassing AppDesignTokens |
| DEFECT-00621 | Line 304 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7B2D8E)` bypassing AppDesignTokens |
| DEFECT-00622 | Line 380 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0B15)` bypassing AppDesignTokens |

### `screens/ai_advanced/voice_emotion_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00623 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-00624 | Line 47 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00625 | Line 48 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-00626 | Line 49 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF44336)` bypassing AppDesignTokens |
| DEFECT-00627 | Line 50 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-00628 | Line 51 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-00629 | Line 52 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |
| DEFECT-00630 | Line 53 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF607D8B)` bypassing AppDesignTokens |

### `screens/ai_tools/ai_art_generator_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00631 | Line 18 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00632 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-00633 | Line 97 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF191621)` bypassing AppDesignTokens |
| DEFECT-00634 | Line 569 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF25212F)` bypassing AppDesignTokens |

### `screens/ai_tools/ai_debug_panel_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00635 | Line 12 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00636 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabController` |
| DEFECT-00637 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-00638 | Line 307 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080C14)` bypassing AppDesignTokens |

### `screens/ai_tools/ai_personality_modes_page.dart` (11 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00639 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_instructionCtrl` |
| DEFECT-00640 | Line 53 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-00641 | Line 54 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-00642 | Line 64 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-00643 | Line 65 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-00644 | Line 74 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF76FF03)` bypassing AppDesignTokens |
| DEFECT-00645 | Line 75 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF76FF03)` bypassing AppDesignTokens |
| DEFECT-00646 | Line 85 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-00647 | Line 86 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-00648 | Line 96 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1744)` bypassing AppDesignTokens |
| DEFECT-00649 | Line 97 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1744)` bypassing AppDesignTokens |

### `screens/ai_tools/code_generator_page.dart` (18 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00650 | Line 17 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00651 | Line 26 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00652 | Line 34 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_typewriterCtrl` |
| DEFECT-00653 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_emptyStateCtrl` |
| DEFECT-00654 | Line 176 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00655 | Line 178 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6A9955)` bypassing AppDesignTokens |
| DEFECT-00656 | Line 180 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCE9178)` bypassing AppDesignTokens |
| DEFECT-00657 | Line 183 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4EC9B0)` bypassing AppDesignTokens |
| DEFECT-00658 | Line 185 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFC586C0)` bypassing AppDesignTokens |
| DEFECT-00659 | Line 187 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF569CD6)` bypassing AppDesignTokens |
| DEFECT-00660 | Line 190 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB5CEA8)` bypassing AppDesignTokens |
| DEFECT-00661 | Line 197 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-00662 | Line 199 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF569CD6)` bypassing AppDesignTokens |
| DEFECT-00663 | Line 559 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00664 | Line 562 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00665 | Line 572 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00666 | Line 580 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00667 | Line 614 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/ai_tools/dream_interpreter_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00668 | Line 14 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00669 | Line 22 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00670 | Line 123 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0E1023)` bypassing AppDesignTokens |
| DEFECT-00671 | Line 125 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0F2E)` bypassing AppDesignTokens |
| DEFECT-00672 | Line 260 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C3AED)` bypassing AppDesignTokens |
| DEFECT-00673 | Line 261 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFDB2777)` bypassing AppDesignTokens |

### `screens/ai_tools/journaling_assistant_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00674 | Line 14 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00675 | Line 24 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00676 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_moodBreathCtrl` |
| DEFECT-00677 | Line 33 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entryAnimCtrl` |

### `screens/ai_tools/language_translator_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00678 | Line 11 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00679 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-00680 | Line 198 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080A14)` bypassing AppDesignTokens |
| DEFECT-00681 | Line 572 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF12121E)` bypassing AppDesignTokens |

### `screens/ai_tools/life_advice_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00682 | Line 24 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00683 | Line 33 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |

### `screens/ai_tools/manga_translator_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00684 | Line 16 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00685 | Line 24 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00686 | Line 88 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_image` risked NullCheckError |

### `screens/ai_tools/multi_turn_reasoning_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00687 | Line 16 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00688 | Line 25 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00689 | Line 33 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_emptyStateCtrl` |
| DEFECT-00690 | Line 34 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bubbleSlideCtrl` |

### `screens/ai_tools/poem_generator_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00691 | Line 11 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00692 | Line 20 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00693 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrlAnim` |

### `screens/ai_tools/recipe_recommender_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00694 | Line 22 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00695 | Line 33 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-00696 | Line 233 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-00697 | Line 331 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF090710)` bypassing AppDesignTokens |
| DEFECT-00698 | Line 788 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_meal` risked NullCheckError |
| DEFECT-00699 | Line 792 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_meal` risked NullCheckError |
| DEFECT-00700 | Line 802 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_meal` risked NullCheckError |
| DEFECT-00701 | Line 812 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_meal` risked NullCheckError |
| DEFECT-00702 | Line 814 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_meal` risked NullCheckError |
| DEFECT-00703 | Line 818 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_meal` risked NullCheckError |
| DEFECT-00704 | Line 820 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_meal` risked NullCheckError |
| DEFECT-00705 | Line 860 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_meal` risked NullCheckError |
| DEFECT-00706 | Line 896 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_meal` risked NullCheckError |

### `screens/ai_tools/relationship_advice_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00707 | Line 17 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00708 | Line 27 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00709 | Line 59 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |

### `screens/ai_tools/relationship_coach_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00710 | Line 14 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00711 | Line 23 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00712 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-00713 | Line 351 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFDB2777)` bypassing AppDesignTokens |

### `screens/ai_tools/writing_helper_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00714 | Line 20 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO: Ensure TextEditingController is disposed` |
| DEFECT-00715 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-00716 | Line 455 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8B44FD)` bypassing AppDesignTokens |

### `screens/auth/auth_guard_screen.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00717 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_authGate` |

### `screens/battery/simulator_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00718 | Line 257 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_status` risked NullCheckError |
| DEFECT-00719 | Line 335 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1025)` bypassing AppDesignTokens |
| DEFECT-00720 | Line 432 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-00721 | Line 444 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-00722 | Line 457 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-00723 | Line 493 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-00724 | Line 494 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-00725 | Line 601 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_status` risked NullCheckError |

### `screens/chat/chat_home_page.dart` (57 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00726 | Line 139 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(#298,#5) God Object — _ChatHomePageState was ~5843 lines ` |
| DEFECT-00727 | Line 173 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animationController` |
| DEFECT-00728 | Line 247 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(#14,#5) God Object: 175-line prompt logic extracted to li` |
| DEFECT-00729 | Line 491 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_lifecycleScopeId` |
| DEFECT-00730 | Line 763 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00731 | Line 782 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00732 | Line 824 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00733 | Line 946 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00734 | Line 1033 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00735 | Line 1118 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00736 | Line 1174 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00737 | Line 1330 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00738 | Line 1399 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00739 | Line 1413 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00740 | Line 1446 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00741 | Line 1454 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00742 | Line 1490 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00743 | Line 1529 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |
| DEFECT-00744 | Line 1614 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00745 | Line 1644 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00746 | Line 1972 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00747 | Line 1998 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00748 | Line 2206 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00749 | Line 2424 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00750 | Line 2545 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00751 | Line 2617 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00752 | Line 2626 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00753 | Line 2631 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00754 | Line 2636 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00755 | Line 2736 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00756 | Line 2767 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00757 | Line 2828 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00758 | Line 2959 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00759 | Line 3117 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00760 | Line 3178 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00761 | Line 3277 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00762 | Line 3593 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00763 | Line 4007 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00764 | Line 4097 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `imagePath` risked NullCheckError |
| DEFECT-00765 | Line 4116 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00766 | Line 4131 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `imagePath` risked NullCheckError |
| DEFECT-00767 | Line 4324 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00768 | Line 4342 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00769 | Line 4383 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00770 | Line 4445 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00771 | Line 4466 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `active` risked NullCheckError |
| DEFECT-00772 | Line 4651 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00773 | Line 4728 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00774 | Line 4933 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00775 | Line 5002 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00776 | Line 5012 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00777 | Line 5037 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00778 | Line 5736 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9B59B6)` bypassing AppDesignTokens |
| DEFECT-00779 | Line 5788 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00780 | Line 5904 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00781 | Line 5927 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00782 | Line 6126 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `screens/chat/chat_orchestrators.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00783 | Line 132 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00784 | Line 211 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00785 | Line 223 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/chat/chat_screen_components.dart` (10 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00786 | Line 54 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-00787 | Line 55 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-00788 | Line 56 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleAnim` |
| DEFECT-00789 | Line 57 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_opacityAnim` |
| DEFECT-00790 | Line 166 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-00791 | Line 167 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_anims` |
| DEFECT-00792 | Line 317 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1225)` bypassing AppDesignTokens |
| DEFECT-00793 | Line 698 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0B2E)` bypassing AppDesignTokens |
| DEFECT-00794 | Line 704 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |
| DEFECT-00795 | Line 736 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |

### `screens/companion/companion_engine_page.dart` (32 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00796 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0B0614)` bypassing AppDesignTokens |
| DEFECT-00797 | Line 43 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x332A1B3D)` bypassing AppDesignTokens |
| DEFECT-00798 | Line 113 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33B57BFF)` bypassing AppDesignTokens |
| DEFECT-00799 | Line 114 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x66B57BFF)` bypassing AppDesignTokens |
| DEFECT-00800 | Line 140 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB57BFF)` bypassing AppDesignTokens |
| DEFECT-00801 | Line 151 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00802 | Line 204 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FF6B9D)` bypassing AppDesignTokens |
| DEFECT-00803 | Line 205 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xAAFF6B9D)` bypassing AppDesignTokens |
| DEFECT-00804 | Line 231 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB57BFF)` bypassing AppDesignTokens |
| DEFECT-00805 | Line 241 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B9D)` bypassing AppDesignTokens |
| DEFECT-00806 | Line 250 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |
| DEFECT-00807 | Line 258 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB57BFF)` bypassing AppDesignTokens |
| DEFECT-00808 | Line 273 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |
| DEFECT-00809 | Line 275 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB57BFF)` bypassing AppDesignTokens |
| DEFECT-00810 | Line 277 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB57BFF)` bypassing AppDesignTokens |
| DEFECT-00811 | Line 279 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B9D)` bypassing AppDesignTokens |
| DEFECT-00812 | Line 281 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFC107)` bypassing AppDesignTokens |
| DEFECT-00813 | Line 283 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEF4444)` bypassing AppDesignTokens |
| DEFECT-00814 | Line 301 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |
| DEFECT-00815 | Line 303 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB57BFF)` bypassing AppDesignTokens |
| DEFECT-00816 | Line 305 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B9D)` bypassing AppDesignTokens |
| DEFECT-00817 | Line 307 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEF4444)` bypassing AppDesignTokens |
| DEFECT-00818 | Line 325 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `resultSummary` risked NullCheckError |
| DEFECT-00819 | Line 327 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `error` risked NullCheckError |
| DEFECT-00820 | Line 328 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEF4444)` bypassing AppDesignTokens |
| DEFECT-00821 | Line 347 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33B57BFF)` bypassing AppDesignTokens |
| DEFECT-00822 | Line 348 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x66B57BFF)` bypassing AppDesignTokens |
| DEFECT-00823 | Line 357 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB57BFF)` bypassing AppDesignTokens |
| DEFECT-00824 | Line 369 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |
| DEFECT-00825 | Line 371 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |
| DEFECT-00826 | Line 387 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB57BFF)` bypassing AppDesignTokens |
| DEFECT-00827 | Line 411 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1025)` bypassing AppDesignTokens |

### `screens/creative/collaborative_storytelling_page.dart` (12 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00828 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-00829 | Line 119 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4527A0)` bypassing AppDesignTokens |
| DEFECT-00830 | Line 129 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4527A0)` bypassing AppDesignTokens |
| DEFECT-00831 | Line 172 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4527A0)` bypassing AppDesignTokens |
| DEFECT-00832 | Line 230 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4527A0)` bypassing AppDesignTokens |
| DEFECT-00833 | Line 233 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4527A0)` bypassing AppDesignTokens |
| DEFECT-00834 | Line 334 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4527A0)` bypassing AppDesignTokens |
| DEFECT-00835 | Line 345 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4527A0)` bypassing AppDesignTokens |
| DEFECT-00836 | Line 355 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4527A0)` bypassing AppDesignTokens |
| DEFECT-00837 | Line 363 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4527A0)` bypassing AppDesignTokens |
| DEFECT-00838 | Line 429 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fmt` |
| DEFECT-00839 | Line 528 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4527A0)` bypassing AppDesignTokens |

### `screens/creative/game_master_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00840 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-00841 | Line 122 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E342E)` bypassing AppDesignTokens |
| DEFECT-00842 | Line 132 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E342E)` bypassing AppDesignTokens |
| DEFECT-00843 | Line 180 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E342E)` bypassing AppDesignTokens |
| DEFECT-00844 | Line 297 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E342E)` bypassing AppDesignTokens |
| DEFECT-00845 | Line 300 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E342E)` bypassing AppDesignTokens |
| DEFECT-00846 | Line 525 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E342E)` bypassing AppDesignTokens |
| DEFECT-00847 | Line 536 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E342E)` bypassing AppDesignTokens |
| DEFECT-00848 | Line 546 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E342E)` bypassing AppDesignTokens |
| DEFECT-00849 | Line 554 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E342E)` bypassing AppDesignTokens |
| DEFECT-00850 | Line 667 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_genre` |
| DEFECT-00851 | Line 668 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_diff` |
| DEFECT-00852 | Line 793 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E342E)` bypassing AppDesignTokens |

### `screens/creative/meme_generator_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00853 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shareAnimCtrl` |
| DEFECT-00854 | Line 340 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00855 | Line 363 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |

### `screens/creative/story_brancher_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00856 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_typewriterCtrl` |
| DEFECT-00857 | Line 113 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00858 | Line 198 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/creative/voice_acting_script_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00859 | Line 83 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-00860 | Line 274 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/dev_config_sheet.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00861 | Line 39 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_keyController` |
| DEFECT-00862 | Line 40 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_modelController` |
| DEFECT-00863 | Line 41 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_urlController` |
| DEFECT-00864 | Line 42 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_queryController` |
| DEFECT-00865 | Line 43 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_wakeKeyController` |
| DEFECT-00866 | Line 44 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ttsApiController` |
| DEFECT-00867 | Line 45 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ttsModelController` |
| DEFECT-00868 | Line 46 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ttsVoiceController` |
| DEFECT-00869 | Line 47 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_brevoApiController` |

### `screens/diagnostics/why_engine_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00870 | Line 299 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_explanation` risked NullCheckError |
| DEFECT-00871 | Line 300 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_explanation` risked NullCheckError |
| DEFECT-00872 | Line 380 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_explanation` risked NullCheckError |

### `screens/educational/debate_critical_thinking_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00873 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-00874 | Line 142 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00875 | Line 669 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `topic` risked NullCheckError |

### `screens/educational/language_learning_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00876 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-00877 | Line 506 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `active` risked NullCheckError |

### `screens/educational/personalized_learning_page.dart` (19 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00878 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-00879 | Line 214 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Personalized Learning',` |
| DEFECT-00880 | Line 225 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3949AB)` bypassing AppDesignTokens |
| DEFECT-00881 | Line 297 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: Text(/* TODO(i18n) */ 'New Path', style: GoogleFonts.outfi` |
| DEFECT-00882 | Line 298 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3949AB)` bypassing AppDesignTokens |
| DEFECT-00883 | Line 330 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Generate Recommendation',` |
| DEFECT-00884 | Line 431 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${path.category.label} • ${path.difficulty.labe` |
| DEFECT-00885 | Line 491 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${path.progress}% complete',` |
| DEFECT-00886 | Line 509 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${path.modules.length} modules',` |
| DEFECT-00887 | Line 678 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${rec.estimatedTime} min',` |
| DEFECT-00888 | Line 688 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${rec.relevanceScore.toStringAsFixed(1)}/10',` |
| DEFECT-00889 | Line 710 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Learning Outcomes',` |
| DEFECT-00890 | Line 806 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Session ${i + 1}',` |
| DEFECT-00891 | Line 810 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${s.progress}% • ${s.completed ? "Completed" : ` |
| DEFECT-00892 | Line 860 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_cat` |
| DEFECT-00893 | Line 861 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_diff` |
| DEFECT-00894 | Line 904 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'New Learning Path',` |
| DEFECT-00895 | Line 1005 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentState` risked NullCheckError |
| DEFECT-00896 | Line 1011 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Create Path',` |

### `screens/educational/skill_gap_analyzer_page.dart` (21 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00897 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-00898 | Line 108 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Skill Gap Analyzer',` |
| DEFECT-00899 | Line 205 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'New Assessment',` |
| DEFECT-00900 | Line 239 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Create Assessment',` |
| DEFECT-00901 | Line 260 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Rate a Skill',` |
| DEFECT-00902 | Line 288 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Score: ',` |
| DEFECT-00903 | Line 300 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '/10',` |
| DEFECT-00904 | Line 325 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Submit Score',` |
| DEFECT-00905 | Line 355 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Analysis',` |
| DEFECT-00906 | Line 365 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `active` risked NullCheckError |
| DEFECT-00907 | Line 421 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No gaps identified yet',` |
| DEFECT-00908 | Line 425 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Complete an assessment to find areas to improve` |
| DEFECT-00909 | Line 435 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Identified Gaps (${gaps.length})',` |
| DEFECT-00910 | Line 498 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ ' / 10  →  target: ',` |
| DEFECT-00911 | Line 511 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '  (+${gapSize.toStringAsFixed(1)})',` |
| DEFECT-00912 | Line 575 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No goals yet',` |
| DEFECT-00913 | Line 579 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Goals are created automatically from skill gaps` |
| DEFECT-00914 | Line 589 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Learning Goals',` |
| DEFECT-00915 | Line 642 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Score progress',` |
| DEFECT-00916 | Line 659 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Steps',` |
| DEFECT-00917 | Line 675 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${goal.completedSteps}/${goal.steps.length} ste` |

### `screens/financial/budget_coach_page.dart` (26 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00918 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-00919 | Line 46 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF07080F)` bypassing AppDesignTokens |
| DEFECT-00920 | Line 47 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF9D)` bypassing AppDesignTokens |
| DEFECT-00921 | Line 48 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4B4B)` bypassing AppDesignTokens |
| DEFECT-00922 | Line 49 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-00923 | Line 270 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Budget Coach',` |
| DEFECT-00924 | Line 384 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'TOTAL SAVINGS',` |
| DEFECT-00925 | Line 422 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'HEALTHY',` |
| DEFECT-00926 | Line 508 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Spending Breakdown',` |
| DEFECT-00927 | Line 585 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$pct%',` |
| DEFECT-00928 | Line 611 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Quick Tools',` |
| DEFECT-00929 | Line 774 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$dateStr • ${tx.category}',` |
| DEFECT-00930 | Line 786 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${isInc ? "+" : "-"}${_money(tx.amount)}',` |
| DEFECT-00931 | Line 818 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Savings Goals',` |
| DEFECT-00932 | Line 906 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${_money(g.currentAmount)} of ${_money(g.target` |
| DEFECT-00933 | Line 916 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${(pct * 100).toInt()}%',` |
| DEFECT-00934 | Line 953 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'New Mission',` |
| DEFECT-00935 | Line 988 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Initialize Goal',` |
| DEFECT-00936 | Line 1104 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'AI SMART INSIGHT',` |
| DEFECT-00937 | Line 1114 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'You are saving more than 60% of users this week` |
| DEFECT-00938 | Line 1192 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Manual Add',` |
| DEFECT-00939 | Line 1415 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'We found ${transactions.length} entries for you` |
| DEFECT-00940 | Line 1468 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${DateFormat('MMM dd').format(tx.date)} • ${tx.` |
| DEFECT-00941 | Line 1475 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${tx.type == TransactionType.income ? '+' : '-'` |
| DEFECT-00942 | Line 1507 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Import All',` |
| DEFECT-00943 | Line 1532 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/financial/expense_split_page.dart` (14 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00944 | Line 149 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Expense Split',` |
| DEFECT-00945 | Line 164 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${_expenses.length} items',` |
| DEFECT-00946 | Line 185 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '\$${_total.toStringAsFixed(2)}',` |
| DEFECT-00947 | Line 193 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Total',` |
| DEFECT-00948 | Line 208 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$_maxPeople',` |
| DEFECT-00949 | Line 210 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00950 | Line 216 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'People',` |
| DEFECT-00951 | Line 233 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-00952 | Line 239 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Last Split',` |
| DEFECT-00953 | Line 334 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No expenses yet',` |
| DEFECT-00954 | Line 392 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${e['people']} people',` |
| DEFECT-00955 | Line 405 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '\$${(e['amount'] as double).toStringAsFixed(2)}` |
| DEFECT-00956 | Line 413 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '\$${e['perPerson']}/ea',` |
| DEFECT-00957 | Line 415 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/financial/goal_progress_board_page.dart` (11 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00958 | Line 147 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Goal Board',` |
| DEFECT-00959 | Line 160 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00960 | Line 163 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$completed/${_goals.length} done',` |
| DEFECT-00961 | Line 165 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00962 | Line 304 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No goals yet',` |
| DEFECT-00963 | Line 308 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Set your first goal above!',` |
| DEFECT-00964 | Line 339 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00965 | Line 374 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${goal['current']}/${goal['target']}',` |
| DEFECT-00966 | Line 407 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00967 | Line 425 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-00968 | Line 433 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${(progress * 100).toInt()}%',` |

### `screens/financial/investment_companion_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00969 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-00970 | Line 29 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-00971 | Line 109 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '📈 Investment Companion',` |
| DEFECT-00972 | Line 162 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '💼',` |
| DEFECT-00973 | Line 167 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Portfolio Summary',` |
| DEFECT-00974 | Line 287 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '📊',` |
| DEFECT-00975 | Line 296 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${isPos ? '+' : ''}${gainPct.toStringAsFixed(1)` |
| DEFECT-00976 | Line 644 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `const Text(/* TODO(i18n) */ '📊', style: TextStyle(fontSize: 36)),` |

### `screens/financial/quick_pay_page.dart` (48 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-00977 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-00978 | Line 53 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF07080F)` bypassing AppDesignTokens |
| DEFECT-00979 | Line 54 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF9D)` bypassing AppDesignTokens |
| DEFECT-00980 | Line 55 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4B4B)` bypassing AppDesignTokens |
| DEFECT-00981 | Line 56 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-00982 | Line 203 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Delete Payee',` |
| DEFECT-00983 | Line 210 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Remove ${payee.name} from your payees?',` |
| DEFECT-00984 | Line 217 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Cancel',` |
| DEFECT-00985 | Line 226 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Delete',` |
| DEFECT-00986 | Line 291 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-00987 | Line 380 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Payment Sent?',` |
| DEFECT-00988 | Line 388 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Did you complete ₹${amount.toStringAsFixed(2)} ` |
| DEFECT-00989 | Line 401 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Failed',` |
| DEFECT-00990 | Line 414 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Cancelled',` |
| DEFECT-00991 | Line 434 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Yes, Paid!',` |
| DEFECT-00992 | Line 601 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Quick Pay',` |
| DEFECT-00993 | Line 658 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Add Payee',` |
| DEFECT-00994 | Line 672 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Log Received',` |
| DEFECT-00995 | Line 697 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Scan UPI QR Code',` |
| DEFECT-00996 | Line 706 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Point camera at any UPI QR code',` |
| DEFECT-00997 | Line 739 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Cancel',` |
| DEFECT-00998 | Line 767 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Saved Payees',` |
| DEFECT-00999 | Line 776 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${_payees.length}',` |
| DEFECT-01000 | Line 837 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Scan & Pay',` |
| DEFECT-01001 | Line 846 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Scan any UPI QR code to pay instantly',` |
| DEFECT-01002 | Line 875 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No Payees Yet',` |
| DEFECT-01003 | Line 884 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Add people you pay frequently for one-tap payme` |
| DEFECT-01004 | Line 967 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Pay',` |
| DEFECT-01005 | Line 1017 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Money Received',` |
| DEFECT-01006 | Line 1026 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${_receivedPayments.length}',` |
| DEFECT-01007 | Line 1085 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Set Up Your UPI ID',` |
| DEFECT-01008 | Line 1094 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Add your UPI ID to generate a QR code',` |
| DEFECT-01009 | Line 1162 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Edit',` |
| DEFECT-01010 | Line 1217 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'TOTAL RECEIVED',` |
| DEFECT-01011 | Line 1237 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${_receivedPayments.length} payments',` |
| DEFECT-01012 | Line 1262 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No Payments Received Yet',` |
| DEFECT-01013 | Line 1271 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Share your QR code or log money you receive.',` |
| DEFECT-01014 | Line 1332 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '+${_money(payment.amount)}',` |
| DEFECT-01015 | Line 1440 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${isInc ? '+' : ''}${_money(item.amount)}',` |
| DEFECT-01016 | Line 1537 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Add Payee',` |
| DEFECT-01017 | Line 1584 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Save Payee',` |
| DEFECT-01018 | Line 1643 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'My UPI ID',` |
| DEFECT-01019 | Line 1662 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Others can scan your QR to pay you.',` |
| DEFECT-01020 | Line 1706 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Save & Generate QR',` |
| DEFECT-01021 | Line 1772 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Log Received',` |
| DEFECT-01022 | Line 1791 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Record money someone sent you.',` |
| DEFECT-01023 | Line 1827 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Save Received Payment',` |
| DEFECT-01024 | Line 1960 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Pay ₹${_payAmountCtrl.text.isEmpty ? '0' : _pay` |

### `screens/financial/smart_invoice_page.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01025 | Line 83 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Invoice copied!',` |
| DEFECT-01026 | Line 86 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01027 | Line 173 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Smart Invoice',` |
| DEFECT-01028 | Line 294 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$_currency${(item['amount'] as double).toString` |
| DEFECT-01029 | Line 321 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Tax Rate',` |
| DEFECT-01030 | Line 336 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$_taxPercent%',` |
| DEFECT-01031 | Line 409 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |

### `screens/financial/subscription_tracker_page.dart` (11 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01032 | Line 157 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Subscriptions',` |
| DEFECT-01033 | Line 184 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '\$$v',` |
| DEFECT-01034 | Line 193 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Monthly',` |
| DEFECT-01035 | Line 211 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '\$$v',` |
| DEFECT-01036 | Line 220 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Yearly',` |
| DEFECT-01037 | Line 233 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${_subscriptions.where((s) => s['active'] == tr` |
| DEFECT-01038 | Line 235 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01039 | Line 241 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Active',` |
| DEFECT-01040 | Line 394 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No subscriptions tracked',` |
| DEFECT-01041 | Line 444 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '\$${sub['price']}/mo',` |
| DEFECT-01042 | Line 454 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/games/ai_story_game_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01043 | Line 193 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'AI STORY GAME',` |
| DEFECT-01044 | Line 201 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Pick a scenario to begin',` |
| DEFECT-01045 | Line 225 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Choose your adventure',` |
| DEFECT-01046 | Line 234 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Start a new story run',` |
| DEFECT-01047 | Line 243 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Each choice changes the story. Pick a setting a` |
| DEFECT-01048 | Line 353 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Story run in progress',` |
| DEFECT-01049 | Line 439 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Writing story...',` |
| DEFECT-01050 | Line 490 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Turn $_turnCount',` |

### `screens/games/anime_quiz_page.dart` (10 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01051 | Line 43 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shakeCtrl` |
| DEFECT-01052 | Line 313 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Anime Quiz Challenge',` |
| DEFECT-01053 | Line 321 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Guess the anime from its cover',` |
| DEFECT-01054 | Line 354 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$_score/$_totalQuestions',` |
| DEFECT-01055 | Line 399 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Loading anime quiz...',` |
| DEFECT-01056 | Line 431 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Quiz data unavailable',` |
| DEFECT-01057 | Line 440 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'The anime feed did not return enough options. T` |
| DEFECT-01058 | Line 455 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Retry',` |
| DEFECT-01059 | Line 509 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'STREAK: $_streak',` |
| DEFECT-01060 | Line 600 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Which anime is this?',` |

### `screens/games/anime_wordle_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01061 | Line 39 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-01062 | Line 311 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_target` risked NullCheckError |
| DEFECT-01063 | Line 374 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Anime Wordle',` |
| DEFECT-01064 | Line 382 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Guess the mysterious anime using clues',` |
| DEFECT-01065 | Line 439 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Guess the anime! ${_maxGuesses - _guesses.lengt` |
| DEFECT-01066 | Line 451 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_target` risked NullCheckError |
| DEFECT-01067 | Line 456 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_target` risked NullCheckError |
| DEFECT-01068 | Line 530 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${_suggestions[i].year} • ${_suggestions[i].typ` |
| DEFECT-01069 | Line 722 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$icon $value',` |

### `screens/games/battle_cry_page.dart` (29 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01070 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_auraCtrl` |
| DEFECT-01071 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_auraAnim` |
| DEFECT-01072 | Line 123 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '📯 Battle Cry',` |
| DEFECT-01073 | Line 125 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01074 | Line 129 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01075 | Line 165 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1A0A)` bypassing AppDesignTokens |
| DEFECT-01076 | Line 167 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111A11)` bypassing AppDesignTokens |
| DEFECT-01077 | Line 171 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01078 | Line 185 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01079 | Line 193 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01080 | Line 201 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$_buffSec s remaining',` |
| DEFECT-01081 | Line 229 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01082 | Line 230 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111A11)` bypassing AppDesignTokens |
| DEFECT-01083 | Line 233 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01084 | Line 241 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01085 | Line 265 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01086 | Line 284 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111A11)` bypassing AppDesignTokens |
| DEFECT-01087 | Line 304 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Cooldown: $_cooldownSec s',` |
| DEFECT-01088 | Line 330 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01089 | Line 335 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01090 | Line 343 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01091 | Line 371 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01092 | Line 372 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A2A1A)` bypassing AppDesignTokens |
| DEFECT-01093 | Line 389 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111A11)` bypassing AppDesignTokens |
| DEFECT-01094 | Line 409 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01095 | Line 428 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1A0D)` bypassing AppDesignTokens |
| DEFECT-01096 | Line 436 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'ABILITY INFO',` |
| DEFECT-01097 | Line 438 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-01098 | Line 444 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '• Rallies all nearby allies with a powerful war` |

### `screens/games/berserker_fury_page.dart` (26 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01099 | Line 14 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_rageCtrl` |
| DEFECT-01100 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_rageAnim` |
| DEFECT-01101 | Line 142 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2200)` bypassing AppDesignTokens |
| DEFECT-01102 | Line 148 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6600)` bypassing AppDesignTokens |
| DEFECT-01103 | Line 156 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0000)` bypassing AppDesignTokens |
| DEFECT-01104 | Line 157 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A0A)` bypassing AppDesignTokens |
| DEFECT-01105 | Line 160 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0000)` bypassing AppDesignTokens |
| DEFECT-01106 | Line 161 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A0A)` bypassing AppDesignTokens |
| DEFECT-01107 | Line 163 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '🔥 Berserker Fury',` |
| DEFECT-01108 | Line 165 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4400)` bypassing AppDesignTokens |
| DEFECT-01109 | Line 169 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4400)` bypassing AppDesignTokens |
| DEFECT-01110 | Line 205 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0000)` bypassing AppDesignTokens |
| DEFECT-01111 | Line 207 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A1A)` bypassing AppDesignTokens |
| DEFECT-01112 | Line 233 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$_berserkSec s remaining',` |
| DEFECT-01113 | Line 241 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Exhausted: $_exhaustSec s',` |
| DEFECT-01114 | Line 255 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111111)` bypassing AppDesignTokens |
| DEFECT-01115 | Line 286 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${value.toInt()}',` |
| DEFECT-01116 | Line 313 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111111)` bypassing AppDesignTokens |
| DEFECT-01117 | Line 350 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4400)` bypassing AppDesignTokens |
| DEFECT-01118 | Line 351 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A1A)` bypassing AppDesignTokens |
| DEFECT-01119 | Line 368 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111111)` bypassing AppDesignTokens |
| DEFECT-01120 | Line 388 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4400)` bypassing AppDesignTokens |
| DEFECT-01121 | Line 407 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F0F0F)` bypassing AppDesignTokens |
| DEFECT-01122 | Line 415 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'ABILITY INFO',` |
| DEFECT-01123 | Line 417 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4400)` bypassing AppDesignTokens |
| DEFECT-01124 | Line 423 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '• Transforms into a raging berserker for 8 seco` |

### `screens/games/block_blast_page.dart` (20 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01125 | Line 73 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6F00)` bypassing AppDesignTokens |
| DEFECT-01126 | Line 74 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00B0FF)` bypassing AppDesignTokens |
| DEFECT-01127 | Line 75 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFAB47BC)` bypassing AppDesignTokens |
| DEFECT-01128 | Line 76 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF26C6DA)` bypassing AppDesignTokens |
| DEFECT-01129 | Line 77 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC407A)` bypassing AppDesignTokens |
| DEFECT-01130 | Line 78 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF66BB6A)` bypassing AppDesignTokens |
| DEFECT-01131 | Line 79 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFCA28)` bypassing AppDesignTokens |
| DEFECT-01132 | Line 80 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEF5350)` bypassing AppDesignTokens |
| DEFECT-01133 | Line 85 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgAsset` |
| DEFECT-01134 | Line 86 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_grid` |
| DEFECT-01135 | Line 87 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pieces` |
| DEFECT-01136 | Line 88 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pieceColorList` |
| DEFECT-01137 | Line 318 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Block Blast — $_score pts',` |
| DEFECT-01138 | Line 330 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF120800)` bypassing AppDesignTokens |
| DEFECT-01139 | Line 338 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Game Over!',` |
| DEFECT-01140 | Line 347 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Score: $_score',` |
| DEFECT-01141 | Line 374 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Play Again',` |
| DEFECT-01142 | Line 407 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'LVL $_level',` |
| DEFECT-01143 | Line 417 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '🏆 $_bestScore',` |
| DEFECT-01144 | Line 542 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Drag pieces onto the board',` |

### `screens/games/block_breaker_page.dart` (11 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01145 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgAsset` |
| DEFECT-01146 | Line 33 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bricks` |
| DEFECT-01147 | Line 34 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_brickColors` |
| DEFECT-01148 | Line 37 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ac` |
| DEFECT-01149 | Line 40 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEF5350)` bypassing AppDesignTokens |
| DEFECT-01150 | Line 41 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-01151 | Line 42 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-01152 | Line 43 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF66BB6A)` bypassing AppDesignTokens |
| DEFECT-01153 | Line 44 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF42A5F5)` bypassing AppDesignTokens |
| DEFECT-01154 | Line 45 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFAB47BC)` bypassing AppDesignTokens |
| DEFECT-01155 | Line 227 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF001420)` bypassing AppDesignTokens |

### `screens/games/boss_battle_page.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01156 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shakeCtrl` |
| DEFECT-01157 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shakeAnim` |
| DEFECT-01158 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01159 | Line 36 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFC107)` bypassing AppDesignTokens |
| DEFECT-01160 | Line 37 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF44336)` bypassing AppDesignTokens |
| DEFECT-01161 | Line 38 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |
| DEFECT-01162 | Line 39 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |

### `screens/games/card_battle_page.dart` (20 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01163 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-01164 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowAnim` |
| DEFECT-01165 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_orbCtrl` |
| DEFECT-01166 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_orbScale` |
| DEFECT-01167 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_orbOpacity` |
| DEFECT-01168 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_energyPulseCtrl` |
| DEFECT-01169 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_energyPulse` |
| DEFECT-01170 | Line 40 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE53935)` bypassing AppDesignTokens |
| DEFECT-01171 | Line 47 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6D00)` bypassing AppDesignTokens |
| DEFECT-01172 | Line 50 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-01173 | Line 51 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-01174 | Line 52 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01175 | Line 57 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |
| DEFECT-01176 | Line 60 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01177 | Line 65 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF311B92)` bypassing AppDesignTokens |
| DEFECT-01178 | Line 259 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01179 | Line 261 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-01180 | Line 262 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE53935)` bypassing AppDesignTokens |
| DEFECT-01181 | Line 356 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01182 | Line 399 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |

### `screens/games/daily_couple_challenge_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01183 | Line 47 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_todayChallenge` |
| DEFECT-01184 | Line 50 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bounceCtrl` |
| DEFECT-01185 | Line 79 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-01186 | Line 184 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF120C1D)` bypassing AppDesignTokens |
| DEFECT-01187 | Line 186 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1B1430)` bypassing AppDesignTokens |
| DEFECT-01188 | Line 390 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFDB2777)` bypassing AppDesignTokens |

### `screens/games/draw_lots_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01189 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shakeCtrl` |
| DEFECT-01190 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shakeAnim` |

### `screens/games/drawing_duel_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01191 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_timerPulseCtrl` |
| DEFECT-01192 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_timerPulse` |
| DEFECT-01193 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_canvasGlowCtrl` |
| DEFECT-01194 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_canvasGlow` |

### `screens/games/escape_room_page.dart` (16 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01195 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-01196 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shakeCtrl` |
| DEFECT-01197 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_riddlePulseCtrl` |
| DEFECT-01198 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_riddlePulse` |
| DEFECT-01199 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_timerBadgeCtrl` |
| DEFECT-01200 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_timerBadgeScale` |
| DEFECT-01201 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particleCtrl` |
| DEFECT-01202 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particleAnim` |
| DEFECT-01203 | Line 168 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-01204 | Line 187 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01205 | Line 220 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01206 | Line 342 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-01207 | Line 344 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01208 | Line 358 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01209 | Line 408 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01210 | Line 520 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |

### `screens/games/final_judgment_page.dart` (26 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01211 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_swordCtrl` |
| DEFECT-01212 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_executeCtrl` |
| DEFECT-01213 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_swordAnim` |
| DEFECT-01214 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_executeAnim` |
| DEFECT-01215 | Line 164 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01216 | Line 168 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01217 | Line 199 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01218 | Line 200 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A0A)` bypassing AppDesignTokens |
| DEFECT-01219 | Line 202 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1111)` bypassing AppDesignTokens |
| DEFECT-01220 | Line 206 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01221 | Line 224 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01222 | Line 227 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01223 | Line 240 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01224 | Line 256 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111111)` bypassing AppDesignTokens |
| DEFECT-01225 | Line 266 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01226 | Line 288 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01227 | Line 306 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01228 | Line 321 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01229 | Line 339 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01230 | Line 384 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01231 | Line 423 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111111)` bypassing AppDesignTokens |
| DEFECT-01232 | Line 437 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01233 | Line 450 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111111)` bypassing AppDesignTokens |
| DEFECT-01234 | Line 470 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |
| DEFECT-01235 | Line 489 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F0F0F)` bypassing AppDesignTokens |
| DEFECT-01236 | Line 499 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2244)` bypassing AppDesignTokens |

### `screens/games/gacha_collector_page.dart` (23 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01237 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_spinCtrl` |
| DEFECT-01238 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-01239 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_spinAnim` |
| DEFECT-01240 | Line 33 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01241 | Line 41 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-01242 | Line 50 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD32F2F)` bypassing AppDesignTokens |
| DEFECT-01243 | Line 58 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF424242)` bypassing AppDesignTokens |
| DEFECT-01244 | Line 66 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-01245 | Line 74 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |
| DEFECT-01246 | Line 82 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5722)` bypassing AppDesignTokens |
| DEFECT-01247 | Line 91 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7986CB)` bypassing AppDesignTokens |
| DEFECT-01248 | Line 99 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF455A64)` bypassing AppDesignTokens |
| DEFECT-01249 | Line 102 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF7043)` bypassing AppDesignTokens |
| DEFECT-01250 | Line 108 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFA726)` bypassing AppDesignTokens |
| DEFECT-01251 | Line 116 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFC62828)` bypassing AppDesignTokens |
| DEFECT-01252 | Line 125 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF48FB1)` bypassing AppDesignTokens |
| DEFECT-01253 | Line 128 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8D6E63)` bypassing AppDesignTokens |
| DEFECT-01254 | Line 134 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFDD835)` bypassing AppDesignTokens |
| DEFECT-01255 | Line 142 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE0E0E0)` bypassing AppDesignTokens |
| DEFECT-01256 | Line 507 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01257 | Line 508 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE040FB)` bypassing AppDesignTokens |
| DEFECT-01258 | Line 509 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF42A5F5)` bypassing AppDesignTokens |
| DEFECT-01259 | Line 510 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF78909C)` bypassing AppDesignTokens |

### `screens/games/games_hub_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01260 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bannerAsset` |
| DEFECT-01261 | Line 533 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00897B)` bypassing AppDesignTokens |
| DEFECT-01262 | Line 550 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFAB47BC)` bypassing AppDesignTokens |
| DEFECT-01263 | Line 551 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7B1FA2)` bypassing AppDesignTokens |
| DEFECT-01264 | Line 569 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF26C6DA)` bypassing AppDesignTokens |
| DEFECT-01265 | Line 570 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00838F)` bypassing AppDesignTokens |
| DEFECT-01266 | Line 587 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC407A)` bypassing AppDesignTokens |
| DEFECT-01267 | Line 588 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF880E4F)` bypassing AppDesignTokens |
| DEFECT-01268 | Line 605 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6F00)` bypassing AppDesignTokens |
| DEFECT-01269 | Line 606 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE65100)` bypassing AppDesignTokens |
| DEFECT-01270 | Line 623 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00B0FF)` bypassing AppDesignTokens |
| DEFECT-01271 | Line 624 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D47A1)` bypassing AppDesignTokens |
| DEFECT-01272 | Line 671 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ac` |

### `screens/games/global_quest_board_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01273 | Line 38 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/games/guardian_summon_page.dart` (17 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01274 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-01275 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowAnim` |
| DEFECT-01276 | Line 192 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8844FF)` bypassing AppDesignTokens |
| DEFECT-01277 | Line 196 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8844FF)` bypassing AppDesignTokens |
| DEFECT-01278 | Line 230 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A1A)` bypassing AppDesignTokens |
| DEFECT-01279 | Line 232 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01280 | Line 288 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01281 | Line 298 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8844FF)` bypassing AppDesignTokens |
| DEFECT-01282 | Line 322 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A2A)` bypassing AppDesignTokens |
| DEFECT-01283 | Line 361 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01284 | Line 374 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8844FF)` bypassing AppDesignTokens |
| DEFECT-01285 | Line 395 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8844FF)` bypassing AppDesignTokens |
| DEFECT-01286 | Line 436 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8844FF)` bypassing AppDesignTokens |
| DEFECT-01287 | Line 450 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01288 | Line 470 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8844FF)` bypassing AppDesignTokens |
| DEFECT-01289 | Line 489 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D1F)` bypassing AppDesignTokens |
| DEFECT-01290 | Line 499 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8844FF)` bypassing AppDesignTokens |

### `screens/games/love_quiz_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01291 | Line 115 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |

### `screens/games/mass_resurgence_page.dart` (20 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01292 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_lightCtrl` |
| DEFECT-01293 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_lightAnim` |
| DEFECT-01294 | Line 145 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01295 | Line 149 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01296 | Line 185 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A1A)` bypassing AppDesignTokens |
| DEFECT-01297 | Line 187 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01298 | Line 191 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01299 | Line 205 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01300 | Line 213 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01301 | Line 230 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01302 | Line 240 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01303 | Line 256 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01304 | Line 294 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01305 | Line 332 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01306 | Line 370 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01307 | Line 371 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01308 | Line 388 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01309 | Line 408 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01310 | Line 427 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D1F)` bypassing AppDesignTokens |
| DEFECT-01311 | Line 437 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |

### `screens/games/memory_match_page.dart` (20 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01312 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_confettiCtrl` |
| DEFECT-01313 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_levelGlowCtrl` |
| DEFECT-01314 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_levelGlow` |
| DEFECT-01315 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_matchBounceCtrl` |
| DEFECT-01316 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_matchBounce` |
| DEFECT-01317 | Line 149 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01318 | Line 149 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: const Color(0xFFFFD700) /* TODO(i18n) */,` |
| DEFECT-01319 | Line 156 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-01320 | Line 157 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01321 | Line 161 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-01322 | Line 174 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01323 | Line 174 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `style: const TextStyle(color: Color(0xFFFFD700) /* TODO(i18n) */)` |
| DEFECT-01324 | Line 255 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01325 | Line 291 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01326 | Line 301 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01327 | Line 341 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01328 | Line 370 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01329 | Line 371 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01330 | Line 386 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01331 | Line 396 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/games/never_have_i_ever_page.dart` (11 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01332 | Line 53 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideCtrl` |
| DEFECT-01333 | Line 54 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideAnim` |
| DEFECT-01334 | Line 142 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A14)` bypassing AppDesignTokens |
| DEFECT-01335 | Line 173 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01336 | Line 206 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01337 | Line 228 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01338 | Line 256 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01339 | Line 263 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01340 | Line 341 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01341 | Line 381 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01342 | Line 399 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `child: const Text('Next Card') /* TODO(i18n) */,` |

### `screens/games/null_zone_page.dart` (24 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01343 | Line 14 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_zoneCtrl` |
| DEFECT-01344 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_zoneAnim` |
| DEFECT-01345 | Line 115 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD00)` bypassing AppDesignTokens |
| DEFECT-01346 | Line 117 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44AAFF)` bypassing AppDesignTokens |
| DEFECT-01347 | Line 119 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFAA44FF)` bypassing AppDesignTokens |
| DEFECT-01348 | Line 121 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44FF88)` bypassing AppDesignTokens |
| DEFECT-01349 | Line 123 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD00)` bypassing AppDesignTokens |
| DEFECT-01350 | Line 138 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01351 | Line 174 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A1A)` bypassing AppDesignTokens |
| DEFECT-01352 | Line 176 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01353 | Line 253 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01354 | Line 265 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01355 | Line 274 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD00)` bypassing AppDesignTokens |
| DEFECT-01356 | Line 277 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44AAFF)` bypassing AppDesignTokens |
| DEFECT-01357 | Line 280 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFAA44FF)` bypassing AppDesignTokens |
| DEFECT-01358 | Line 283 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44FF88)` bypassing AppDesignTokens |
| DEFECT-01359 | Line 295 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A2A)` bypassing AppDesignTokens |
| DEFECT-01360 | Line 324 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01361 | Line 336 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01362 | Line 412 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01363 | Line 429 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01364 | Line 468 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D1F)` bypassing AppDesignTokens |
| DEFECT-01365 | Line 480 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01366 | Line 490 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: Colors.white.withValues(alpha: 0.54) /* TODO(i18n) */,` |

### `screens/games/number_guesser_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01367 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_secret` |
| DEFECT-01368 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_maxNum` |
| DEFECT-01369 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgAsset` |
| DEFECT-01370 | Line 138 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01371 | Line 146 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0818)` bypassing AppDesignTokens |
| DEFECT-01372 | Line 176 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01373 | Line 186 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01374 | Line 209 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01375 | Line 279 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |

### `screens/games/orbital_strike_page.dart` (29 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01376 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-01377 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_strikeCtrl` |
| DEFECT-01378 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseAnim` |
| DEFECT-01379 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_strikeAnim` |
| DEFECT-01380 | Line 131 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01381 | Line 131 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: const Color(0xFFFF4500) /* TODO(i18n) */,` |
| DEFECT-01382 | Line 135 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01383 | Line 164 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A00)` bypassing AppDesignTokens |
| DEFECT-01384 | Line 166 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01385 | Line 182 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01386 | Line 207 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01387 | Line 216 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01388 | Line 230 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01389 | Line 232 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01390 | Line 243 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01391 | Line 243 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: const Color(0xFFFF4500) /* TODO(i18n) */,` |
| DEFECT-01392 | Line 252 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01393 | Line 264 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01394 | Line 279 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01395 | Line 294 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01396 | Line 316 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text('CHARGE') /* TODO(i18n) */,` |
| DEFECT-01397 | Line 331 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text('FIRE!') /* TODO(i18n) */,` |
| DEFECT-01398 | Line 333 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01399 | Line 347 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01400 | Line 367 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01401 | Line 386 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D1F)` bypassing AppDesignTokens |
| DEFECT-01402 | Line 396 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-01403 | Line 396 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: const Color(0xFFFF4500) /* TODO(i18n) */,` |
| DEFECT-01404 | Line 408 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: Colors.white.withValues(alpha: 0.54) /* TODO(i18n) */,` |

### `screens/games/phantom_echo_page.dart` (28 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01405 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shimmerCtrl` |
| DEFECT-01406 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shimmerAnim` |
| DEFECT-01407 | Line 158 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01408 | Line 158 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: const Color(0xFFCC44FF) /* TODO(i18n) */,` |
| DEFECT-01409 | Line 162 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01410 | Line 192 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01411 | Line 193 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01412 | Line 197 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01413 | Line 222 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01414 | Line 256 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: Colors.white.withValues(alpha: 0.38) /* TODO(i18n) */,` |
| DEFECT-01415 | Line 270 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01416 | Line 278 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: Colors.white.withValues(alpha: 0.38) /* TODO(i18n) */,` |
| DEFECT-01417 | Line 296 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01418 | Line 297 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01419 | Line 300 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01420 | Line 308 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01421 | Line 324 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01422 | Line 331 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01423 | Line 346 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01424 | Line 361 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01425 | Line 397 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01426 | Line 398 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01427 | Line 415 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01428 | Line 435 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01429 | Line 454 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D1F)` bypassing AppDesignTokens |
| DEFECT-01430 | Line 464 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCC44FF)` bypassing AppDesignTokens |
| DEFECT-01431 | Line 464 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: const Color(0xFFCC44FF) /* TODO(i18n) */,` |
| DEFECT-01432 | Line 476 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: Colors.white.withValues(alpha: 0.54) /* TODO(i18n) */,` |

### `screens/games/quantum_leap_page.dart` (30 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01433 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_portalCtrl` |
| DEFECT-01434 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_portalAnim` |
| DEFECT-01435 | Line 111 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01436 | Line 111 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: const Color(0xFF44DDFF) /* TODO(i18n) */,` |
| DEFECT-01437 | Line 115 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01438 | Line 143 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1020)` bypassing AppDesignTokens |
| DEFECT-01439 | Line 144 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01440 | Line 172 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01441 | Line 189 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01442 | Line 201 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: Colors.white.withValues(alpha: 0.24) /* TODO(i18n) */,` |
| DEFECT-01443 | Line 216 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01444 | Line 226 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01445 | Line 226 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: const Color(0xFF44DDFF) /* TODO(i18n) */,` |
| DEFECT-01446 | Line 243 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01447 | Line 244 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A2A)` bypassing AppDesignTokens |
| DEFECT-01448 | Line 248 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01449 | Line 290 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01450 | Line 291 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01451 | Line 309 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01452 | Line 319 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01453 | Line 319 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: const Color(0xFF44DDFF) /* TODO(i18n) */,` |
| DEFECT-01454 | Line 331 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01455 | Line 340 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01456 | Line 357 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01457 | Line 377 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01458 | Line 396 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D1F)` bypassing AppDesignTokens |
| DEFECT-01459 | Line 406 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |
| DEFECT-01460 | Line 406 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: const Color(0xFF44DDFF) /* TODO(i18n) */,` |
| DEFECT-01461 | Line 418 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: Colors.white.withValues(alpha: 0.54) /* TODO(i18n) */,` |
| DEFECT-01462 | Line 433 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF44DDFF)` bypassing AppDesignTokens |

### `screens/games/relationship_trivia_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01463 | Line 256 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01464 | Line 311 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01465 | Line 317 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: Colors.white.withValues(alpha: 0.38) /* TODO(i18n) */,` |
| DEFECT-01466 | Line 337 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01467 | Line 347 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01468 | Line 389 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-01469 | Line 402 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `style: TextStyle(fontSize: 24) /* TODO(i18n) */,` |
| DEFECT-01470 | Line 524 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `style: TextStyle(fontSize: 16) /* TODO(i18n) */,` |

### `screens/games/rhythm_game_page.dart` (14 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01471 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_noteCtrl` |
| DEFECT-01472 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_comboGlowCtrl` |
| DEFECT-01473 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_comboGlow` |
| DEFECT-01474 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_hitPulseCtrl` |
| DEFECT-01475 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_hitPulse` |
| DEFECT-01476 | Line 44 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-01477 | Line 45 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01478 | Line 46 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-01479 | Line 191 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-01480 | Line 195 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01481 | Line 282 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01482 | Line 290 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01483 | Line 412 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01484 | Line 420 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |

### `screens/games/rock_paper_scissors_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01485 | Line 53 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bounceCtrl` |
| DEFECT-01486 | Line 54 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bounceAnim` |
| DEFECT-01487 | Line 55 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-01488 | Line 218 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01489 | Line 244 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01490 | Line 410 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `color: Colors.white.withValues(alpha: 0.7) /* TODO(i18n) */,` |
| DEFECT-01491 | Line 430 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01492 | Line 460 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |

### `screens/games/roleplay_scenario_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01493 | Line 148 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-01494 | Line 216 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_active` risked NullCheckError |
| DEFECT-01495 | Line 283 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_active` risked NullCheckError |
| DEFECT-01496 | Line 300 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `style: GoogleFonts.outfit(color: primary) /* TODO(i18n) */,` |
| DEFECT-01497 | Line 330 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-01498 | Line 386 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `style: TextStyle(fontSize: 18) /* TODO(i18n) */,` |

### `screens/games/snake_game_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01499 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgAsset` |
| DEFECT-01500 | Line 174 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01501 | Line 184 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01502 | Line 204 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01503 | Line 235 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF060D12)` bypassing AppDesignTokens |
| DEFECT-01504 | Line 388 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1F1A)` bypassing AppDesignTokens |

### `screens/games/spinner_wheel_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01505 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_spinCtrl` |
| DEFECT-01506 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_spinAnim` |
| DEFECT-01507 | Line 109 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0714)` bypassing AppDesignTokens |
| DEFECT-01508 | Line 143 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |
| DEFECT-01509 | Line 251 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `style: TextStyle(fontSize: 22) /* TODO(i18n) */,` |

### `screens/games/story_adventure_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01510 | Line 87 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-01511 | Line 171 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-01512 | Line 193 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_selected` risked NullCheckError |
| DEFECT-01513 | Line 211 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-01514 | Line 250 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_selected` risked NullCheckError |
| DEFECT-01515 | Line 389 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `) /* TODO(i18n) */,` |

### `screens/games/story_mode_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01516 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shimmerCtrl` |
| DEFECT-01517 | Line 182 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeStarter` risked NullCheckError |
| DEFECT-01518 | Line 183 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeStarter` risked NullCheckError |
| DEFECT-01519 | Line 347 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeStarter` risked NullCheckError |
| DEFECT-01520 | Line 351 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeStarter` risked NullCheckError |
| DEFECT-01521 | Line 442 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C3AED)` bypassing AppDesignTokens |

### `screens/games/tap_reaction_game_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01522 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgAsset` |
| DEFECT-01523 | Line 190 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF120A00)` bypassing AppDesignTokens |

### `screens/games/tic_tac_toe_page.dart` (10 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01524 | Line 33 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_cellCtrl` |
| DEFECT-01525 | Line 34 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_statusCtrl` |
| DEFECT-01526 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-01527 | Line 267 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `_status = /* TODO(i18n): */ 'Your turn, Darling~';` |
| DEFECT-01528 | Line 295 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n): */ '❌⭕ Tic-Tac-Toe',` |
| DEFECT-01529 | Line 314 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n): */ 'You',` |
| DEFECT-01530 | Line 320 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n): */ 'Draw',` |
| DEFECT-01531 | Line 352 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `? /* TODO(i18n): */ 'Final'` |
| DEFECT-01532 | Line 353 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `: /* TODO(i18n): */ 'Live',` |
| DEFECT-01533 | Line 486 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n): */ 'Play Again 🔄',` |

### `screens/games/time_freeze_page.dart` (30 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01534 | Line 14 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_clockCtrl` |
| DEFECT-01535 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_frozenCtrl` |
| DEFECT-01536 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_clockAnim` |
| DEFECT-01537 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_frozenAnim` |
| DEFECT-01538 | Line 121 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF050A1A)` bypassing AppDesignTokens |
| DEFECT-01539 | Line 122 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A1A)` bypassing AppDesignTokens |
| DEFECT-01540 | Line 125 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF050A1A)` bypassing AppDesignTokens |
| DEFECT-01541 | Line 126 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A1A)` bypassing AppDesignTokens |
| DEFECT-01542 | Line 130 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01543 | Line 134 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01544 | Line 164 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01545 | Line 165 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01546 | Line 169 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01547 | Line 185 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01548 | Line 216 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01549 | Line 231 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01550 | Line 241 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01551 | Line 254 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01552 | Line 266 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01553 | Line 279 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01554 | Line 291 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01555 | Line 310 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01556 | Line 314 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01557 | Line 326 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01558 | Line 352 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01559 | Line 353 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01560 | Line 370 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01561 | Line 390 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |
| DEFECT-01562 | Line 409 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D1F)` bypassing AppDesignTokens |
| DEFECT-01563 | Line 419 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00CCFF)` bypassing AppDesignTokens |

### `screens/games/truth_or_dare_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01564 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_flipCtrl` |
| DEFECT-01565 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_flipAnim` |
| DEFECT-01566 | Line 135 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0B0A10)` bypassing AppDesignTokens |

### `screens/games/twenty_questions_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01567 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |

### `screens/games/ultimates_hub_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01568 | Line 140 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2A)` bypassing AppDesignTokens |
| DEFECT-01569 | Line 147 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDD44)` bypassing AppDesignTokens |
| DEFECT-01570 | Line 178 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |
| DEFECT-01571 | Line 182 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111122)` bypassing AppDesignTokens |

### `screens/games/virtual_date_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01572 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-01573 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fade` |
| DEFECT-01574 | Line 30 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A4A)` bypassing AppDesignTokens |
| DEFECT-01575 | Line 44 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A1A0A)` bypassing AppDesignTokens |
| DEFECT-01576 | Line 58 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A1000)` bypassing AppDesignTokens |
| DEFECT-01577 | Line 72 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A1A)` bypassing AppDesignTokens |
| DEFECT-01578 | Line 86 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1A0A)` bypassing AppDesignTokens |
| DEFECT-01579 | Line 100 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2A)` bypassing AppDesignTokens |
| DEFECT-01580 | Line 114 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1A0A)` bypassing AppDesignTokens |
| DEFECT-01581 | Line 128 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A0A1A)` bypassing AppDesignTokens |
| DEFECT-01582 | Line 142 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A2A)` bypassing AppDesignTokens |
| DEFECT-01583 | Line 156 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A1A0A)` bypassing AppDesignTokens |
| DEFECT-01584 | Line 170 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A1A)` bypassing AppDesignTokens |

### `screens/games/waifu_tier_list_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01585 | Line 22 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF7F7F)` bypassing AppDesignTokens |
| DEFECT-01586 | Line 23 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFBF7F)` bypassing AppDesignTokens |
| DEFECT-01587 | Line 24 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFDF7F)` bypassing AppDesignTokens |
| DEFECT-01588 | Line 25 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFFF7F)` bypassing AppDesignTokens |
| DEFECT-01589 | Line 26 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBFFF7F)` bypassing AppDesignTokens |
| DEFECT-01590 | Line 42 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |

### `screens/games/whack_a_mole_page.dart` (18 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01591 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_hitCtrl` |
| DEFECT-01592 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_moleSpringCtrl` |
| DEFECT-01593 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_moleSpring` |
| DEFECT-01594 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_comboFireCtrl` |
| DEFECT-01595 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_comboFire` |
| DEFECT-01596 | Line 157 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01597 | Line 158 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01598 | Line 159 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-01599 | Line 170 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01600 | Line 207 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1B0D0D)` bypassing AppDesignTokens |
| DEFECT-01601 | Line 209 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1B0D)` bypassing AppDesignTokens |
| DEFECT-01602 | Line 261 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01603 | Line 298 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6D00)` bypassing AppDesignTokens |
| DEFECT-01604 | Line 307 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6D00)` bypassing AppDesignTokens |
| DEFECT-01605 | Line 433 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01606 | Line 434 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01607 | Line 439 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-01608 | Line 445 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/games/word_association_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01609 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgCtrl` |
| DEFECT-01610 | Line 469 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0EA5E9)` bypassing AppDesignTokens |

### `screens/games/word_puzzle_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01611 | Line 43 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_current` |
| DEFECT-01612 | Line 58 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |

### `screens/games/would_you_rather_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01613 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideCtrl` |
| DEFECT-01614 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideAnim` |
| DEFECT-01615 | Line 124 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF08100F)` bypassing AppDesignTokens |

### `screens/god_mode/god_mode_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01616 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-01617 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_rotateCtrl` |
| DEFECT-01618 | Line 80 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-01619 | Line 343 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_report` risked NullCheckError |
| DEFECT-01620 | Line 383 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_report` risked NullCheckError |

### `screens/home/launcher_shell.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01621 | Line 390 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideController` |
| DEFECT-01622 | Line 391 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideAnimation` |

### `screens/launcher/o2_launcher_home.dart` (19 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01623 | Line 52 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(#298) God Object — this file was 2801 lines (#74). Increm` |
| DEFECT-01624 | Line 87 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(#102) Responsive padding duplicated — extracted to helper` |
| DEFECT-01625 | Line 102 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeController` |
| DEFECT-01626 | Line 103 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_staggerController` |
| DEFECT-01627 | Line 104 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_orbPulseController` |
| DEFECT-01628 | Line 105 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_orbMenuController` |
| DEFECT-01629 | Line 106 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_colonController` |
| DEFECT-01630 | Line 142 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_widgetOrder` |
| DEFECT-01631 | Line 177 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_clockTimer` risked NullCheckError |
| DEFECT-01632 | Line 800 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xEE170D23)` bypassing AppDesignTokens |
| DEFECT-01633 | Line 1408 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF140A22)` bypassing AppDesignTokens |
| DEFECT-01634 | Line 1597 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_c` |
| DEFECT-01635 | Line 1638 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFA855F7)` bypassing AppDesignTokens |
| DEFECT-01636 | Line 1779 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFC107)` bypassing AppDesignTokens |
| DEFECT-01637 | Line 1780 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-01638 | Line 1781 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF97316)` bypassing AppDesignTokens |
| DEFECT-01639 | Line 1909 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF241032)` bypassing AppDesignTokens |
| DEFECT-01640 | Line 1980 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FFFFFF)` bypassing AppDesignTokens |
| DEFECT-01641 | Line 2360 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1C0F2B)` bypassing AppDesignTokens |

### `screens/launcher/widgets/launcher_ai_orb.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01642 | Line 270 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9333EA)` bypassing AppDesignTokens |
| DEFECT-01643 | Line 271 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0030)` bypassing AppDesignTokens |

### `screens/launcher/widgets/launcher_widget_grid.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01644 | Line 424 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF140A22)` bypassing AppDesignTokens |
| DEFECT-01645 | Line 504 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFC107)` bypassing AppDesignTokens |
| DEFECT-01646 | Line 505 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-01647 | Line 506 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF97316)` bypassing AppDesignTokens |

### `screens/media/anime_calendar_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01648 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabCtrl` |
| DEFECT-01649 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entranceCtrl` |
| DEFECT-01650 | Line 164 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF060A14)` bypassing AppDesignTokens |
| DEFECT-01651 | Line 538 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fade` |
| DEFECT-01652 | Line 539 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slide` |

### `screens/media/anime_matchmaker_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01653 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-01654 | Line 144 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0A13)` bypassing AppDesignTokens |
| DEFECT-01655 | Line 147 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0E0914)` bypassing AppDesignTokens |

### `screens/media/anime_ost_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01656 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-01657 | Line 199 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF071218)` bypassing AppDesignTokens |
| DEFECT-01658 | Line 202 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF08151A)` bypassing AppDesignTokens |

### `screens/media/anime_recommender_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01659 | Line 48 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |

### `screens/media/anime_watch_party_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01660 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_videoController` |
| DEFECT-01661 | Line 38 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_currentUrl` |
| DEFECT-01662 | Line 39 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_currentTitle` |
| DEFECT-01663 | Line 40 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |

### `screens/media/book_reader_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01664 | Line 33 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A14)` bypassing AppDesignTokens |

### `screens/media/downloads_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01665 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |

### `screens/media/episode_alerts_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01666 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabController` |

### `screens/media/hianime_webview_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01667 | Line 65 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_initialUrl` |
| DEFECT-01668 | Line 66 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_meta` |
| DEFECT-01669 | Line 95 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `animeTitle` risked NullCheckError |
| DEFECT-01670 | Line 96 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `animeTitle` risked NullCheckError |
| DEFECT-01671 | Line 114 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_webViewController` risked NullCheckError |
| DEFECT-01672 | Line 123 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_webViewController` risked NullCheckError |
| DEFECT-01673 | Line 124 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_webViewController` risked NullCheckError |
| DEFECT-01674 | Line 135 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `animeTitle` risked NullCheckError |
| DEFECT-01675 | Line 387 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_webViewController` risked NullCheckError |
| DEFECT-01676 | Line 388 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_webViewController` risked NullCheckError |
| DEFECT-01677 | Line 603 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-01678 | Line 609 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-01679 | Line 615 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |

### `screens/media/manga_detail_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01680 | Line 66 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_statusLabel` |
| DEFECT-01681 | Line 67 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_statusPlainLabel` |
| DEFECT-01682 | Line 214 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFFFFF)` bypassing AppDesignTokens |
| DEFECT-01683 | Line 780 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x00000000)` bypassing AppDesignTokens |

### `screens/media/manga_reader_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01684 | Line 134 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `screens/media/manga_section_page.dart` (47 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01685 | Line 124 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6740)` bypassing AppDesignTokens |
| DEFECT-01686 | Line 126 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3EB8FF)` bypassing AppDesignTokens |
| DEFECT-01687 | Line 128 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB84D)` bypassing AppDesignTokens |
| DEFECT-01688 | Line 130 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEE4D6A)` bypassing AppDesignTokens |
| DEFECT-01689 | Line 132 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C5CFC)` bypassing AppDesignTokens |
| DEFECT-01690 | Line 134 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF42A5F5)` bypassing AppDesignTokens |
| DEFECT-01691 | Line 136 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF3B72)` bypassing AppDesignTokens |
| DEFECT-01692 | Line 138 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9F43)` bypassing AppDesignTokens |
| DEFECT-01693 | Line 140 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7B61FF)` bypassing AppDesignTokens |
| DEFECT-01694 | Line 174 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6740)` bypassing AppDesignTokens |
| DEFECT-01695 | Line 175 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFAA52FF)` bypassing AppDesignTokens |
| DEFECT-01696 | Line 176 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB347)` bypassing AppDesignTokens |
| DEFECT-01697 | Line 177 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0C0015)` bypassing AppDesignTokens |
| DEFECT-01698 | Line 178 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6740)` bypassing AppDesignTokens |
| DEFECT-01699 | Line 185 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF80AB)` bypassing AppDesignTokens |
| DEFECT-01700 | Line 186 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7B61FF)` bypassing AppDesignTokens |
| DEFECT-01701 | Line 187 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD6E7)` bypassing AppDesignTokens |
| DEFECT-01702 | Line 188 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0015)` bypassing AppDesignTokens |
| DEFECT-01703 | Line 189 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF80AB)` bypassing AppDesignTokens |
| DEFECT-01704 | Line 196 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01705 | Line 197 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1744)` bypassing AppDesignTokens |
| DEFECT-01706 | Line 198 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF80AB)` bypassing AppDesignTokens |
| DEFECT-01707 | Line 199 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0008)` bypassing AppDesignTokens |
| DEFECT-01708 | Line 200 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01709 | Line 207 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5C8A)` bypassing AppDesignTokens |
| DEFECT-01710 | Line 208 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |
| DEFECT-01711 | Line 209 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB0C8)` bypassing AppDesignTokens |
| DEFECT-01712 | Line 210 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF16000D)` bypassing AppDesignTokens |
| DEFECT-01713 | Line 211 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5C8A)` bypassing AppDesignTokens |
| DEFECT-01714 | Line 232 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabController` |
| DEFECT-01715 | Line 233 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgAnim` |
| DEFECT-01716 | Line 234 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-01717 | Line 235 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-01718 | Line 532 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_sources` |
| DEFECT-01719 | Line 533 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_activeSource` |
| DEFECT-01720 | Line 1080 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01721 | Line 1086 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01722 | Line 1091 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01723 | Line 1107 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01724 | Line 1114 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01725 | Line 1174 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01726 | Line 1179 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01727 | Line 1393 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01728 | Line 1816 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A0010)` bypassing AppDesignTokens |
| DEFECT-01729 | Line 1892 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-01730 | Line 1994 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF80AB)` bypassing AppDesignTokens |
| DEFECT-01731 | Line 2023 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `title` risked NullCheckError |

### `screens/media/photo_memory_album_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01732 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabController` |
| DEFECT-01733 | Line 542 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_isFavorite` |

### `screens/media/watch_history_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01734 | Line 113 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF09111A)` bypassing AppDesignTokens |
| DEFECT-01735 | Line 116 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF08111A)` bypassing AppDesignTokens |
| DEFECT-01736 | Line 292 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF141B24)` bypassing AppDesignTokens |
| DEFECT-01737 | Line 295 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Clear history?',` |
| DEFECT-01738 | Line 302 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'This will remove your continue watching queue a` |
| DEFECT-01739 | Line 311 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Cancel',` |
| DEFECT-01740 | Line 329 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Clear',` |
| DEFECT-01741 | Line 471 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Ep ${entry.episodeNumber} • ${entry.progressTex` |
| DEFECT-01742 | Line 523 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Episode ${entry.episodeNumber} • ${entry.progre` |

### `screens/media/watchlist_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01743 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-01744 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabCtrl` |
| DEFECT-01745 | Line 165 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'WATCHLIST',` |
| DEFECT-01746 | Line 174 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${_anime.length} anime • ${_manga.length} manga` |
| DEFECT-01747 | Line 514 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${item.type == 'manga' ? '📖' : '📺'} ${item.type` |
| DEFECT-01748 | Line 539 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Remove from Watchlist?',` |
| DEFECT-01749 | Line 546 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Remove "${item.title}" from your favorites?',` |
| DEFECT-01750 | Line 555 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Cancel',` |
| DEFECT-01751 | Line 568 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Remove',` |

### `screens/media/web_streamers_hub_page.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01752 | Line 115 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Web Streamers Hub',` |
| DEFECT-01753 | Line 123 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Launch a site inside the app browser with the c` |
| DEFECT-01754 | Line 162 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Streaming shortcuts',` |
| DEFECT-01755 | Line 171 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Pick a source, browse inside the in-app shell, ` |
| DEFECT-01756 | Line 410 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-01757 | Line 418 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-01758 | Line 425 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |

### `screens/memory_ai/conversation_bookmarks_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01759 | Line 95 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Conversation Bookmarks',` |
| DEFECT-01760 | Line 131 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${stats['total_bookmarks']} saved',` |
| DEFECT-01761 | Line 137 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${tags.length} tags',` |
| DEFECT-01762 | Line 159 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Save a Message',` |
| DEFECT-01763 | Line 206 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Save Bookmark',` |

### `screens/memory_ai/emotion_memory_timeline_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01764 | Line 67 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `title: const Text(/* TODO(i18n) */ 'Emotion Timeline'),` |
| DEFECT-01765 | Line 95 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '30-Day Mood Mix',` |
| DEFECT-01766 | Line 104 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Record a moment to build your timeline.',` |
| DEFECT-01767 | Line 117 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `trailing: Text(/* TODO(i18n) */ '${entry.value}'),` |
| DEFECT-01768 | Line 124 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Today in Memory',` |
| DEFECT-01769 | Line 139 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Recent Moments',` |
| DEFECT-01770 | Line 154 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Intensity ${(memory.intensity * 100).round()}%'` |
| DEFECT-01771 | Line 216 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${item.emoji} ${item.label}',` |
| DEFECT-01772 | Line 235 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text(/* TODO(i18n) */ 'Record Moment'),` |

### `screens/memory_ai/enhanced_dream_journal_page.dart` (19 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01773 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-01774 | Line 78 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A4E)` bypassing AppDesignTokens |
| DEFECT-01775 | Line 85 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Dream Journal',` |
| DEFECT-01776 | Line 159 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Dream Mood',` |
| DEFECT-01777 | Line 192 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${m.emoji} ${m.label}',` |
| DEFECT-01778 | Line 222 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Record Your Dream',` |
| DEFECT-01779 | Line 273 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Save Dream',` |
| DEFECT-01780 | Line 303 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `const Text(/* TODO(i18n) */ '🌙', style: TextStyle(fontSize: 64)),` |
| DEFECT-01781 | Line 306 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No dreams recorded yet',` |
| DEFECT-01782 | Line 310 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Record your first dream to start finding patter` |
| DEFECT-01783 | Line 462 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A4E)` bypassing AppDesignTokens |
| DEFECT-01784 | Line 484 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '🌙',` |
| DEFECT-01785 | Line 492 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'This Week',` |
| DEFECT-01786 | Line 499 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${recentDreams.length} dreams recorded',` |
| DEFECT-01787 | Line 528 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No patterns yet',` |
| DEFECT-01788 | Line 532 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Record at least 2 dreams with similar themes to` |
| DEFECT-01789 | Line 542 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Recurring Patterns',` |
| DEFECT-01790 | Line 575 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${isSymbol ? 'Symbol' : 'Theme'} • ${pattern.oc` |
| DEFECT-01791 | Line 588 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '×${pattern.occurrences}',` |

### `screens/memory_ai/relationship_heatmap_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01792 | Line 52 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `title: const Text(/* TODO(i18n) */ 'Relationship Heatmap'),` |
| DEFECT-01793 | Line 75 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Last 4 Weeks',` |
| DEFECT-01794 | Line 82 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Care Signals',` |
| DEFECT-01795 | Line 89 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Recent Sessions',` |
| DEFECT-01796 | Line 230 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `trailing: Text(/* TODO(i18n) */ '${(action.priority * 100).round(` |
| DEFECT-01797 | Line 248 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${session.messageCount} messages, $minutes min'` |
| DEFECT-01798 | Line 251 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Intensity ${(session.emotionalIntensity * 100).` |
| DEFECT-01799 | Line 267 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No sessions yet. Tap the chat icon above to log` |

### `screens/memory_ai/smart_photo_memory_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01800 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-01801 | Line 83 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Smart Photo Memory',` |
| DEFECT-01802 | Line 183 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No memories yet',` |
| DEFECT-01803 | Line 190 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Add your first photo memory',` |
| DEFECT-01804 | Line 357 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Add Photo Memory',` |
| DEFECT-01805 | Line 365 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Describe the photo and its emotional context to` |
| DEFECT-01806 | Line 411 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Add Memory',` |
| DEFECT-01807 | Line 469 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Mood Breakdown',` |
| DEFECT-01808 | Line 505 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${entry.value}',` |

### `screens/memory_ai/voice_clone_training_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01809 | Line 79 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `title: const Text(/* TODO(i18n) */ 'Voice Training'),` |
| DEFECT-01810 | Line 102 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No voice-cloning service is '` |
| DEFECT-01811 | Line 122 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Need ${requirements['min_samples']}-${requireme` |
| DEFECT-01812 | Line 132 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `title: Text(/* TODO(i18n) */ 'Active: ${active.name}'),` |
| DEFECT-01813 | Line 135 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `? /* TODO(i18n) */` |
| DEFECT-01814 | Line 149 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Profiles',` |
| DEFECT-01815 | Line 158 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Create a voice profile to start collecting samp` |
| DEFECT-01816 | Line 177 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `? /* TODO(i18n) */ 'Check samples only'` |
| DEFECT-01817 | Line 189 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Training did not run: no '` |
| DEFECT-01818 | Line 242 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text(/* TODO(i18n) */ 'Create Profile'),` |
| DEFECT-01819 | Line 314 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${profile.samples.length} samples • ${profile.s` |
| DEFECT-01820 | Line 341 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text(/* TODO(i18n) */ 'Add Sample'),` |
| DEFECT-01821 | Line 351 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */` |

### `screens/network/internet_doctor_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01822 | Line 238 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'INTERNET DOCTOR',` |
| DEFECT-01823 | Line 247 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Phone → Internet path',` |
| DEFECT-01824 | Line 317 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Auto-refresh (30s)',` |
| DEFECT-01825 | Line 391 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Retry',` |
| DEFECT-01826 | Line 433 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${diag.totalDuration.inMilliseconds}ms',` |
| DEFECT-01827 | Line 465 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No hops recorded for this run.',` |
| DEFECT-01828 | Line 553 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${h.latencyMs}ms',` |
| DEFECT-01829 | Line 572 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'HISTORY',` |
| DEFECT-01830 | Line 625 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${hd.totalDuration.inMilliseconds}ms',` |

### `screens/productivity/academic_research_page.dart` (12 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01831 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-01832 | Line 28 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-01833 | Line 75 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Research project created! 📚',` |
| DEFECT-01834 | Line 120 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '📚 Academic Research',` |
| DEFECT-01835 | Line 170 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `const Text(/* TODO(i18n) */ '🎓', style: TextStyle(fontSize: 28)),` |
| DEFECT-01836 | Line 177 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Research Assistant',` |
| DEFECT-01837 | Line 185 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Organize your research projects, manage sources` |
| DEFECT-01838 | Line 212 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Project Details',` |
| DEFECT-01839 | Line 235 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Research Level',` |
| DEFECT-01840 | Line 308 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Deadline',` |
| DEFECT-01841 | Line 315 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${_deadline.day}/${_deadline.month}/${_deadline` |
| DEFECT-01842 | Line 391 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Study Analytics',` |

### `screens/productivity/code_review_helper_page.dart` (23 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01843 | Line 23 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6D00)` bypassing AppDesignTokens |
| DEFECT-01844 | Line 101 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '💻 Code Review',` |
| DEFECT-01845 | Line 139 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Analyze Code',` |
| DEFECT-01846 | Line 238 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1117)` bypassing AppDesignTokens |
| DEFECT-01847 | Line 272 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6D00)` bypassing AppDesignTokens |
| DEFECT-01848 | Line 337 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Review Summary',` |
| DEFECT-01849 | Line 352 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01850 | Line 358 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01851 | Line 364 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01852 | Line 371 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01853 | Line 405 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Recommendations',` |
| DEFECT-01854 | Line 416 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01855 | Line 428 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01856 | Line 431 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Issues Found (${_result!.review.issues.length})` |
| DEFECT-01857 | Line 431 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01858 | Line 440 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01859 | Line 475 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'L${issue.line}',` |
| DEFECT-01860 | Line 497 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '💡 ${issue.suggestion}',` |
| DEFECT-01861 | Line 514 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01862 | Line 517 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Suggestions (${_result!.review.suggestions.leng` |
| DEFECT-01863 | Line 517 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01864 | Line 526 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_result` risked NullCheckError |
| DEFECT-01865 | Line 565 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1117)` bypassing AppDesignTokens |

### `screens/productivity/meeting_intelligence_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01866 | Line 28 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4FC3F7)` bypassing AppDesignTokens |
| DEFECT-01867 | Line 29 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF80AB)` bypassing AppDesignTokens |
| DEFECT-01868 | Line 30 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF81C784)` bypassing AppDesignTokens |
| DEFECT-01869 | Line 31 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-01870 | Line 32 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFCE93D8)` bypassing AppDesignTokens |
| DEFECT-01871 | Line 33 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF80CBC4)` bypassing AppDesignTokens |
| DEFECT-01872 | Line 51 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentState` risked NullCheckError |
| DEFECT-01873 | Line 68 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Meeting created! 🤝',` |
| DEFECT-01874 | Line 154 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '🤝 Meeting Intelligence',` |
| DEFECT-01875 | Line 221 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'New Meeting',` |
| DEFECT-01876 | Line 252 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Meeting Type',` |
| DEFECT-01877 | Line 358 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Duration: ${_endTime.difference(_startTime).inM` |
| DEFECT-01878 | Line 377 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |

### `screens/productivity/project_management_page.dart` (26 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01879 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-01880 | Line 32 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01881 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF81C784)` bypassing AppDesignTokens |
| DEFECT-01882 | Line 36 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-01883 | Line 37 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF7043)` bypassing AppDesignTokens |
| DEFECT-01884 | Line 38 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEF5350)` bypassing AppDesignTokens |
| DEFECT-01885 | Line 92 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Project created! 📋',` |
| DEFECT-01886 | Line 202 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '📋 Project Management',` |
| DEFECT-01887 | Line 300 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Create Project',` |
| DEFECT-01888 | Line 321 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Priority',` |
| DEFECT-01889 | Line 407 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Target Deadline',` |
| DEFECT-01890 | Line 414 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${_deadline.day}/${_deadline.month}/${_deadline` |
| DEFECT-01891 | Line 442 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01892 | Line 489 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `const Text(/* TODO(i18n) */ '📋', style: TextStyle(fontSize: 48)),` |
| DEFECT-01893 | Line 492 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No projects yet',` |
| DEFECT-01894 | Line 501 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Create your first project in the New tab',` |
| DEFECT-01895 | Line 598 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${(p.progress * 100).toStringAsFixed(0)}%',` |
| DEFECT-01896 | Line 631 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${tasks.length} tasks',` |
| DEFECT-01897 | Line 672 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Add Task',` |
| DEFECT-01898 | Line 695 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Select Project',` |
| DEFECT-01899 | Line 701 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1B2E)` bypassing AppDesignTokens |
| DEFECT-01900 | Line 810 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Due: ${_taskDue.day}/${_taskDue.month}/${_taskD` |
| DEFECT-01901 | Line 828 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Add Task',` |
| DEFECT-01902 | Line 876 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '✅',` |
| DEFECT-01903 | Line 881 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'All caught up!',` |
| DEFECT-01904 | Line 889 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'No overdue or upcoming tasks',` |

### `screens/rituals/checkin_streak_page.dart` (15 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01905 | Line 54 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-01906 | Line 99 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-01907 | Line 183 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '🎉',` |
| DEFECT-01908 | Line 188 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Check-in Complete!',` |
| DEFECT-01909 | Line 197 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '${derived.current} day streak! +$bonus XP 💕',` |
| DEFECT-01910 | Line 217 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '"Good morning ${WaifuProfiles.currentPetName}~ ` |
| DEFECT-01911 | Line 234 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Thanks! 💕',` |
| DEFECT-01912 | Line 247 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-01913 | Line 313 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '🔥',` |
| DEFECT-01914 | Line 317 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$_currentStreak',` |
| DEFECT-01915 | Line 330 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'Day Streak',` |
| DEFECT-01916 | Line 425 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '"Come back tomorrow, ${WaifuProfiles.currentPet` |
| DEFECT-01917 | Line 479 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ 'STREAK MILESTONES',` |
| DEFECT-01918 | Line 518 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$m',` |
| DEFECT-01919 | Line 529 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ '$m d',` |

### `screens/rituals/daily_affirmations_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01920 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-01921 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |

### `screens/rituals/daily_challenge_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01922 | Line 118 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |

### `screens/rituals/daily_horoscope_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01923 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |

### `screens/rituals/daily_love_letter_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01924 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-01925 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_floatCtrl` |
| DEFECT-01926 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_floatAnim` |

### `screens/rituals/daily_trivia_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01927 | Line 255 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_quiz` |
| DEFECT-01928 | Line 256 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |

### `screens/rituals/fortune_cookie_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01929 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_crackCtrl` |
| DEFECT-01930 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleAnim` |

### `screens/rituals/late_night_mode_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01931 | Line 155 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF5E6BFF)` bypassing AppDesignTokens |
| DEFECT-01932 | Line 156 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9A7BFF)` bypassing AppDesignTokens |
| DEFECT-01933 | Line 161 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9F5C)` bypassing AppDesignTokens |
| DEFECT-01934 | Line 162 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFC857)` bypassing AppDesignTokens |

### `screens/rituals/morning_greeting_card.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01935 | Line 62 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-01936 | Line 63 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |
| DEFECT-01937 | Line 64 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideAnim` |
| DEFECT-01938 | Line 173 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6C1B3A)` bypassing AppDesignTokens |
| DEFECT-01939 | Line 174 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D0030)` bypassing AppDesignTokens |
| DEFECT-01940 | Line 175 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0613)` bypassing AppDesignTokens |

### `screens/rituals/quote_of_day_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01941 | Line 43 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bounceCtrl` |
| DEFECT-01942 | Line 44 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bounceAnim` |
| DEFECT-01943 | Line 211 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF07071A)` bypassing AppDesignTokens |

### `screens/rituals/zero_two_diary_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01944 | Line 341 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0814)` bypassing AppDesignTokens |
| DEFECT-01945 | Line 478 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D0B3E)` bypassing AppDesignTokens |

### `screens/security/personal_dlp_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01946 | Line 152 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1D29)` bypassing AppDesignTokens |
| DEFECT-01947 | Line 648 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1D29)` bypassing AppDesignTokens |

### `screens/security/privacy_controls_screen.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01948 | Line 52 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_analyticsEnabled` |
| DEFECT-01949 | Line 53 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_crashReportingEnabled` |
| DEFECT-01950 | Line 54 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_personalizationEnabled` |
| DEFECT-01951 | Line 55 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_voiceRecordingEnabled` |

### `screens/smart_features/decision_helper_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01952 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-01953 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |
| DEFECT-01954 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF151620)` bypassing AppDesignTokens |
| DEFECT-01955 | Line 465 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF151620)` bypassing AppDesignTokens |
| DEFECT-01956 | Line 497 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |

### `screens/smart_features/document_scanner_page.dart` (21 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01957 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-01958 | Line 118 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01959 | Line 210 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01960 | Line 248 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01961 | Line 344 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01962 | Line 402 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01963 | Line 442 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01964 | Line 449 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01965 | Line 615 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01966 | Line 617 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01967 | Line 624 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01968 | Line 668 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01969 | Line 701 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01970 | Line 736 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01971 | Line 742 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01972 | Line 827 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01973 | Line 834 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01974 | Line 854 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01975 | Line 858 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01976 | Line 957 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01977 | Line 1070 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |

### `screens/smart_features/expense_analyzer_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01978 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-01979 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |
| DEFECT-01980 | Line 41 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B35)` bypassing AppDesignTokens |
| DEFECT-01981 | Line 42 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF151620)` bypassing AppDesignTokens |
| DEFECT-01982 | Line 413 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B35)` bypassing AppDesignTokens |

### `screens/smart_features/focus_mode_coach_page.dart` (25 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-01983 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabController` |
| DEFECT-01984 | Line 106 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-01985 | Line 111 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-01986 | Line 113 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-01987 | Line 214 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01988 | Line 313 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01989 | Line 318 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01990 | Line 375 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01991 | Line 380 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01992 | Line 391 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01993 | Line 401 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01994 | Line 420 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01995 | Line 450 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01996 | Line 506 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-01997 | Line 510 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01998 | Line 582 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-01999 | Line 599 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02000 | Line 713 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02001 | Line 736 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02002 | Line 875 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02003 | Line 946 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02004 | Line 994 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02005 | Line 1037 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02006 | Line 1038 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02007 | Line 1051 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |

### `screens/smart_features/inbox_copilot_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02008 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-02009 | Line 26 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |

### `screens/smart_features/knowledge_search_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02010 | Line 32 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02011 | Line 88 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_debounce` risked NullCheckError |
| DEFECT-02012 | Line 269 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1B2E)` bypassing AppDesignTokens |
| DEFECT-02013 | Line 427 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF81C784)` bypassing AppDesignTokens |
| DEFECT-02014 | Line 429 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF64B5F6)` bypassing AppDesignTokens |
| DEFECT-02015 | Line 431 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02016 | Line 433 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBA68C8)` bypassing AppDesignTokens |
| DEFECT-02017 | Line 435 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF7043)` bypassing AppDesignTokens |
| DEFECT-02018 | Line 437 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4FC3F7)` bypassing AppDesignTokens |

### `screens/smart_features/life_timeline_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02019 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-02020 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |
| DEFECT-02021 | Line 27 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |
| DEFECT-02022 | Line 28 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF151620)` bypassing AppDesignTokens |

### `screens/smart_features/smart_daily_briefing_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02023 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-02024 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |
| DEFECT-02025 | Line 26 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02026 | Line 1007 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF7043)` bypassing AppDesignTokens |
| DEFECT-02027 | Line 1009 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02028 | Line 1012 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF81C784)` bypassing AppDesignTokens |

### `screens/smart_features/smart_study_page.dart` (31 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02029 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |
| DEFECT-02030 | Line 228 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeQuiz` risked NullCheckError |
| DEFECT-02031 | Line 237 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeQuiz` risked NullCheckError |
| DEFECT-02032 | Line 241 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeQuiz` risked NullCheckError |
| DEFECT-02033 | Line 243 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeQuiz` risked NullCheckError |
| DEFECT-02034 | Line 349 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02035 | Line 506 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeQuiz` risked NullCheckError |
| DEFECT-02036 | Line 514 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeQuiz` risked NullCheckError |
| DEFECT-02037 | Line 523 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02038 | Line 532 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeQuiz` risked NullCheckError |
| DEFECT-02039 | Line 534 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02040 | Line 570 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02041 | Line 577 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeQuiz` risked NullCheckError |
| DEFECT-02042 | Line 592 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02043 | Line 651 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02044 | Line 719 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02045 | Line 726 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02046 | Line 733 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02047 | Line 850 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02048 | Line 851 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02049 | Line 870 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02050 | Line 886 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02051 | Line 922 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1B2E)` bypassing AppDesignTokens |
| DEFECT-02052 | Line 969 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02053 | Line 989 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02054 | Line 1091 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02055 | Line 1141 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02056 | Line 1147 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02057 | Line 1264 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02058 | Line 1465 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02059 | Line 1506 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `color` risked NullCheckError |

### `screens/smart_features/voice_automation_page.dart` (14 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02060 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-02061 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_resultCtrl` |
| DEFECT-02062 | Line 270 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02063 | Line 272 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02064 | Line 404 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02065 | Line 443 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02066 | Line 495 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02067 | Line 598 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02068 | Line 603 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02069 | Line 614 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02070 | Line 624 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02071 | Line 664 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02072 | Line 740 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02073 | Line 763 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |

### `screens/social/achievement_room_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02074 | Line 93 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0B0914)` bypassing AppDesignTokens |

### `screens/social/achievements_gallery_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02075 | Line 51 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0B0A14)` bypassing AppDesignTokens |
| DEFECT-02076 | Line 336 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x44FFFFFF)` bypassing AppDesignTokens |

### `screens/social/ai_pen_pal_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02077 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_envelopeCtrl` |
| DEFECT-02078 | Line 418 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02079 | Line 421 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02080 | Line 430 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/social/chat_cards_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02081 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_staggerCtrl` |
| DEFECT-02082 | Line 166 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/social/collaborative_playlist_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02083 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_listAnimCtrl` |

### `screens/social/conflict_resolution_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02084 | Line 36 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentState` risked NullCheckError |
| DEFECT-02085 | Line 153 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_strategies` risked NullCheckError |

### `screens/social/friends_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02086 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tab` |
| DEFECT-02087 | Line 149 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `); // TODO(i18n): Friend request sent` |
| DEFECT-02088 | Line 184 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `); // TODO(i18n): Friend added` |

### `screens/social/gift_intelligence_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02089 | Line 38 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentState` risked NullCheckError |
| DEFECT-02090 | Line 148 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastIdea` risked NullCheckError |
| DEFECT-02091 | Line 154 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastIdea` risked NullCheckError |
| DEFECT-02092 | Line 158 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastIdea` risked NullCheckError |
| DEFECT-02093 | Line 162 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastIdea` risked NullCheckError |

### `screens/social/gratitude_journal_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02094 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |

### `screens/social/leaderboard_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02095 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabCtrl` |
| DEFECT-02096 | Line 66 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (error) {` |
| DEFECT-02097 | Line 90 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (error) {` |

### `screens/social/life_events_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02098 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_sparkCtrl` |
| DEFECT-02099 | Line 131 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_data` risked NullCheckError |
| DEFECT-02100 | Line 167 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-02101 | Line 169 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-02102 | Line 183 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-02103 | Line 208 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |

### `screens/social/long_distance_relationship_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02104 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabController` |
| DEFECT-02105 | Line 41 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentState` risked NullCheckError |

### `screens/social/love_calculator_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02106 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-02107 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-02108 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particleCtrl` |
| DEFECT-02109 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_typewriterCtrl` |
| DEFECT-02110 | Line 299 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-02111 | Line 300 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |

### `screens/social/memory_book_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02112 | Line 102 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02113 | Line 394 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0814)` bypassing AppDesignTokens |
| DEFECT-02114 | Line 534 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D0B3E)` bypassing AppDesignTokens |
| DEFECT-02115 | Line 535 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1A2E)` bypassing AppDesignTokens |

### `screens/social/memory_stack_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02116 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02117 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabCtrl` |

### `screens/social/memory_vault_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02118 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animController` |

### `screens/social/memory_wall_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02119 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02120 | Line 170 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02121 | Line 513 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A18)` bypassing AppDesignTokens |

### `screens/social/relationship_evolution_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02122 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_starCtrl` |
| DEFECT-02123 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bonusCtrl` |
| DEFECT-02124 | Line 29 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF606060)` bypassing AppDesignTokens |
| DEFECT-02125 | Line 30 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4E9AF1)` bypassing AppDesignTokens |
| DEFECT-02126 | Line 31 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D364)` bypassing AppDesignTokens |
| DEFECT-02127 | Line 32 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |
| DEFECT-02128 | Line 33 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF7EB6)` bypassing AppDesignTokens |
| DEFECT-02129 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |

### `screens/social/relationship_timeline_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02130 | Line 107 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02131 | Line 329 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02132 | Line 350 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D0B3E)` bypassing AppDesignTokens |
| DEFECT-02133 | Line 386 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_generatedStory` risked NullCheckError |
| DEFECT-02134 | Line 394 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D0B3E)` bypassing AppDesignTokens |

### `screens/social/social_event_planner_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02135 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabController` |
| DEFECT-02136 | Line 42 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentState` risked NullCheckError |

### `screens/social_advanced/contacts_lookup_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02137 | Line 116 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2E7D32)` bypassing AppDesignTokens |

### `screens/social_advanced/social_features_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02138 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ringCtrl` |
| DEFECT-02139 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ringAnim` |
| DEFECT-02140 | Line 97 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1565C0)` bypassing AppDesignTokens |

### `screens/travel/travel_planner_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02141 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabController` |
| DEFECT-02142 | Line 43 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentState` risked NullCheckError |

### `screens/utilities/about_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02143 | Line 116 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF090710)` bypassing AppDesignTokens |
| DEFECT-02144 | Line 1457 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB44FD6)` bypassing AppDesignTokens |
| DEFECT-02145 | Line 1605 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-02146 | Line 1654 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_touchPos` risked NullCheckError |
| DEFECT-02147 | Line 1655 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_touchPos` risked NullCheckError |
| DEFECT-02148 | Line 1744 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-02149 | Line 1745 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fade` |
| DEFECT-02150 | Line 1785 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF161618)` bypassing AppDesignTokens |

### `screens/utilities/advanced_settings_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02151 | Line 97 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02152 | Line 112 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02153 | Line 151 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02154 | Line 188 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF081019)` bypassing AppDesignTokens |

### `screens/utilities/ai_image_journal_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02155 | Line 67 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-02156 | Line 99 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/ai_photo_animeifier_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02157 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_transformCtrl` |
| DEFECT-02158 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entranceCtrl` |
| DEFECT-02159 | Line 39 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF8A80)` bypassing AppDesignTokens |
| DEFECT-02160 | Line 45 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5252)` bypassing AppDesignTokens |
| DEFECT-02161 | Line 51 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE040FB)` bypassing AppDesignTokens |
| DEFECT-02162 | Line 57 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-02163 | Line 63 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02164 | Line 69 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF81C784)` bypassing AppDesignTokens |
| DEFECT-02165 | Line 129 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-02166 | Line 381 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-02167 | Line 388 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE040FB)` bypassing AppDesignTokens |
| DEFECT-02168 | Line 596 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-02169 | Line 610 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE040FB)` bypassing AppDesignTokens |

### `screens/utilities/ai_writing_coach_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02170 | Line 50 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02171 | Line 92 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02172 | Line 121 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02173 | Line 526 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02174 | Line 878 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1830)` bypassing AppDesignTokens |

### `screens/utilities/ambient_soundscapes_page.dart` (23 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02175 | Line 46 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF81D4FA)` bypassing AppDesignTokens |
| DEFECT-02176 | Line 47 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4FC3F7)` bypassing AppDesignTokens |
| DEFECT-02177 | Line 48 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1B2A)` bypassing AppDesignTokens |
| DEFECT-02178 | Line 56 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF66BB6A)` bypassing AppDesignTokens |
| DEFECT-02179 | Line 57 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF43A047)` bypassing AppDesignTokens |
| DEFECT-02180 | Line 58 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1F0A)` bypassing AppDesignTokens |
| DEFECT-02181 | Line 66 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02182 | Line 67 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF536DFE)` bypassing AppDesignTokens |
| DEFECT-02183 | Line 68 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A1A)` bypassing AppDesignTokens |
| DEFECT-02184 | Line 76 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02185 | Line 77 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0097A7)` bypassing AppDesignTokens |
| DEFECT-02186 | Line 78 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1A2E)` bypassing AppDesignTokens |
| DEFECT-02187 | Line 86 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF8A65)` bypassing AppDesignTokens |
| DEFECT-02188 | Line 87 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF7043)` bypassing AppDesignTokens |
| DEFECT-02189 | Line 88 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1008)` bypassing AppDesignTokens |
| DEFECT-02190 | Line 96 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB3E5FC)` bypassing AppDesignTokens |
| DEFECT-02191 | Line 97 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF81D4FA)` bypassing AppDesignTokens |
| DEFECT-02192 | Line 98 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1520)` bypassing AppDesignTokens |
| DEFECT-02193 | Line 114 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entranceCtrl` |
| DEFECT-02194 | Line 167 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_player` risked NullCheckError |
| DEFECT-02195 | Line 184 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02196 | Line 193 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02197 | Line 253 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A1A)` bypassing AppDesignTokens |

### `screens/utilities/animated_splash_screen.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02198 | Line 45 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_logoCtrl` |
| DEFECT-02199 | Line 46 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particleCtrl` |
| DEFECT-02200 | Line 47 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_logoScale` |
| DEFECT-02201 | Line 48 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_logoOpacity` |
| DEFECT-02202 | Line 49 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_textSlide` |
| DEFECT-02203 | Line 50 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particles` |
| DEFECT-02204 | Line 101 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6C63FF)` bypassing AppDesignTokens |
| DEFECT-02205 | Line 187 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A0F)` bypassing AppDesignTokens |
| DEFECT-02206 | Line 200 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A0F)` bypassing AppDesignTokens |

### `screens/utilities/anime_player_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02207 | Line 84 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_videoController` risked NullCheckError |
| DEFECT-02208 | Line 85 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_videoController` risked NullCheckError |
| DEFECT-02209 | Line 147 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02210 | Line 170 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `headers` risked NullCheckError |
| DEFECT-02211 | Line 184 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_videoController` risked NullCheckError |
| DEFECT-02212 | Line 193 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_videoController` risked NullCheckError |
| DEFECT-02213 | Line 238 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_videoController` risked NullCheckError |
| DEFECT-02214 | Line 247 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02215 | Line 291 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/anime_section_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02216 | Line 148 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02217 | Line 200 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02218 | Line 1769 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/anime_sticker_sheet.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02219 | Line 104 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-02220 | Line 143 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF12101E)` bypassing AppDesignTokens |

### `screens/utilities/anniversary_page.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02221 | Line 47 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02222 | Line 65 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A2E)` bypassing AppDesignTokens |
| DEFECT-02223 | Line 90 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02224 | Line 103 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_startDate` risked NullCheckError |
| DEFECT-02225 | Line 104 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_startDate` risked NullCheckError |
| DEFECT-02226 | Line 105 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_startDate` risked NullCheckError |
| DEFECT-02227 | Line 171 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_startDate` risked NullCheckError |

### `screens/utilities/app_icon_picker_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02228 | Line 66 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02229 | Line 95 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02230 | Line 118 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFAA00FF)` bypassing AppDesignTokens |
| DEFECT-02231 | Line 510 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-02232 | Line 519 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6200EA)` bypassing AppDesignTokens |
| DEFECT-02233 | Line 528 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A2E)` bypassing AppDesignTokens |
| DEFECT-02234 | Line 537 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF48FB1)` bypassing AppDesignTokens |
| DEFECT-02235 | Line 546 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02236 | Line 555 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5722)` bypassing AppDesignTokens |

### `screens/utilities/app_logs_page.dart` (56 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02237 | Line 37 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_streamSub` |
| DEFECT-02238 | Line 38 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_rotationSub` |
| DEFECT-02239 | Line 186 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8B949E)` bypassing AppDesignTokens |
| DEFECT-02240 | Line 188 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF58A6FF)` bypassing AppDesignTokens |
| DEFECT-02241 | Line 190 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE3B341)` bypassing AppDesignTokens |
| DEFECT-02242 | Line 192 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF85149)` bypassing AppDesignTokens |
| DEFECT-02243 | Line 199 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF21262D)` bypassing AppDesignTokens |
| DEFECT-02244 | Line 201 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1F3554)` bypassing AppDesignTokens |
| DEFECT-02245 | Line 203 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF382914)` bypassing AppDesignTokens |
| DEFECT-02246 | Line 205 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3C1E20)` bypassing AppDesignTokens |
| DEFECT-02247 | Line 311 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF161B22)` bypassing AppDesignTokens |
| DEFECT-02248 | Line 370 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF21262D)` bypassing AppDesignTokens |
| DEFECT-02249 | Line 376 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D4DD)` bypassing AppDesignTokens |
| DEFECT-02250 | Line 386 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8B949E)` bypassing AppDesignTokens |
| DEFECT-02251 | Line 409 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1117)` bypassing AppDesignTokens |
| DEFECT-02252 | Line 411 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF30363D)` bypassing AppDesignTokens |
| DEFECT-02253 | Line 418 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE6EDF3)` bypassing AppDesignTokens |
| DEFECT-02254 | Line 434 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF30363D)` bypassing AppDesignTokens |
| DEFECT-02255 | Line 463 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF238636)` bypassing AppDesignTokens |
| DEFECT-02256 | Line 499 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1117)` bypassing AppDesignTokens |
| DEFECT-02257 | Line 501 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF161B22)` bypassing AppDesignTokens |
| DEFECT-02258 | Line 520 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF39D353)` bypassing AppDesignTokens |
| DEFECT-02259 | Line 526 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF39D353)` bypassing AppDesignTokens |
| DEFECT-02260 | Line 590 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF58A6FF)` bypassing AppDesignTokens |
| DEFECT-02261 | Line 606 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1F242C)` bypassing AppDesignTokens |
| DEFECT-02262 | Line 766 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF161B22)` bypassing AppDesignTokens |
| DEFECT-02263 | Line 800 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1117)` bypassing AppDesignTokens |
| DEFECT-02264 | Line 803 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF30363D)` bypassing AppDesignTokens |
| DEFECT-02265 | Line 807 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF30363D)` bypassing AppDesignTokens |
| DEFECT-02266 | Line 811 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF58A6FF)` bypassing AppDesignTokens |
| DEFECT-02267 | Line 822 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF161B22)` bypassing AppDesignTokens |
| DEFECT-02268 | Line 844 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF21262D)` bypassing AppDesignTokens |
| DEFECT-02269 | Line 849 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF58A6FF)` bypassing AppDesignTokens |
| DEFECT-02270 | Line 885 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF21262D)` bypassing AppDesignTokens |
| DEFECT-02271 | Line 890 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF58A6FF)` bypassing AppDesignTokens |
| DEFECT-02272 | Line 916 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF161B22)` bypassing AppDesignTokens |
| DEFECT-02273 | Line 942 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF21262D)` bypassing AppDesignTokens |
| DEFECT-02274 | Line 947 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF30363D)` bypassing AppDesignTokens |
| DEFECT-02275 | Line 978 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1F242C)` bypassing AppDesignTokens |
| DEFECT-02276 | Line 999 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D4DD)` bypassing AppDesignTokens |
| DEFECT-02277 | Line 1012 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1C3238)` bypassing AppDesignTokens |
| DEFECT-02278 | Line 1013 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF21262D)` bypassing AppDesignTokens |
| DEFECT-02279 | Line 1017 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D4DD)` bypassing AppDesignTokens |
| DEFECT-02280 | Line 1018 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF30363D)` bypassing AppDesignTokens |
| DEFECT-02281 | Line 1028 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D4DD)` bypassing AppDesignTokens |
| DEFECT-02282 | Line 1038 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D4DD)` bypassing AppDesignTokens |
| DEFECT-02283 | Line 1051 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D4DD)` bypassing AppDesignTokens |
| DEFECT-02284 | Line 1082 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF382914)` bypassing AppDesignTokens |
| DEFECT-02285 | Line 1183 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF238636)` bypassing AppDesignTokens |
| DEFECT-02286 | Line 1233 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6E7681)` bypassing AppDesignTokens |
| DEFECT-02287 | Line 1266 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D4DD)` bypassing AppDesignTokens |
| DEFECT-02288 | Line 1281 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE6EDF3)` bypassing AppDesignTokens |
| DEFECT-02289 | Line 1302 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF161B22)` bypassing AppDesignTokens |
| DEFECT-02290 | Line 1308 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8B949E)` bypassing AppDesignTokens |
| DEFECT-02291 | Line 1318 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF58A6FF)` bypassing AppDesignTokens |
| DEFECT-02292 | Line 1353 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1F6FEB)` bypassing AppDesignTokens |

### `screens/utilities/auto_answer_self_test_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02293 | Line 1 | CRITICAL | `LEAK_CONTROLLER` | 2 TextEditingController instances in State without dispose() |

### `screens/utilities/auto_learning_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02294 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02295 | Line 68 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/auto_life_log_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02296 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02297 | Line 120 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF161B22)` bypassing AppDesignTokens |

### `screens/utilities/auto_life_manager_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02298 | Line 17 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-02299 | Line 18 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0C0A00)` bypassing AppDesignTokens |
| DEFECT-02300 | Line 115 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02301 | Line 116 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |
| DEFECT-02302 | Line 117 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFAB40)` bypassing AppDesignTokens |
| DEFECT-02303 | Line 118 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-02304 | Line 119 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4FA8)` bypassing AppDesignTokens |
| DEFECT-02305 | Line 123 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5252)` bypassing AppDesignTokens |
| DEFECT-02306 | Line 124 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFAB40)` bypassing AppDesignTokens |
| DEFECT-02307 | Line 125 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |
| DEFECT-02308 | Line 126 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02309 | Line 444 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4FA8)` bypassing AppDesignTokens |
| DEFECT-02310 | Line 535 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF120E00)` bypassing AppDesignTokens |

### `screens/utilities/auto_workflow_builder_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02311 | Line 16 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02312 | Line 17 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF060C0D)` bypassing AppDesignTokens |
| DEFECT-02313 | Line 305 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_preview` risked NullCheckError |
| DEFECT-02314 | Line 306 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_preview` risked NullCheckError |
| DEFECT-02315 | Line 311 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_preview` risked NullCheckError |
| DEFECT-02316 | Line 440 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080E10)` bypassing AppDesignTokens |

### `screens/utilities/background_insights_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02317 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |

### `screens/utilities/battery_saver_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02318 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowPulseCtrl` |
| DEFECT-02319 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scanLineCtrl` |
| DEFECT-02320 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ringCtrl` |
| DEFECT-02321 | Line 210 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02322 | Line 378 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/utilities/bill_splitter_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02323 | Line 89 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/black_box_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02324 | Line 126 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-02325 | Line 196 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_live` risked NullCheckError |

### `screens/utilities/book_recommender_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02326 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02327 | Line 101 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02328 | Line 499 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |

### `screens/utilities/bucket_list_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02329 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02330 | Line 111 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02331 | Line 133 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02332 | Line 148 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02333 | Line 211 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080E14)` bypassing AppDesignTokens |

### `screens/utilities/character_database_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02334 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animationController` |
| DEFECT-02335 | Line 36 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnimation` |
| DEFECT-02336 | Line 78 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02337 | Line 108 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/chat_analytics_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02338 | Line 186 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/chat_search_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02339 | Line 49 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02340 | Line 269 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02341 | Line 277 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02342 | Line 286 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/utilities/chat_share_export_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02343 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02344 | Line 72 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02345 | Line 129 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080A12)` bypassing AppDesignTokens |
| DEFECT-02346 | Line 414 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB44FD6)` bypassing AppDesignTokens |

### `screens/utilities/clipboard_manager_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02347 | Line 43 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02348 | Line 93 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `data` risked NullCheckError |

### `screens/utilities/cloud_sync_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02349 | Line 120 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (error) {` |
| DEFECT-02350 | Line 196 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (error) {` |

### `screens/utilities/code_reviewer_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02351 | Line 100 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1117)` bypassing AppDesignTokens |
| DEFECT-02352 | Line 151 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_review` risked NullCheckError |
| DEFECT-02353 | Line 155 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_review` risked NullCheckError |
| DEFECT-02354 | Line 158 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_review` risked NullCheckError |
| DEFECT-02355 | Line 159 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_review` risked NullCheckError |
| DEFECT-02356 | Line 166 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_review` risked NullCheckError |
| DEFECT-02357 | Line 175 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_review` risked NullCheckError |
| DEFECT-02358 | Line 199 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_review` risked NullCheckError |

### `screens/utilities/cognitive_load_detector_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02359 | Line 17 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080A0F)` bypassing AppDesignTokens |
| DEFECT-02360 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-02361 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseAnim` |
| DEFECT-02362 | Line 212 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0C0E14)` bypassing AppDesignTokens |
| DEFECT-02363 | Line 218 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0C0E14)` bypassing AppDesignTokens |
| DEFECT-02364 | Line 439 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0C0E14)` bypassing AppDesignTokens |

### `screens/utilities/companion_builder_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02365 | Line 49 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_avatarImage` risked NullCheckError |
| DEFECT-02366 | Line 50 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_avatarImage` risked NullCheckError |
| DEFECT-02367 | Line 52 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02368 | Line 1 | CRITICAL | `LEAK_CONTROLLER` | 2 TextEditingController instances in State without dispose() |

### `screens/utilities/companion_profile_detail_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02369 | Line 45 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `screens/utilities/companion_profiles_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02370 | Line 129 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `screens/utilities/companion_selection_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02371 | Line 81 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `title: /* TODO(i18n) */ Text(` |
| DEFECT-02372 | Line 95 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `child: /* TODO(i18n) */ Text(` |
| DEFECT-02373 | Line 108 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `child: /* TODO(i18n) */ Text('Delete', style: GoogleFonts.outfit(` |

### `screens/utilities/conversation_summary_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02374 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_floatCtrl` |
| DEFECT-02375 | Line 77 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02376 | Line 101 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02377 | Line 182 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/countdown_timer_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02378 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-02379 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseAnim` |
| DEFECT-02380 | Line 195 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF08080E)` bypassing AppDesignTokens |

### `screens/utilities/couples_mode_page.dart` (27 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02381 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entranceCtrl` |
| DEFECT-02382 | Line 36 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_heartCtrl` |
| DEFECT-02383 | Line 165 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_anniversary` risked NullCheckError |
| DEFECT-02384 | Line 248 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02385 | Line 280 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A0A1E)` bypassing AppDesignTokens |
| DEFECT-02386 | Line 475 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02387 | Line 482 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02388 | Line 492 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02389 | Line 500 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02390 | Line 535 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02391 | Line 548 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02392 | Line 559 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02393 | Line 576 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A0A1E)` bypassing AppDesignTokens |
| DEFECT-02394 | Line 613 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-02395 | Line 794 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `pickedDate` risked NullCheckError |
| DEFECT-02396 | Line 821 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-02397 | Line 881 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02398 | Line 938 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02399 | Line 970 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02400 | Line 1024 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02401 | Line 1062 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_anniversary` risked NullCheckError |
| DEFECT-02402 | Line 1063 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_anniversary` risked NullCheckError |
| DEFECT-02403 | Line 1068 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_anniversary` risked NullCheckError |
| DEFECT-02404 | Line 1069 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_anniversary` risked NullCheckError |
| DEFECT-02405 | Line 1103 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02406 | Line 1126 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02407 | Line 1131 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |

### `screens/utilities/daily_ritual_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02408 | Line 62 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entranceCtrl` |
| DEFECT-02409 | Line 63 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-02410 | Line 64 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_staggerCtrl` |
| DEFECT-02411 | Line 65 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_cardOpacities` |
| DEFECT-02412 | Line 66 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_cardSlides` |
| DEFECT-02413 | Line 304 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02414 | Line 306 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02415 | Line 307 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02416 | Line 324 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A1A)` bypassing AppDesignTokens |
| DEFECT-02417 | Line 325 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF050510)` bypassing AppDesignTokens |
| DEFECT-02418 | Line 959 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF12121E)` bypassing AppDesignTokens |
| DEFECT-02419 | Line 989 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF202031)` bypassing AppDesignTokens |
| DEFECT-02420 | Line 1180 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF12121E)` bypassing AppDesignTokens |

### `screens/utilities/daily_streak_rewards_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02421 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_streakPulseCtrl` |
| DEFECT-02422 | Line 176 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6D00)` bypassing AppDesignTokens |
| DEFECT-02423 | Line 270 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02424 | Line 276 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/utilities/data_vault_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02425 | Line 34 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-02426 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowAnim` |
| DEFECT-02427 | Line 81 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-02428 | Line 100 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-02429 | Line 195 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02430 | Line 234 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02431 | Line 251 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02432 | Line 260 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02433 | Line 293 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02434 | Line 358 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02435 | Line 363 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-02436 | Line 365 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02437 | Line 449 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF050510)` bypassing AppDesignTokens |

### `screens/utilities/date_night_planner_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02438 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02439 | Line 83 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02440 | Line 137 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02441 | Line 398 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB44FD6)` bypassing AppDesignTokens |

### `screens/utilities/day_recap_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02442 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animController` |

### `screens/utilities/digital_clone_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02443 | Line 102 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/digital_twin_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02444 | Line 14 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-02445 | Line 15 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080C14)` bypassing AppDesignTokens |
| DEFECT-02446 | Line 425 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0E1420)` bypassing AppDesignTokens |

### `screens/utilities/dream_journal_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02447 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02448 | Line 66 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02449 | Line 76 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02450 | Line 99 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02451 | Line 122 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF12101E)` bypassing AppDesignTokens |

### `screens/utilities/dream_mode_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02452 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02453 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_breatheCtrl` |
| DEFECT-02454 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_breatheAnim` |
| DEFECT-02455 | Line 94 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02456 | Line 146 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/editable_profile_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02457 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_nameCtrl` |
| DEFECT-02458 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_locationCtrl` |
| DEFECT-02459 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_emailCtrl` |
| DEFECT-02460 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bioCtrl` |
| DEFECT-02461 | Line 86 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02462 | Line 90 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02463 | Line 282 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `dob` risked NullCheckError |
| DEFECT-02464 | Line 341 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dob` risked NullCheckError |

### `screens/utilities/emergency_sos_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02465 | Line 34 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-02466 | Line 68 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02467 | Line 76 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02468 | Line 178 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02469 | Line 204 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02470 | Line 215 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/error_memory_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02471 | Line 106 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |

### `screens/utilities/export_chat_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02472 | Line 353 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `// TODO(i18n): Wrap with AppLocalizations` |
| DEFECT-02473 | Line 366 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `// TODO(i18n): Wrap with AppLocalizations` |

### `screens/utilities/features_hub_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02474 | Line 300 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_sakuraCtrl` |
| DEFECT-02475 | Line 302 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_petals` |
| DEFECT-02476 | Line 303 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_categories` |
| DEFECT-02477 | Line 305 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_searchCtrl` |
| DEFECT-02478 | Line 306 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scrollController` |
| DEFECT-02479 | Line 325 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB7D5)` bypassing AppDesignTokens |
| DEFECT-02480 | Line 326 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFCCE3)` bypassing AppDesignTokens |
| DEFECT-02481 | Line 1374 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `key` risked NullCheckError |

### `screens/utilities/features_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02482 | Line 640 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-02483 | Line 641 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_opacity` |
| DEFECT-02484 | Line 642 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slide` |

### `screens/utilities/file_intelligence_page.dart` (16 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02485 | Line 116 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02486 | Line 211 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02487 | Line 220 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02488 | Line 232 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02489 | Line 240 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02490 | Line 243 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02491 | Line 248 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02492 | Line 252 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02493 | Line 255 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02494 | Line 260 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02495 | Line 265 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02496 | Line 272 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02497 | Line 284 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02498 | Line 299 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |
| DEFECT-02499 | Line 305 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1117)` bypassing AppDesignTokens |
| DEFECT-02500 | Line 309 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_analysis` risked NullCheckError |

### `screens/utilities/future_sim_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02501 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02502 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shakeCtrl` |
| DEFECT-02503 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |

### `screens/utilities/future_simulation_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02504 | Line 13 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFAB40)` bypassing AppDesignTokens |
| DEFECT-02505 | Line 14 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0C0A06)` bypassing AppDesignTokens |
| DEFECT-02506 | Line 339 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF120F08)` bypassing AppDesignTokens |

### `screens/utilities/gacha_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02507 | Line 28 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-02508 | Line 30 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB24BF3)` bypassing AppDesignTokens |
| DEFECT-02509 | Line 32 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4B9EF3)` bypassing AppDesignTokens |
| DEFECT-02510 | Line 34 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7FBF7F)` bypassing AppDesignTokens |
| DEFECT-02511 | Line 59 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shakeCtrl` |
| DEFECT-02512 | Line 60 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-02513 | Line 61 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particleCtrl` |
| DEFECT-02514 | Line 62 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shakeAnim` |
| DEFECT-02515 | Line 63 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowAnim` |

### `screens/utilities/geofencing_settings_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02516 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02517 | Line 107 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/goal_tracker_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02518 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_headerController` |

### `screens/utilities/habit_streak_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02519 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shimmerCtrl` |
| DEFECT-02520 | Line 101 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02521 | Line 239 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02522 | Line 244 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02523 | Line 495 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `// TODO(i18n): Wrap with AppLocalizations` |

### `screens/utilities/hub_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02524 | Line 64 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02525 | Line 65 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |

### `screens/utilities/hydration_tracker_page.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02526 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fillCtrl` |
| DEFECT-02527 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fillAnim` |
| DEFECT-02528 | Line 102 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02529 | Line 121 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02530 | Line 154 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02531 | Line 431 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02532 | Line 577 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0097A7)` bypassing AppDesignTokens |

### `screens/utilities/image_pack_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02533 | Line 61 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animationController` |
| DEFECT-02534 | Line 326 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentBgUrl` risked NullCheckError |

### `screens/utilities/kaomoji_picker_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02535 | Line 105 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |

### `screens/utilities/knowledge_graph_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02536 | Line 47 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/life_countdown_page.dart` (12 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02537 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-02538 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ringCtrl` |
| DEFECT-02539 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_confettiCtrl` |
| DEFECT-02540 | Line 165 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-02541 | Line 166 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02542 | Line 167 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-02543 | Line 273 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-02544 | Line 282 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02545 | Line 291 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-02546 | Line 412 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-02547 | Line 419 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02548 | Line 426 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |

### `screens/utilities/life_dashboard_page.dart` (25 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02549 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entranceCtrl` |
| DEFECT-02550 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scoreCtrl` |
| DEFECT-02551 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-02552 | Line 119 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5252)` bypassing AppDesignTokens |
| DEFECT-02553 | Line 124 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02554 | Line 129 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02555 | Line 134 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02556 | Line 139 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE040FB)` bypassing AppDesignTokens |
| DEFECT-02557 | Line 259 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-02558 | Line 309 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02559 | Line 313 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02560 | Line 490 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02561 | Line 513 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02562 | Line 545 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6F00)` bypassing AppDesignTokens |
| DEFECT-02563 | Line 547 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02564 | Line 548 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-02565 | Line 549 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02566 | Line 550 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF5C6BC0)` bypassing AppDesignTokens |
| DEFECT-02567 | Line 561 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02568 | Line 638 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02569 | Line 682 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-02570 | Line 683 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-02571 | Line 684 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5252)` bypassing AppDesignTokens |
| DEFECT-02572 | Line 758 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-02573 | Line 759 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_progress` |

### `screens/utilities/life_os_dashboard.dart` (32 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02574 | Line 41 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF07080F)` bypassing AppDesignTokens |
| DEFECT-02575 | Line 42 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0E1018)` bypassing AppDesignTokens |
| DEFECT-02576 | Line 43 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pink` |
| DEFECT-02577 | Line 44 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-02578 | Line 45 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-02579 | Line 48 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_breathCtrl` |
| DEFECT-02580 | Line 49 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entryCtrl` |
| DEFECT-02581 | Line 50 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_breathAnim` |
| DEFECT-02582 | Line 51 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entryFade` |
| DEFECT-02583 | Line 52 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entrySlide` |
| DEFECT-02584 | Line 58 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-02585 | Line 270 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5252)` bypassing AppDesignTokens |
| DEFECT-02586 | Line 274 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-02587 | Line 276 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |
| DEFECT-02588 | Line 278 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF607D8B)` bypassing AppDesignTokens |
| DEFECT-02589 | Line 370 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-02590 | Line 402 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ Text(` |
| DEFECT-02591 | Line 529 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ Text(` |
| DEFECT-02592 | Line 815 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02593 | Line 861 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02594 | Line 864 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02595 | Line 869 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02596 | Line 896 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02597 | Line 900 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02598 | Line 907 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02599 | Line 954 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-02600 | Line 957 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `child: const /* TODO(i18n) */ Text(` |
| DEFECT-02601 | Line 959 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-02602 | Line 974 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-02603 | Line 1026 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ Text(` |
| DEFECT-02604 | Line 1089 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-02605 | Line 1090 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_anim` |

### `screens/utilities/life_pattern_analyzer_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02606 | Line 16 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02607 | Line 17 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF08060F)` bypassing AppDesignTokens |
| DEFECT-02608 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_patterns` |
| DEFECT-02609 | Line 352 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0E0A18)` bypassing AppDesignTokens |
| DEFECT-02610 | Line 444 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0E0A18)` bypassing AppDesignTokens |

### `screens/utilities/linux_shell_page.dart` (16 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02611 | Line 27 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE95420)` bypassing AppDesignTokens |
| DEFECT-02612 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF51A2DA)` bypassing AppDesignTokens |
| DEFECT-02613 | Line 43 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF557C94)` bypassing AppDesignTokens |
| DEFECT-02614 | Line 138 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02615 | Line 155 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080B10)` bypassing AppDesignTokens |
| DEFECT-02616 | Line 161 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080B10)` bypassing AppDesignTokens |
| DEFECT-02617 | Line 203 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF101820)` bypassing AppDesignTokens |
| DEFECT-02618 | Line 219 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF65E6A6)` bypassing AppDesignTokens |
| DEFECT-02619 | Line 224 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF65E6A6)` bypassing AppDesignTokens |
| DEFECT-02620 | Line 235 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF65E6A6)` bypassing AppDesignTokens |
| DEFECT-02621 | Line 263 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF65E6A6)` bypassing AppDesignTokens |
| DEFECT-02622 | Line 354 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111720)` bypassing AppDesignTokens |
| DEFECT-02623 | Line 458 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF171D27)` bypassing AppDesignTokens |
| DEFECT-02624 | Line 459 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A3442)` bypassing AppDesignTokens |
| DEFECT-02625 | Line 507 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF242D39)` bypassing AppDesignTokens |
| DEFECT-02626 | Line 558 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF111720)` bypassing AppDesignTokens |

### `screens/utilities/live_screen_intelligence_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02627 | Line 16 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF69FF47)` bypassing AppDesignTokens |
| DEFECT-02628 | Line 17 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF060C06)` bypassing AppDesignTokens |
| DEFECT-02629 | Line 352 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080E08)` bypassing AppDesignTokens |

### `screens/utilities/login_screen.dart` (27 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02630 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_enterCtrl` |
| DEFECT-02631 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-02632 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_floatCtrl` |
| DEFECT-02633 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_heroFade` |
| DEFECT-02634 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulse` |
| DEFECT-02635 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_float` |
| DEFECT-02636 | Line 112 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FirebaseAuthException catch (e) {` |
| DEFECT-02637 | Line 125 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02638 | Line 146 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Reset email sent!' /* TODO(i18n): extract string */,` |
| DEFECT-02639 | Line 153 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FirebaseAuthException catch (e) {` |
| DEFECT-02640 | Line 155 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02641 | Line 211 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x40000000)` bypassing AppDesignTokens |
| DEFECT-02642 | Line 212 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x15000000)` bypassing AppDesignTokens |
| DEFECT-02643 | Line 213 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x8808000F)` bypassing AppDesignTokens |
| DEFECT-02644 | Line 214 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xD908000F)` bypassing AppDesignTokens |
| DEFECT-02645 | Line 239 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-02646 | Line 293 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-02647 | Line 298 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'NEURAL CORE ONLINE' /* TODO(i18n): extract string */,` |
| DEFECT-02648 | Line 324 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6BA8)` bypassing AppDesignTokens |
| DEFECT-02649 | Line 329 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'02' /* TODO(i18n): extract string */,` |
| DEFECT-02650 | Line 342 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'O2-WAIFU' /* TODO(i18n): extract string */,` |
| DEFECT-02651 | Line 450 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0025)` bypassing AppDesignTokens |
| DEFECT-02652 | Line 457 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FF0057)` bypassing AppDesignTokens |
| DEFECT-02653 | Line 458 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x22FF0057)` bypassing AppDesignTokens |
| DEFECT-02654 | Line 459 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x22FF0057)` bypassing AppDesignTokens |
| DEFECT-02655 | Line 570 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Forgot password?' /* TODO(i18n): extract string */,` |
| DEFECT-02656 | Line 631 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${sl<AppConfig>().appVersion} · Zero Two' /* TODO(i18n): extract` |

### `screens/utilities/love_letter_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02657 | Line 176 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6C1B3A)` bypassing AppDesignTokens |
| DEFECT-02658 | Line 272 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6C1B3A)` bypassing AppDesignTokens |

### `screens/utilities/main_debug.dart` (19 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02659 | Line 295 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'DEBUG PANEL' /* TODO(i18n): extract string */,` |
| DEFECT-02660 | Line 307 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'All features — live status & quick tests' /* TODO(i18n): extract` |
| DEFECT-02661 | Line 580 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_selectedImage` risked NullCheckError |
| DEFECT-02662 | Line 619 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `value` risked NullCheckError |
| DEFECT-02663 | Line 766 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02664 | Line 771 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Battery intent error: $e' /* TODO(i18n): extract string */,` |
| DEFECT-02665 | Line 785 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Hello Darling, all systems online!' /* TODO(i18n): extract strin` |
| DEFECT-02666 | Line 804 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'API: $_apiKeyStatus' /* TODO(i18n): extract string */,` |
| DEFECT-02667 | Line 846 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Test notification added!' /* TODO(i18n): extract string */,` |
| DEFECT-02668 | Line 936 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Test notification injected' /* TODO(i18n): extract string */,` |
| DEFECT-02669 | Line 1019 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Dev config reset to defaults' /* TODO(i18n): extract string */,` |
| DEFECT-02670 | Line 1049 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'No local music found on device' /* TODO(i18n): extract string */` |
| DEFECT-02671 | Line 1137 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Sent force-refresh to all Android widgets!' /* TODO(i18n): extra` |
| DEFECT-02672 | Line 1154 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Preferences: $keys total keys stored in memory' /* TODO(i18n): e` |
| DEFECT-02673 | Line 1170 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Quick cleanup complete' /* TODO(i18n): extract string */,` |
| DEFECT-02674 | Line 1187 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Deep cleanup complete' /* TODO(i18n): extract string */,` |
| DEFECT-02675 | Line 1395 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'System Monitor' /* TODO(i18n): extract string */,` |
| DEFECT-02676 | Line 1403 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_messages.length} msgs · ${_notifHistory.length} notifs · API:` |
| DEFECT-02677 | Line 1555 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/main_dev_config.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02678 | Line 59 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'DEV CONFIG' /* TODO(i18n): extract string */,` |
| DEFECT-02679 | Line 81 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Edit All Config Fields' /* TODO(i18n): extract string */,` |
| DEFECT-02680 | Line 361 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Runtime Controls' /* TODO(i18n): extract string */,` |
| DEFECT-02681 | Line 369 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Live override values and diagnostics' /* TODO(i18n): extract str` |
| DEFECT-02682 | Line 474 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A2E)` bypassing AppDesignTokens |
| DEFECT-02683 | Line 491 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Runtime Config' /* TODO(i18n): extract string */,` |
| DEFECT-02684 | Line 573 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Reset All' /* TODO(i18n): extract string */,` |
| DEFECT-02685 | Line 613 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Apply Changes' /* TODO(i18n): extract string */,` |

### `screens/utilities/main_drawer.dart` (20 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02686 | Line 61 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02687 | Line 217 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'$badgeCount' /* TODO(i18n): extract string */,` |
| DEFECT-02688 | Line 565 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'See All Features' /* TODO(i18n): extract string */,` |
| DEFECT-02689 | Line 785 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'SYSTEM ONLINE' /* TODO(i18n): extract string */,` |
| DEFECT-02690 | Line 822 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF2D55)` bypassing AppDesignTokens |
| DEFECT-02691 | Line 923 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${(srv.levelProgress * 100).toInt()}%' /* TODO(i18n): extract st` |
| DEFECT-02692 | Line 995 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${srv.points} / $maxPts XP TO NEXT LEVEL' /* TODO(i18n): extract` |
| DEFECT-02693 | Line 1086 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'O2-WAIFU' /* TODO(i18n): extract string */,` |
| DEFECT-02694 | Line 1096 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Neural Companion' /* TODO(i18n): extract string */,` |
| DEFECT-02695 | Line 1203 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'LITE' /* TODO(i18n): extract string */,` |
| DEFECT-02696 | Line 1455 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-02697 | Line 1456 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideAnimation` |
| DEFECT-02698 | Line 1457 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnimation` |
| DEFECT-02699 | Line 1522 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glow` |
| DEFECT-02700 | Line 1593 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'CORE ONLINE' /* TODO(i18n): extract string */,` |
| DEFECT-02701 | Line 1602 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${WaifuProfiles.current.aiLabel}  002' /* TODO(i18n): extract st` |
| DEFECT-02702 | Line 1613 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'❤️ MY DARLING' /* TODO(i18n): extract string */,` |
| DEFECT-02703 | Line 1641 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-02704 | Line 1642 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_anim` |
| DEFECT-02705 | Line 1688 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |

### `screens/utilities/main_features.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02706 | Line 25 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02707 | Line 59 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02708 | Line 95 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/main_notifications.dart` (35 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02709 | Line 69 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-02710 | Line 71 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Clear Notifications?' /* TODO(i18n): extract string */,` |
| DEFECT-02711 | Line 75 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'This will clear all notification history.' /* TODO(i18n): extrac` |
| DEFECT-02712 | Line 82 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Cancel' /* TODO(i18n): extract string */,` |
| DEFECT-02713 | Line 89 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Clear' /* TODO(i18n): extract string */,` |
| DEFECT-02714 | Line 149 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xC9090711)` bypassing AppDesignTokens |
| DEFECT-02715 | Line 150 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xA60C0814)` bypassing AppDesignTokens |
| DEFECT-02716 | Line 151 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xF20A0710)` bypassing AppDesignTokens |
| DEFECT-02717 | Line 226 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${WaifuProfiles.current.name} Episodes' /* TODO(i18n): extract s` |
| DEFECT-02718 | Line 285 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02719 | Line 387 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02720 | Line 430 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xD916111F)` bypassing AppDesignTokens |
| DEFECT-02721 | Line 582 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x99100914)` bypassing AppDesignTokens |
| DEFECT-02722 | Line 583 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x22100914)` bypassing AppDesignTokens |
| DEFECT-02723 | Line 584 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xBB100914)` bypassing AppDesignTokens |
| DEFECT-02724 | Line 1089 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02725 | Line 1301 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02726 | Line 1402 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-02727 | Line 1406 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-02728 | Line 1409 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-02729 | Line 1466 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${WaifuProfiles.current.aiLabel} EPISODES' /* TODO(i18n): extrac` |
| DEFECT-02730 | Line 1476 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_episodes.length} videos' /* TODO(i18n): extract string */,` |
| DEFECT-02731 | Line 1528 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_error` risked NullCheckError |
| DEFECT-02732 | Line 1708 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'-${_fmtTime(duration - position)}  / ${_fmtTime(duration)}' /* T` |
| DEFECT-02733 | Line 1799 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Cloud: ${widget.cloudName} | Source: $_sourceLabel' /* TODO(i18n` |
| DEFECT-02734 | Line 1991 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-02735 | Line 2098 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-02736 | Line 2099 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-02737 | Line 2100 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-02738 | Line 2101 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-02739 | Line 2247 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-02740 | Line 2248 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-02741 | Line 2438 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_error` risked NullCheckError |
| DEFECT-02742 | Line 2606 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_playbackSpeed}x' /* TODO(i18n): extract string */,` |
| DEFECT-02743 | Line 2616 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_fmtTime(position)} / ${_fmtTime(duration)}' /* TODO(i18n): ex` |

### `screens/utilities/main_settings.dart` (163 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02744 | Line 451 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'SETTINGS' /* TODO(i18n): extract string */,` |
| DEFECT-02745 | Line 463 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Control your waifu experience' /* TODO(i18n): extract string */,` |
| DEFECT-02746 | Line 498 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'BEAST' /* TODO(i18n): extract string */,` |
| DEFECT-02747 | Line 577 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Assistant Controls' /* TODO(i18n): extract string */,` |
| DEFECT-02748 | Line 586 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Voice, automation, persona, and background behavior in one place` |
| DEFECT-02749 | Line 670 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Idle (In-app): ${_formatCheckInDuration(_idleDurationSeconds)}' ` |
| DEFECT-02750 | Line 683 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Timer' /* TODO(i18n): extract string */,` |
| DEFECT-02751 | Line 723 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Check-in Mode' /* TODO(i18n): extract string */,` |
| DEFECT-02752 | Line 758 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Manual' /* TODO(i18n): extract string */,` |
| DEFECT-02753 | Line 778 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Random' /* TODO(i18n): extract string */,` |
| DEFECT-02754 | Line 804 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Check-in (Background): ${_formatCheckInDuration(_proactiveInterv` |
| DEFECT-02755 | Line 817 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Manual interval' /* TODO(i18n): extract string */,` |
| DEFECT-02756 | Line 841 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Random pool: ${_proactiveRandomIntervalOptionsSeconds.map(_forma` |
| DEFECT-02757 | Line 851 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${WaifuProfiles.current.name} picks a different delay every cycl` |
| DEFECT-02758 | Line 905 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Grant Full Access' /* TODO(i18n): extract string */,` |
| DEFECT-02759 | Line 913 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Required for reliable background wake + popup mic' /* TODO(i18n)` |
| DEFECT-02760 | Line 929 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Grant' /* TODO(i18n): extract string */,` |
| DEFECT-02761 | Line 976 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'STT Provider' /* TODO(i18n): extract string */,` |
| DEFECT-02762 | Line 1011 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Groq Whisper' /* TODO(i18n): extract string */,` |
| DEFECT-02763 | Line 1027 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Gladia Streaming' /* TODO(i18n): extract string */,` |
| DEFECT-02764 | Line 1083 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'TTS Playback Speed' /* TODO(i18n): extract string */,` |
| DEFECT-02765 | Line 1095 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_ttsSpeed.toStringAsFixed(1)}x' /* TODO(i18n): extract string ` |
| DEFECT-02766 | Line 1157 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Voice Model' /* TODO(i18n): extract string */,` |
| DEFECT-02767 | Line 1185 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'🎙 English' /* TODO(i18n): extract string */,` |
| DEFECT-02768 | Line 1218 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'🌙 Arabic' /* TODO(i18n): extract string */,` |
| DEFECT-02769 | Line 1274 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Go to chat and say " /* TODO(i18n): extract string */Good mornin` |
| DEFECT-02770 | Line 1292 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Go to chat and say " /* TODO(i18n): extract string */Good night"` |
| DEFECT-02771 | Line 1309 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Say " /* TODO(i18n): extract string */Wake me up at [time]" in c` |
| DEFECT-02772 | Line 1374 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Manage AI Companion' /* TODO(i18n): extract string */,` |
| DEFECT-02773 | Line 1382 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Currently: $_selectedPersona' /* TODO(i18n): extract string */,` |
| DEFECT-02774 | Line 1441 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Affection Status' /* TODO(i18n): extract string */,` |
| DEFECT-02775 | Line 1450 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${svc.points} pts' /* TODO(i18n): extract string */,` |
| DEFECT-02776 | Line 1461 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Your relationship: ${svc.levelName}' /* TODO(i18n): extract stri` |
| DEFECT-02777 | Line 1481 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Earn points by chatting, completing quests, and daily routines. ` |
| DEFECT-02778 | Line 1547 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Saved Facts' /* TODO(i18n): extract string */,` |
| DEFECT-02779 | Line 1577 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Clear Memory?' /* TODO(i18n): extract string */,` |
| DEFECT-02780 | Line 1581 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'This will erase all AI memory facts. She won\' /* TODO(i18n): ex` |
| DEFECT-02781 | Line 1593 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Cancel' /* TODO(i18n): extract string */,` |
| DEFECT-02782 | Line 1605 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Clear' /* TODO(i18n): extract string */,` |
| DEFECT-02783 | Line 1623 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Memory cleared' /* TODO(i18n): extract string */,` |
| DEFECT-02784 | Line 1631 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Clear' /* TODO(i18n): extract string */,` |
| DEFECT-02785 | Line 1679 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Delete All Chat' /* TODO(i18n): extract string */,` |
| DEFECT-02786 | Line 1689 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Clears conversation history' /* TODO(i18n): extract string */,` |
| DEFECT-02787 | Line 1731 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Clear Notification History' /* TODO(i18n): extract string */,` |
| DEFECT-02788 | Line 1741 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_notifHistory.length} notifications stored' /* TODO(i18n): ext` |
| DEFECT-02789 | Line 1846 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Wallpaper Brightness' /* TODO(i18n): extract string */,` |
| DEFECT-02790 | Line 1858 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${(_wallpaperBrightness * 100).toStringAsFixed(0)}%' /* TODO(i18` |
| DEFECT-02791 | Line 1923 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Response Length' /* TODO(i18n): extract string */,` |
| DEFECT-02792 | Line 2027 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Chat Text Size' /* TODO(i18n): extract string */,` |
| DEFECT-02793 | Line 2039 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_chatFontSize.toStringAsFixed(0)}px' /* TODO(i18n): extract st` |
| DEFECT-02794 | Line 2220 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Testing $_voiceModel voice...' /* TODO(i18n): extract string */,` |
| DEFECT-02795 | Line 2323 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Widgets Guide' /* TODO(i18n): extract string */,` |
| DEFECT-02796 | Line 2339 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'1. Long-press an empty area on your home screen.\n' /* TODO(i18n` |
| DEFECT-02797 | Line 2352 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Available widgets:\n' /* TODO(i18n): extract string */` |
| DEFECT-02798 | Line 2373 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Got it' /* TODO(i18n): extract string */,` |
| DEFECT-02799 | Line 2412 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Your 5 Widgets' /* TODO(i18n): extract string */,` |
| DEFECT-02800 | Line 2474 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'— ${item.$2}' /* TODO(i18n): extract string */,` |
| DEFECT-02801 | Line 2489 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'To add: long-press your home screen → Widgets → Anime Waifu' /* ` |
| DEFECT-02802 | Line 2567 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'" /* TODO(i18n): extract string */My darling, I\'ll fight, creat` |
| DEFECT-02803 | Line 2629 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'✅ All 5 widgets refreshed!' /* TODO(i18n): extract string */,` |
| DEFECT-02804 | Line 2670 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Debug actions are for troubleshooting only. Do not use in produc` |
| DEFECT-02805 | Line 2758 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Sign Out' /* TODO(i18n): extract string */,` |
| DEFECT-02806 | Line 2765 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Are you sure you want to sign out?\nYour data is safely stored i` |
| DEFECT-02807 | Line 2775 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Cancel' /* TODO(i18n): extract string */,` |
| DEFECT-02808 | Line 2786 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Sign Out' /* TODO(i18n): extract string */,` |
| DEFECT-02809 | Line 2799 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02810 | Line 2814 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02811 | Line 2852 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Sign Out' /* TODO(i18n): extract string */,` |
| DEFECT-02812 | Line 2882 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Dashboard' /* TODO(i18n): extract string */,` |
| DEFECT-02813 | Line 2886 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Call Monitor, Auto-Answer & live status in one place' /* TODO(i1` |
| DEFECT-02814 | Line 2933 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Permissions required' /* TODO(i18n): extract string */,` |
| DEFECT-02815 | Line 2936 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Call Monitor needs " /* TODO(i18n): extract string */Phone & cal` |
| DEFECT-02816 | Line 2945 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Later' /* TODO(i18n): extract string */,` |
| DEFECT-02817 | Line 2952 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Notification Access' /* TODO(i18n): extract string */,` |
| DEFECT-02818 | Line 2959 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'App Settings' /* TODO(i18n): extract string */,` |
| DEFECT-02819 | Line 2983 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Message Style' /* TODO(i18n): extract string */,` |
| DEFECT-02820 | Line 3010 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Send Delay' /* TODO(i18n): extract string */,` |
| DEFECT-02821 | Line 3187 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'✅ Test notification sent!' /* TODO(i18n): extract string */,` |
| DEFECT-02822 | Line 3193 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02823 | Line 3198 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Notification error: $e' /* TODO(i18n): extract string */,` |
| DEFECT-02824 | Line 3222 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'✅ Optimization complete: cache cleaned + scheduler healed' /* TO` |
| DEFECT-02825 | Line 3227 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02826 | Line 3232 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Optimization failed: $e' /* TODO(i18n): extract string */,` |
| DEFECT-02827 | Line 3496 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'SYSTEM CONTROL' /* TODO(i18n): extract string */,` |
| DEFECT-02828 | Line 3507 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Control Panel' /* TODO(i18n): extract string */,` |
| DEFECT-02829 | Line 3516 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Wake, background assist, persona behavior, and visual tuning.' /` |
| DEFECT-02830 | Line 3660 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Background Scheduler Health' /* TODO(i18n): extract string */,` |
| DEFECT-02831 | Line 3682 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Refresh' /* TODO(i18n): extract string */,` |
| DEFECT-02832 | Line 3694 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Health score: $health/100' /* TODO(i18n): extract string */,` |
| DEFECT-02833 | Line 3702 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Last run: $lastRun' /* TODO(i18n): extract string */,` |
| DEFECT-02834 | Line 3706 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Last success: $lastSuccess' /* TODO(i18n): extract string */,` |
| DEFECT-02835 | Line 3711 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Self-heals: ${_sp.backgroundHealCount} (last: $lastHeal)' /* TOD` |
| DEFECT-02836 | Line 3719 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Last message: ${msg.length > 70 ? ' /* TODO(i18n): extract strin` |
| DEFECT-02837 | Line 3724 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Last error: ${lastError.length > 80 ? ' /* TODO(i18n): extract s` |
| DEFECT-02838 | Line 3766 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Outfit Changer' /* TODO(i18n): extract string */,` |
| DEFECT-02839 | Line 3788 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Custom Active' /* TODO(i18n): extract string */,` |
| DEFECT-02840 | Line 3801 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Changes the waifu image in chat header & launcher companion. Pic` |
| DEFECT-02841 | Line 3845 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Add' /* TODO(i18n): extract string */,` |
| DEFECT-02842 | Line 3853 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'System' /* TODO(i18n): extract string */,` |
| DEFECT-02843 | Line 3912 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'FILE' /* TODO(i18n): extract string */,` |
| DEFECT-02844 | Line 4018 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Long-press a FILE outfit to remove it. ${customOutfits.length} c` |
| DEFECT-02845 | Line 4057 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-02846 | Line 4059 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Clear custom outfits?' /* TODO(i18n): extract string */,` |
| DEFECT-02847 | Line 4067 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Remove all ${customOutfits.length} saved FILE outfits from this ` |
| DEFECT-02848 | Line 4077 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Keep' /* TODO(i18n): extract string */,` |
| DEFECT-02849 | Line 4089 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Clear All' /* TODO(i18n): extract string */,` |
| DEFECT-02850 | Line 4123 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-02851 | Line 4140 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Add Outfit from System' /* TODO(i18n): extract string */,` |
| DEFECT-02852 | Line 4149 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Choose an image from your phone storage. It will appear as a FIL` |
| DEFECT-02853 | Line 4188 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Tip: Use Files to pick from Downloads, Telegram, WhatsApp, etc.'` |
| DEFECT-02854 | Line 4250 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-02855 | Line 4310 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'FILE outfit • Tap Use to apply' /* TODO(i18n): extract string */` |
| DEFECT-02856 | Line 4339 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Remove' /* TODO(i18n): extract string */,` |
| DEFECT-02857 | Line 4363 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Use' /* TODO(i18n): extract string */,` |
| DEFECT-02858 | Line 4444 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Custom Rules' /* TODO(i18n): extract string */,` |
| DEFECT-02859 | Line 4464 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Edit' /* TODO(i18n): extract string */,` |
| DEFECT-02860 | Line 4516 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Full Prompt Override' /* TODO(i18n): extract string */,` |
| DEFECT-02861 | Line 4524 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Replaces the entire waifu system prompt' /* TODO(i18n): extract ` |
| DEFECT-02862 | Line 4546 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Edit' /* TODO(i18n): extract string */,` |
| DEFECT-02863 | Line 4578 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Clear & Use Default' /* TODO(i18n): extract string */,` |
| DEFECT-02864 | Line 4616 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Custom Backgrounds' /* TODO(i18n): extract string */,` |
| DEFECT-02865 | Line 4624 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Add your own images for WaifuBackground' /* TODO(i18n): extract ` |
| DEFECT-02866 | Line 4657 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'No custom backgrounds yet. Add paths to your own images.' /* TOD` |
| DEFECT-02867 | Line 4684 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Use Custom' /* TODO(i18n): extract string */,` |
| DEFECT-02868 | Line 4777 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Weather Settings' /* TODO(i18n): extract string */,` |
| DEFECT-02869 | Line 4785 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Powered by wttr.in (free, no key needed) & OpenWeatherMap' /* TO` |
| DEFECT-02870 | Line 4815 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Default City' /* TODO(i18n): extract string */,` |
| DEFECT-02871 | Line 4858 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Unit' /* TODO(i18n): extract string */,` |
| DEFECT-02872 | Line 4872 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: Text('°C' /* TODO(i18n): extract string */),` |
| DEFECT-02873 | Line 4876 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: Text('°F' /* TODO(i18n): extract string */),` |
| DEFECT-02874 | Line 4895 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'City in settings is used when GPS is OFF. ' /* TODO(i18n): extra` |
| DEFECT-02875 | Line 4948 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Toggle Widgets' /* TODO(i18n): extract string */,` |
| DEFECT-02876 | Line 4956 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Show/hide launcher widgets' /* TODO(i18n): extract string */,` |
| DEFECT-02877 | Line 5164 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Local Backup' /* TODO(i18n): extract string */,` |
| DEFECT-02878 | Line 5176 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Export/import all settings as a JSON file.' /* TODO(i18n): extra` |
| DEFECT-02879 | Line 5245 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02880 | Line 5249 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `content: Text('Export failed: $e' /* TODO(i18n): extract string *` |
| DEFECT-02881 | Line 5271 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Settings restored successfully' /* TODO(i18n): extract string */` |
| DEFECT-02882 | Line 5277 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02883 | Line 5281 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `content: Text('Import failed: $e' /* TODO(i18n): extract string *` |
| DEFECT-02884 | Line 5299 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Saved to ${file.path}' /* TODO(i18n): extract string */,` |
| DEFECT-02885 | Line 5307 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02886 | Line 5311 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `content: Text('Save failed: $e' /* TODO(i18n): extract string */)` |
| DEFECT-02887 | Line 5336 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'App Appearance' /* TODO(i18n): extract string */,` |
| DEFECT-02888 | Line 5464 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Auto Dark Mode' /* TODO(i18n): extract string */,` |
| DEFECT-02889 | Line 5478 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Schedule dark theme at night' /* TODO(i18n): extract string */,` |
| DEFECT-02890 | Line 5559 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${currentHour.toString().padLeft(2, ' /* TODO(i18n): extract str` |
| DEFECT-02891 | Line 5581 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Add Background Image' /* TODO(i18n): extract string */,` |
| DEFECT-02892 | Line 5592 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Enter asset path (e.g. assets/img/my_image.jpg)\nor pick from ga` |
| DEFECT-02893 | Line 5620 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Cancel' /* TODO(i18n): extract string */,` |
| DEFECT-02894 | Line 5635 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text('Add' /* TODO(i18n): extract string */),` |
| DEFECT-02895 | Line 5690 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Cancel' /* TODO(i18n): extract string */,` |
| DEFECT-02896 | Line 5701 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Save to Cloud' /* TODO(i18n): extract string */,` |
| DEFECT-02897 | Line 5852 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Permissions required' /* TODO(i18n): extract string */,` |
| DEFECT-02898 | Line 5855 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Call Monitor needs " /* TODO(i18n): extract string */Phone & cal` |
| DEFECT-02899 | Line 5862 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `child: const Text('Later' /* TODO(i18n): extract string */),` |
| DEFECT-02900 | Line 5868 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Notification Access' /* TODO(i18n): extract string */,` |
| DEFECT-02901 | Line 5875 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'App Settings' /* TODO(i18n): extract string */,` |
| DEFECT-02902 | Line 5909 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Enter a phone number first' /* TODO(i18n): extract string */,` |
| DEFECT-02903 | Line 5943 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Enter a phone number first' /* TODO(i18n): extract string */,` |
| DEFECT-02904 | Line 5984 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'TEST & PERMISSIONS' /* TODO(i18n): extract string */,` |
| DEFECT-02905 | Line 6120 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Cloud Sync (Active)' /* TODO(i18n): extract string */,` |
| DEFECT-02906 | Line 6132 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Your chats and memories are automatically synced to Firebase Clo` |

### `screens/utilities/main_themes.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02907 | Line 216 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `data` risked NullCheckError |
| DEFECT-02908 | Line 357 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF12121A)` bypassing AppDesignTokens |

### `screens/utilities/mal_sync_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02909 | Line 168 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF87A8FF)` bypassing AppDesignTokens |
| DEFECT-02910 | Line 229 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2E51A2)` bypassing AppDesignTokens |
| DEFECT-02911 | Line 235 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF87A8FF)` bypassing AppDesignTokens |
| DEFECT-02912 | Line 284 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF87A8FF)` bypassing AppDesignTokens |
| DEFECT-02913 | Line 344 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF87A8FF)` bypassing AppDesignTokens |
| DEFECT-02914 | Line 368 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2E51A2)` bypassing AppDesignTokens |

### `screens/utilities/memory_capsule_page.dart` (21 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02915 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entranceCtrl` |
| DEFECT-02916 | Line 98 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02917 | Line 176 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02918 | Line 200 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02919 | Line 217 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02920 | Line 222 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02921 | Line 275 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02922 | Line 322 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02923 | Line 328 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02924 | Line 345 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02925 | Line 391 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02926 | Line 448 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-02927 | Line 470 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02928 | Line 623 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-02929 | Line 657 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02930 | Line 663 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02931 | Line 676 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02932 | Line 677 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE040FB)` bypassing AppDesignTokens |
| DEFECT-02933 | Line 681 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02934 | Line 705 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-02935 | Line 715 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |

### `screens/utilities/memory_explorer_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02936 | Line 94 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on Exception catch (e) {` |
| DEFECT-02937 | Line 502 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_valueCtrl` |
| DEFECT-02938 | Line 523 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF252633)` bypassing AppDesignTokens |

### `screens/utilities/mood_wallpaper_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02939 | Line 14 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-02940 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particleCtrl` |

### `screens/utilities/movie_recommender_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02941 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-02942 | Line 117 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF070A14)` bypassing AppDesignTokens |

### `screens/utilities/multi_agent_brain_page.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02943 | Line 13 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-02944 | Line 14 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF060A0C)` bypassing AppDesignTokens |
| DEFECT-02945 | Line 176 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0C1014)` bypassing AppDesignTokens |
| DEFECT-02946 | Line 379 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0C1014)` bypassing AppDesignTokens |

### `screens/utilities/multiple_personas_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02947 | Line 60 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1744)` bypassing AppDesignTokens |
| DEFECT-02948 | Line 61 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7DD8FF)` bypassing AppDesignTokens |
| DEFECT-02949 | Line 62 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-02950 | Line 63 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6D00)` bypassing AppDesignTokens |
| DEFECT-02951 | Line 125 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `screens/utilities/music_player_page.dart` (10 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02952 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_rotateCtrl` |
| DEFECT-02953 | Line 107 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1a0038)` bypassing AppDesignTokens |
| DEFECT-02954 | Line 108 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A0F)` bypassing AppDesignTokens |
| DEFECT-02955 | Line 109 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF001a30)` bypassing AppDesignTokens |
| DEFECT-02956 | Line 416 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3498DB)` bypassing AppDesignTokens |
| DEFECT-02957 | Line 620 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3498DB)` bypassing AppDesignTokens |
| DEFECT-02958 | Line 621 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1abc9c)` bypassing AppDesignTokens |
| DEFECT-02959 | Line 815 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_openFolderSongs` risked NullCheckError |
| DEFECT-02960 | Line 897 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D1B69)` bypassing AppDesignTokens |
| DEFECT-02961 | Line 941 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D1B69)` bypassing AppDesignTokens |

### `screens/utilities/notes_pad_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02962 | Line 76 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02963 | Line 284 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'NOTES' /* TODO(i18n): extract string */,` |
| DEFECT-02964 | Line 304 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Note' /* TODO(i18n): extract string */,` |
| DEFECT-02965 | Line 347 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'📝' /* TODO(i18n): extract string */,` |
| DEFECT-02966 | Line 386 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Copied!' /* TODO(i18n): extract string */,` |
| DEFECT-02967 | Line 436 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${months[n.date.month - 1]} ${n.date.day}' /* TODO(i18n): extrac` |

### `screens/utilities/notifications_settings_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02968 | Line 41 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_items` |
| DEFECT-02969 | Line 145 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02970 | Line 177 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (error) {` |
| DEFECT-02971 | Line 275 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'NOTIFICATIONS' /* TODO(i18n): extract string */,` |
| DEFECT-02972 | Line 286 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Control your message stream' /* TODO(i18n): extract string */,` |
| DEFECT-02973 | Line 320 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Save' /* TODO(i18n): extract string */,` |
| DEFECT-02974 | Line 340 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Notification mission control' /* TODO(i18n): extract string */,` |
| DEFECT-02975 | Line 349 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'$_enabledCount of ${_items.length} channels enabled' /* TODO(i18` |
| DEFECT-02976 | Line 358 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Choose which signals matter so the app feels thoughtful instead ` |
| DEFECT-02977 | Line 382 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'$_enabledCount' /* TODO(i18n): extract string */,` |
| DEFECT-02978 | Line 390 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Live' /* TODO(i18n): extract string */,` |
| DEFECT-02979 | Line 453 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'NOTIFICATION CHANNELS' /* TODO(i18n): extract string */,` |
| DEFECT-02980 | Line 467 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Notifications sync through Firebase, but your phone still needs ` |

### `screens/utilities/onboarding_copy.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02981 | Line 43 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `screens/utilities/onboarding_flow.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02982 | Line 119 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A12)` bypassing AppDesignTokens |
| DEFECT-02983 | Line 120 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-02984 | Line 143 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-02985 | Line 1314 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-02986 | Line 1323 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |
| DEFECT-02987 | Line 1332 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-02988 | Line 1341 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-02989 | Line 1350 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-02990 | Line 1359 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |

### `screens/utilities/package_tracker_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02991 | Line 61 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/parking_spot_saver_page.dart` (22 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-02992 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-02993 | Line 57 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02994 | Line 89 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-02995 | Line 114 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF12121E)` bypassing AppDesignTokens |
| DEFECT-02996 | Line 117 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'📸 Add Photo?' /* TODO(i18n): extract string */,` |
| DEFECT-02997 | Line 124 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Take a photo of your parking spot for easier finding?' /* TODO(i` |
| DEFECT-02998 | Line 133 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Skip' /* TODO(i18n): extract string */,` |
| DEFECT-02999 | Line 148 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'📸 Photo' /* TODO(i18n): extract string */,` |
| DEFECT-03000 | Line 160 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03001 | Line 168 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentPos` risked NullCheckError |
| DEFECT-03002 | Line 169 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentPos` risked NullCheckError |
| DEFECT-03003 | Line 204 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentPos` risked NullCheckError |
| DEFECT-03004 | Line 205 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_currentPos` risked NullCheckError |
| DEFECT-03005 | Line 278 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'PARKING SAVER' /* TODO(i18n): extract string */,` |
| DEFECT-03006 | Line 313 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'🅿️ ${_spots.length}' /* TODO(i18n): extract string */,` |
| DEFECT-03007 | Line 446 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'🚗' /* TODO(i18n): extract string */,` |
| DEFECT-03008 | Line 451 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'No parking spots saved yet' /* TODO(i18n): extract string */,` |
| DEFECT-03009 | Line 457 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Tap the button above to save your spot!' /* TODO(i18n): extract ` |
| DEFECT-03010 | Line 536 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_timeAgo(spot[' /* TODO(i18n): extract string */time'] as int)` |
| DEFECT-03011 | Line 574 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Navigate' /* TODO(i18n): extract string */,` |
| DEFECT-03012 | Line 602 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'📝 ${spot[' /* TODO(i18n): extract string */note']}',` |
| DEFECT-03013 | Line 626 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${(spot[' /* TODO(i18n): extract string */lat'] as num).toString` |

### `screens/utilities/password_generator_page.dart` (17 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03014 | Line 36 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-03015 | Line 115 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03016 | Line 125 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03017 | Line 245 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'PASSWORD GEN' /* TODO(i18n): extract string */,` |
| DEFECT-03018 | Line 254 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Secure password generator' /* TODO(i18n): extract string */,` |
| DEFECT-03019 | Line 269 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `label: const Text('Clear' /* TODO(i18n): extract string */),` |
| DEFECT-03020 | Line 286 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Security snapshot' /* TODO(i18n): extract string */,` |
| DEFECT-03021 | Line 304 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Your current key is ${_length.round()} characters long and the v` |
| DEFECT-03022 | Line 328 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_length.round()}' /* TODO(i18n): extract string */,` |
| DEFECT-03023 | Line 336 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Chars' /* TODO(i18n): extract string */,` |
| DEFECT-03024 | Line 431 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Copy' /* TODO(i18n): extract string */,` |
| DEFECT-03025 | Line 444 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Regenerate' /* TODO(i18n): extract string */,` |
| DEFECT-03026 | Line 463 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Length' /* TODO(i18n): extract string */,` |
| DEFECT-03027 | Line 470 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_length.round()} chars' /* TODO(i18n): extract string */,` |
| DEFECT-03028 | Line 535 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'RECENT PASSWORDS' /* TODO(i18n): extract string */,` |
| DEFECT-03029 | Line 545 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Tap any row to copy' /* TODO(i18n): extract string */,` |
| DEFECT-03030 | Line 583 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${entry[' /* TODO(i18n): extract string */length']}ch | ${_timeA` |

### `screens/utilities/personality_evolution_v2_page.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03031 | Line 17 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F060C)` bypassing AppDesignTokens |
| DEFECT-03032 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_accent` |
| DEFECT-03033 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_traitColors` |
| DEFECT-03034 | Line 45 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-03035 | Line 46 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |
| DEFECT-03036 | Line 47 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03037 | Line 48 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-03038 | Line 49 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-03039 | Line 441 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF140A10)` bypassing AppDesignTokens |

### `screens/utilities/pinned_messages_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03040 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-03041 | Line 69 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/plugin_system_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03042 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-03043 | Line 146 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03044 | Line 291 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080C14)` bypassing AppDesignTokens |

### `screens/utilities/profile_screen.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03045 | Line 47 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03046 | Line 150 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `user` risked NullCheckError |
| DEFECT-03047 | Line 270 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `user` risked NullCheckError |
| DEFECT-03048 | Line 361 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03049 | Line 379 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/profile_setup_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03050 | Line 889 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dob` risked NullCheckError |

### `screens/utilities/profile_wizard_screen.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03051 | Line 170 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (error) {` |

### `screens/utilities/project_generator_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03052 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-03053 | Line 151 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080C14)` bypassing AppDesignTokens |
| DEFECT-03054 | Line 531 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_generated` risked NullCheckError |
| DEFECT-03055 | Line 537 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_generated` risked NullCheckError |
| DEFECT-03056 | Line 547 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_generated` risked NullCheckError |
| DEFECT-03057 | Line 577 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D1117)` bypassing AppDesignTokens |
| DEFECT-03058 | Line 592 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_generated` risked NullCheckError |
| DEFECT-03059 | Line 602 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_generated` risked NullCheckError |

### `screens/utilities/qr_scanner_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03060 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabCtrl` |
| DEFECT-03061 | Line 62 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03062 | Line 134 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03063 | Line 774 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A16)` bypassing AppDesignTokens |
| DEFECT-03064 | Line 778 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A16)` bypassing AppDesignTokens |

### `screens/utilities/quests_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03065 | Line 14 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabs` |

### `screens/utilities/reality_overlay_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03066 | Line 13 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-03067 | Line 14 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF060A06)` bypassing AppDesignTokens |
| DEFECT-03068 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scanCtrl` |
| DEFECT-03069 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scanAnim` |
| DEFECT-03070 | Line 184 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0F0A)` bypassing AppDesignTokens |
| DEFECT-03071 | Line 199 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1A0A)` bypassing AppDesignTokens |
| DEFECT-03072 | Line 359 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_overlayData` risked NullCheckError |
| DEFECT-03073 | Line 417 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080E08)` bypassing AppDesignTokens |

### `screens/utilities/reward_system_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03074 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_headerController` |
| DEFECT-03075 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_headerAnimation` |

### `screens/utilities/scheduled_messages_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03076 | Line 92 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03077 | Line 122 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A2E)` bypassing AppDesignTokens |
| DEFECT-03078 | Line 159 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `screens/utilities/second_brain_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03079 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |

### `screens/utilities/secret_notes_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03080 | Line 62 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03081 | Line 81 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03082 | Line 105 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `); // TODO(i18n): extract string` |
| DEFECT-03083 | Line 108 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03084 | Line 255 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `); // TODO(i18n): extract string` |

### `screens/utilities/self_improvement_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03085 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animController` |

### `screens/utilities/shared_bucket_list_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03086 | Line 206 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFDB2777)` bypassing AppDesignTokens |

### `screens/utilities/smart_mood_journal_page.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03087 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_entranceCtrl` |
| DEFECT-03088 | Line 170 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-03089 | Line 272 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-03090 | Line 279 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00BCD4)` bypassing AppDesignTokens |
| DEFECT-03091 | Line 286 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-03092 | Line 337 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-03093 | Line 343 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-03094 | Line 354 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-03095 | Line 361 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-03096 | Line 454 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-03097 | Line 459 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-03098 | Line 473 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-03099 | Line 483 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |

### `screens/utilities/smart_scanner_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03100 | Line 104 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/star_map_page.dart` (16 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03101 | Line 123 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-03102 | Line 135 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3498DB)` bypassing AppDesignTokens |
| DEFECT-03103 | Line 147 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-03104 | Line 160 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1ABC9C)` bypassing AppDesignTokens |
| DEFECT-03105 | Line 172 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6C7BFF)` bypassing AppDesignTokens |
| DEFECT-03106 | Line 185 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B6B)` bypassing AppDesignTokens |
| DEFECT-03107 | Line 209 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-03108 | Line 337 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_twinkleCtrl` |
| DEFECT-03109 | Line 338 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgShiftCtrl` |
| DEFECT-03110 | Line 344 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgStars` |
| DEFECT-03111 | Line 393 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03112 | Line 503 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0E3A)` bypassing AppDesignTokens |
| DEFECT-03113 | Line 504 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0820)` bypassing AppDesignTokens |
| DEFECT-03114 | Line 505 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF030510)` bypassing AppDesignTokens |
| DEFECT-03115 | Line 545 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3498DB)` bypassing AppDesignTokens |
| DEFECT-03116 | Line 748 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |

### `screens/utilities/stats_habits_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03117 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tabController` |

### `screens/utilities/tarot_reading_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03118 | Line 157 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_flipController` |

### `screens/utilities/theme_accent_page.dart` (11 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03119 | Line 18 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1744)` bypassing AppDesignTokens |
| DEFECT-03120 | Line 19 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF41)` bypassing AppDesignTokens |
| DEFECT-03121 | Line 20 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-03122 | Line 21 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFAB40)` bypassing AppDesignTokens |
| DEFECT-03123 | Line 22 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEA80FC)` bypassing AppDesignTokens |
| DEFECT-03124 | Line 23 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |
| DEFECT-03125 | Line 24 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-03126 | Line 25 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4FC3F7)` bypassing AppDesignTokens |
| DEFECT-03127 | Line 26 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF39FF14)` bypassing AppDesignTokens |
| DEFECT-03128 | Line 27 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFFFFF)` bypassing AppDesignTokens |
| DEFECT-03129 | Line 290 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |

### `screens/utilities/theme_switcher_page.dart` (17 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03130 | Line 112 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |
| DEFECT-03131 | Line 114 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E5FF)` bypassing AppDesignTokens |
| DEFECT-03132 | Line 116 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF80AB)` bypassing AppDesignTokens |
| DEFECT-03133 | Line 118 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFAB76)` bypassing AppDesignTokens |
| DEFECT-03134 | Line 120 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF69FF47)` bypassing AppDesignTokens |
| DEFECT-03135 | Line 127 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD50000)` bypassing AppDesignTokens |
| DEFECT-03136 | Line 129 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D47A1)` bypassing AppDesignTokens |
| DEFECT-03137 | Line 131 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |
| DEFECT-03138 | Line 133 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-03139 | Line 135 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1B5E20)` bypassing AppDesignTokens |
| DEFECT-03140 | Line 142 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0613)` bypassing AppDesignTokens |
| DEFECT-03141 | Line 144 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF050D1A)` bypassing AppDesignTokens |
| DEFECT-03142 | Line 146 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A14)` bypassing AppDesignTokens |
| DEFECT-03143 | Line 148 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A08)` bypassing AppDesignTokens |
| DEFECT-03144 | Line 150 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000000)` bypassing AppDesignTokens |
| DEFECT-03145 | Line 193 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |
| DEFECT-03146 | Line 392 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |

### `screens/utilities/thought_capture_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03147 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animController` |

### `screens/utilities/thought_to_text_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03148 | Line 15 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB388FF)` bypassing AppDesignTokens |
| DEFECT-03149 | Line 16 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A080F)` bypassing AppDesignTokens |
| DEFECT-03150 | Line 337 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF100D18)` bypassing AppDesignTokens |

### `screens/utilities/videos_page.dart` (12 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03151 | Line 502 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03152 | Line 714 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03153 | Line 815 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-03154 | Line 819 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-03155 | Line 822 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-03156 | Line 1349 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03157 | Line 1456 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-03158 | Line 1457 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-03159 | Line 1458 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-03160 | Line 1459 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-03161 | Line 1605 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |
| DEFECT-03162 | Line 1606 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_controller` risked NullCheckError |

### `screens/utilities/virtual_gift_shop_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03163 | Line 282 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D0B3E)` bypassing AppDesignTokens |

### `screens/utilities/voice_emotion_detector_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03164 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-03165 | Line 151 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03166 | Line 168 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/voice_notes_page.dart` (10 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03167 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_floatCtrl` |
| DEFECT-03168 | Line 70 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03169 | Line 100 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03170 | Line 110 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03171 | Line 235 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFDB2777)` bypassing AppDesignTokens |
| DEFECT-03172 | Line 236 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C3AED)` bypassing AppDesignTokens |
| DEFECT-03173 | Line 311 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B0764)` bypassing AppDesignTokens |
| DEFECT-03174 | Line 312 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF831843)` bypassing AppDesignTokens |
| DEFECT-03175 | Line 313 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF134E4A)` bypassing AppDesignTokens |
| DEFECT-03176 | Line 314 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1E3A5F)` bypassing AppDesignTokens |

### `screens/utilities/waifu_dev_mode_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03177 | Line 120 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03178 | Line 157 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03179 | Line 195 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03180 | Line 257 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1E1E2E)` bypassing AppDesignTokens |
| DEFECT-03181 | Line 318 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A14)` bypassing AppDesignTokens |

### `screens/utilities/waifu_voice_call_screen.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03182 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-03183 | Line 33 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_rippleCtrl` |
| DEFECT-03184 | Line 34 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseAnim` |
| DEFECT-03185 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_rippleAnim` |
| DEFECT-03186 | Line 109 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0028)` bypassing AppDesignTokens |
| DEFECT-03187 | Line 270 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A0040)` bypassing AppDesignTokens |

### `screens/utilities/waifu_xp_level_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03188 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |

### `screens/utilities/workflow_engine_page.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03189 | Line 167 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/utilities/workout_planner_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03190 | Line 76 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03191 | Line 113 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `screens/utilities/year_in_review_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03192 | Line 58 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03193 | Line 82 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03194 | Line 132 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D0B3E)` bypassing AppDesignTokens |
| DEFECT-03195 | Line 133 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A1A3E)` bypassing AppDesignTokens |
| DEFECT-03196 | Line 134 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A16)` bypassing AppDesignTokens |
| DEFECT-03197 | Line 216 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |

### `screens/utilities/zero_two_calendar_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03198 | Line 44 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03199 | Line 1 | CRITICAL | `LEAK_CONTROLLER` | 1 TextEditingController instances in State without dispose() |

### `screens/utilities/zero_two_facts_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03200 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideCtrl` |
| DEFECT-03201 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideAnim` |
| DEFECT-03202 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgCtrl` |
| DEFECT-03203 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgScale` |
| DEFECT-03204 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bgOpacity` |
| DEFECT-03205 | Line 74 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03206 | Line 98 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03207 | Line 148 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF090714)` bypassing AppDesignTokens |

### `screens/wellness/breathing_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03208 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-03209 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_expand` |
| DEFECT-03210 | Line 150 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ Text(` |

### `screens/wellness/calorie_tracker_page.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03211 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_progressCtrl` |
| DEFECT-03212 | Line 174 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ Text(` |
| DEFECT-03213 | Line 272 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03214 | Line 284 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-03215 | Line 444 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ Text(` |

### `screens/wellness/focus_mode_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03216 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_timerController` |
| DEFECT-03217 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseController` |
| DEFECT-03218 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_timerListener` |

### `screens/wellness/focus_timer_page.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03219 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-03220 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ringCtrl` |
| DEFECT-03221 | Line 124 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03222 | Line 133 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-03223 | Line 262 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03224 | Line 341 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-03225 | Line 369 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03226 | Line 373 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `screens/wellness/habit_tracker_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03227 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-03228 | Line 470 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `/* TODO(i18n) */ Text(` |

### `screens/wellness/health_dashboard_page.dart` (14 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03229 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scoreAnimCtrl` |
| DEFECT-03230 | Line 149 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03231 | Line 151 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |
| DEFECT-03232 | Line 265 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-03233 | Line 274 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-03234 | Line 289 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-03235 | Line 291 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2196F3)` bypassing AppDesignTokens |
| DEFECT-03236 | Line 331 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |
| DEFECT-03237 | Line 372 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03238 | Line 381 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03239 | Line 416 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03240 | Line 418 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03241 | Line 520 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03242 | Line 522 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFEB3B)` bypassing AppDesignTokens |

### `screens/wellness/medication_reminder_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03243 | Line 25 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ringCtrl` |
| DEFECT-03244 | Line 66 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `screens/wellness/mood_tracker_page.dart` (18 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03245 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeCtrl` |
| DEFECT-03246 | Line 179 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Deleted " /* TODO(i18n): extract string */${removed['label']}".'` |
| DEFECT-03247 | Line 182 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A2A3A)` bypassing AppDesignTokens |
| DEFECT-03248 | Line 213 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF23232F)` bypassing AppDesignTokens |
| DEFECT-03249 | Line 215 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Edit note — ${entry[' /* TODO(i18n): extract string */label']}',` |
| DEFECT-03250 | Line 237 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `child: const Text('Cancel' /* TODO(i18n): extract string */),` |
| DEFECT-03251 | Line 241 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `child: const Text('Save' /* TODO(i18n): extract string */),` |
| DEFECT-03252 | Line 282 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03253 | Line 337 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'MOOD TRACKER' /* TODO(i18n): extract string */,` |
| DEFECT-03254 | Line 346 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_entries.length} entries synced to your timeline' /* TODO(i18n` |
| DEFECT-03255 | Line 386 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Mood snapshot' /* TODO(i18n): extract string */,` |
| DEFECT-03256 | Line 428 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'${_entries.length}' /* TODO(i18n): extract string */,` |
| DEFECT-03257 | Line 436 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Entries' /* TODO(i18n): extract string */,` |
| DEFECT-03258 | Line 508 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'How are you feeling?' /* TODO(i18n): extract string */,` |
| DEFECT-03259 | Line 654 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Save Mood' /* TODO(i18n): extract string */,` |
| DEFECT-03260 | Line 718 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Load more (${_entries.length - _visibleCount} remaining)' /* TOD` |
| DEFECT-03261 | Line 861 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'Weekly trend' /* TODO(i18n): extract string */,` |
| DEFECT-03262 | Line 893 | HIGH | `I18N_MISSING` | Hardcoded text string needing ARB: `'' /* TODO(i18n): extract string */,` |

### `screens/wellness/pomodoro_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03263 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-03264 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseAnim` |

### `screens/wellness/sleep_story_page.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03265 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_breathCtrl` |
| DEFECT-03266 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_starCtrl` |

### `screens/wellness/study_timer_page.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03267 | Line 37 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ringCtrl` |
| DEFECT-03268 | Line 38 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-03269 | Line 39 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_floatCtrl` |

### `screens/wellness/workout_timer_page.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03270 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-03271 | Line 190 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03272 | Line 228 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03273 | Line 276 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03274 | Line 289 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-03275 | Line 300 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |

### `services/ai/ai_chef_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03276 | Line 185 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on FormatException catch (e) {` |
| DEFECT-03277 | Line 188 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03278 | Line 216 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03279 | Line 507 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03280 | Line 558 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03281 | Line 588 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/ai/content_safety_filter.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03282 | Line 173 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/ai/graceful_degradation_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03283 | Line 83 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_offlineResponses` risked NullCheckError |
| DEFECT-03284 | Line 84 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_offlineResponses` risked NullCheckError |
| DEFECT-03285 | Line 88 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_offlineResponses` risked NullCheckError |
| DEFECT-03286 | Line 105 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03287 | Line 116 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03288 | Line 130 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai/voice_response_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03289 | Line 36 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03290 | Line 71 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03291 | Line 90 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03292 | Line 99 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03293 | Line 108 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03294 | Line 153 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/advanced_personalization_engine.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03295 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-03296 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_profile` |
| DEFECT-03297 | Line 289 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03298 | Line 315 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/ai_content_service.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03299 | Line 60 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03300 | Line 74 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03301 | Line 94 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03302 | Line 212 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03303 | Line 230 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03304 | Line 248 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03305 | Line 356 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/ai_copilot_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03306 | Line 39 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-03307 | Line 740 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/alter_ego_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03308 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ready` |

### `services/ai_personalization/assistant_mode_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03309 | Line 13 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |

### `services/ai_personalization/context_awareness_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03310 | Line 30 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/emotional_ai_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03311 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-03312 | Line 586 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/emotional_memory_service.dart` (12 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03313 | Line 55 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03314 | Line 65 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03315 | Line 75 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03316 | Line 85 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03317 | Line 106 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03318 | Line 121 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03319 | Line 144 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03320 | Line 241 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_pruneCompleter` risked NullCheckError |
| DEFECT-03321 | Line 255 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_pruneCompleter` risked NullCheckError |
| DEFECT-03322 | Line 265 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_pruneCompleter` risked NullCheckError |
| DEFECT-03323 | Line 266 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03324 | Line 269 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_pruneCompleter` risked NullCheckError |

### `services/ai_personalization/emotional_moment_engine.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03325 | Line 194 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastUserReply` risked NullCheckError |
| DEFECT-03326 | Line 227 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastUserReply` risked NullCheckError |

### `services/ai_personalization/enhanced_dream_journal_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03327 | Line 311 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03328 | Line 360 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03329 | Line 379 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/multi_agent_brain.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03330 | Line 111 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03331 | Line 200 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03332 | Line 240 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03333 | Line 276 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/personality_engine.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03334 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ready` |
| DEFECT-03335 | Line 329 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4FA8)` bypassing AppDesignTokens |
| DEFECT-03336 | Line 337 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B35)` bypassing AppDesignTokens |
| DEFECT-03337 | Line 345 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D364)` bypassing AppDesignTokens |
| DEFECT-03338 | Line 353 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-03339 | Line 361 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBB52FF)` bypassing AppDesignTokens |

### `services/ai_personalization/personality_evolution_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03340 | Line 43 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03341 | Line 355 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03342 | Line 404 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/relationship_heatmap_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03343 | Line 481 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03344 | Line 506 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/self_reflection_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03345 | Line 36 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ai_personalization/voice_clone_training_service.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03346 | Line 241 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03347 | Line 258 | MEDIUM | `CODE_TODO` | Technical debt marker: `/// TODO(#180): the default [SimulatedVoiceCloneBackend] has no p` |
| DEFECT-03348 | Line 304 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03349 | Line 317 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03350 | Line 339 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `profile` risked NullCheckError |
| DEFECT-03351 | Line 360 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03352 | Line 398 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/analytics_monitoring/advanced_performance_monitoring.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03353 | Line 657 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-03354 | Line 661 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-03355 | Line 728 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-03356 | Line 732 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |

### `services/anime_media/anime_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03357 | Line 130 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/anime_media/cdn_cache_policy.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03358 | Line 156 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/anime_media/episode_alert_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03359 | Line 87 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/anime_media/free_apis_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03360 | Line 58 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03361 | Line 199 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03362 | Line 208 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03363 | Line 275 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on TimeoutException catch (e) {` |
| DEFECT-03364 | Line 281 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03365 | Line 946 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/anime_media/mal_sync_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03366 | Line 90 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/anime_media/manga_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03367 | Line 287 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/anime_media/media_cache_manager.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03368 | Line 89 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03369 | Line 116 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03370 | Line 131 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/anime_media/watch_history_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03371 | Line 60 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/anime_providers/amvstrm_provider.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03372 | Line 42 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03373 | Line 67 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03374 | Line 92 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03375 | Line 122 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03376 | Line 149 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/anime_providers/hanime_provider.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03377 | Line 161 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/anime_providers/hentai_heaven_provider.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03378 | Line 64 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03379 | Line 116 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03380 | Line 166 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/anime_providers/hianime_provider.dart` (10 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03381 | Line 40 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03382 | Line 61 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03383 | Line 82 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03384 | Line 106 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03385 | Line 136 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03386 | Line 176 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03387 | Line 210 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03388 | Line 290 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03389 | Line 300 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03390 | Line 374 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ar/ar_compatibility_checker.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03391 | Line 62 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_cached` risked NullCheckError |

### `services/ar/model_cache_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03392 | Line 42 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_cacheDir` risked NullCheckError |

### `services/audio_voice/audio_fallback_manager.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03393 | Line 50 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03394 | Line 61 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/audio_voice/gladia_stt_service.dart` (12 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03395 | Line 99 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_ws` risked NullCheckError |
| DEFECT-03396 | Line 128 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_ws` risked NullCheckError |
| DEFECT-03397 | Line 167 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03398 | Line 225 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03399 | Line 267 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03400 | Line 319 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03401 | Line 335 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03402 | Line 343 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03403 | Line 362 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03404 | Line 390 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03405 | Line 398 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03406 | Line 429 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/audio_voice/music_player_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03407 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9B59B6)` bypassing AppDesignTokens |

### `services/audio_voice/music_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03408 | Line 21 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03409 | Line 30 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e2) {` |

### `services/audio_voice/tts_audio_cache.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03410 | Line 102 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03411 | Line 133 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03412 | Line 153 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03413 | Line 165 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03414 | Line 181 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03415 | Line 202 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/audio_voice/voice_emotion_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03416 | Line 71 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/backup/encrypted_backup_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03417 | Line 78 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03418 | Line 103 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/battery/battery_simulator_service.dart` (31 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03419 | Line 303 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `extendedLifeHours` risked NullCheckError |
| DEFECT-03420 | Line 304 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `extendedLow` risked NullCheckError |
| DEFECT-03421 | Line 587 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03422 | Line 745 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_coeffsController` risked NullCheckError |
| DEFECT-03423 | Line 759 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03424 | Line 808 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03425 | Line 820 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_cachedCoeffs` risked NullCheckError |
| DEFECT-03426 | Line 855 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03427 | Line 874 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_coeffsController` risked NullCheckError |
| DEFECT-03428 | Line 946 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03429 | Line 958 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03430 | Line 997 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03431 | Line 1005 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03432 | Line 1014 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03433 | Line 1020 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03434 | Line 1026 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03435 | Line 1044 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03436 | Line 1054 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03437 | Line 1088 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03438 | Line 1107 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03439 | Line 1128 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03440 | Line 1142 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03441 | Line 1167 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03442 | Line 1186 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03443 | Line 1269 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on TimeoutException catch (e) {` |
| DEFECT-03444 | Line 1339 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (saveErr) {` |
| DEFECT-03445 | Line 1364 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03446 | Line 1418 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03447 | Line 1450 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_cachedCoeffs` risked NullCheckError |
| DEFECT-03448 | Line 1458 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_cachedCoeffs` risked NullCheckError |
| DEFECT-03449 | Line 1752 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/companion/autonomous_companion_engine.dart` (40 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03450 | Line 36 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03451 | Line 37 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03452 | Line 42 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03453 | Line 45 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03454 | Line 94 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03455 | Line 139 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03456 | Line 160 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03457 | Line 172 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03458 | Line 174 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03459 | Line 176 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03460 | Line 188 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03461 | Line 190 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03462 | Line 192 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03463 | Line 202 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03464 | Line 215 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03465 | Line 225 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03466 | Line 230 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03467 | Line 233 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03468 | Line 240 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03469 | Line 247 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03470 | Line 249 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03471 | Line 251 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03472 | Line 252 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03473 | Line 253 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03474 | Line 256 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03475 | Line 258 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03476 | Line 261 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03477 | Line 263 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03478 | Line 288 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-03479 | Line 288 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-03480 | Line 309 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-03481 | Line 309 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-03482 | Line 313 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03483 | Line 320 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03484 | Line 321 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03485 | Line 330 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03486 | Line 334 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03487 | Line 335 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03488 | Line 336 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activePlan` risked NullCheckError |
| DEFECT-03489 | Line 348 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/companion/pc_bridge_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03490 | Line 61 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03491 | Line 76 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03492 | Line 91 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/creative/art_direction_service.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03493 | Line 158 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03494 | Line 180 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03495 | Line 469 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03496 | Line 506 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03497 | Line 715 | HIGH | `PERF_RAW_PRINT` | Raw stdout print() statement present in production source |

### `services/creative/collaborative_storytelling_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03498 | Line 398 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03499 | Line 429 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/creative/game_master_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03500 | Line 624 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03501 | Line 668 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/database_storage/app_db.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03502 | Line 85 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03503 | Line 96 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03504 | Line 159 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03505 | Line 268 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/database_storage/cache_manager.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03506 | Line 72 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-03507 | Line 76 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |

### `services/database_storage/cloud_settings_sync_service.dart` (18 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03508 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-03509 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_db` |
| DEFECT-03510 | Line 47 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03511 | Line 64 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03512 | Line 76 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03513 | Line 108 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastSyncTime` risked NullCheckError |
| DEFECT-03514 | Line 112 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03515 | Line 141 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastSyncTime` risked NullCheckError |
| DEFECT-03516 | Line 146 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03517 | Line 173 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03518 | Line 195 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (error) {` |
| DEFECT-03519 | Line 210 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03520 | Line 243 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03521 | Line 301 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03522 | Line 317 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03523 | Line 347 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03524 | Line 359 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03525 | Line 374 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/database_storage/firestore_data_migration_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03526 | Line 166 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03527 | Line 176 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/database_storage/firestore_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03528 | Line 221 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03529 | Line 261 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03530 | Line 275 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03531 | Line 408 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_pinLockoutUntil` risked NullCheckError |
| DEFECT-03532 | Line 1007 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03533 | Line 1312 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_pinLockoutUntil` risked NullCheckError |

### `services/database_storage/local_cache_service.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03534 | Line 39 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03535 | Line 42 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03536 | Line 62 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03537 | Line 68 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/database_storage/long_term_memory_db.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03538 | Line 18 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03539 | Line 20 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03540 | Line 44 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03541 | Line 131 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03542 | Line 165 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03543 | Line 186 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03544 | Line 214 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03545 | Line 224 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/database_storage/offline_first_database_service.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03546 | Line 911 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03547 | Line 916 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-03548 | Line 919 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-03549 | Line 987 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03550 | Line 1093 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03551 | Line 1137 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |
| DEFECT-03552 | Line 1161 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_prefs` risked NullCheckError |

### `services/database_storage/user_data_cleanup_service.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03553 | Line 73 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03554 | Line 96 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03555 | Line 118 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03556 | Line 125 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03557 | Line 140 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03558 | Line 156 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03559 | Line 173 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03560 | Line 182 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03561 | Line 198 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/diagnostics/why_engine.dart` (22 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03562 | Line 433 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03563 | Line 448 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03564 | Line 451 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03565 | Line 453 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03566 | Line 454 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03567 | Line 459 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03568 | Line 504 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03569 | Line 508 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on DatabaseException catch (e) {` |
| DEFECT-03570 | Line 515 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (delErr) {` |
| DEFECT-03571 | Line 698 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03572 | Line 704 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03573 | Line 725 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03574 | Line 737 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03575 | Line 751 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03576 | Line 761 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03577 | Line 770 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03578 | Line 781 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03579 | Line 802 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03580 | Line 866 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03581 | Line 953 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03582 | Line 1042 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03583 | Line 1046 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/educational/debate_critical_thinking_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03584 | Line 405 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03585 | Line 442 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/educational/language_learning_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03586 | Line 560 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03587 | Line 598 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/educational/personalized_learning_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03588 | Line 662 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03589 | Line 700 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/educational/skill_gap_analyzer_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03590 | Line 383 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03591 | Line 419 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/email/email_service.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03592 | Line 261 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03593 | Line 273 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03594 | Line 386 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03595 | Line 428 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03596 | Line 460 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/financial/bank_sms_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03597 | Line 113 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/financial/budget_coach_service.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03598 | Line 622 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03599 | Line 640 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03600 | Line 696 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03601 | Line 746 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03602 | Line 792 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/financial/investment_companion_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03603 | Line 359 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `notes` risked NullCheckError |
| DEFECT-03604 | Line 534 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03605 | Line 578 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/financial/salt_edge_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03606 | Line 40 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03607 | Line 73 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03608 | Line 127 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/financial/statement_import_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03609 | Line 38 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03610 | Line 59 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03611 | Line 81 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/financial/upi_payment_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03612 | Line 44 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03613 | Line 54 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03614 | Line 120 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/games_gamification/achievements_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03615 | Line 37 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ready` |
| DEFECT-03616 | Line 197 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/games_gamification/battle_and_raid_system.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03617 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-03618 | Line 40 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/games_gamification/game_sounds_service.dart` (10 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03619 | Line 70 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03620 | Line 331 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03621 | Line 347 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03622 | Line 362 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03623 | Line 372 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03624 | Line 382 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03625 | Line 424 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03626 | Line 439 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03627 | Line 449 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03628 | Line 462 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/games_gamification/guild_management_system.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03629 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-03630 | Line 251 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/games_gamification/mini_game_service.dart` (14 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03631 | Line 32 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03632 | Line 47 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03633 | Line 243 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03634 | Line 246 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03635 | Line 258 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03636 | Line 279 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03637 | Line 284 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03638 | Line 294 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03639 | Line 299 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03640 | Line 308 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03641 | Line 314 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03642 | Line 322 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03643 | Line 323 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |
| DEFECT-03644 | Line 333 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_tttBoard` risked NullCheckError |

### `services/games_gamification/quests_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03645 | Line 128 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/games_gamification/seasonal_events_manager.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03646 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-03647 | Line 306 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/games_gamification/tournament_management_system.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03648 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |

### `services/integrations/ai_receptionist_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03649 | Line 245 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_speakDone` risked NullCheckError |

### `services/integrations/black_box_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03650 | Line 579 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_snapsRef` |

### `services/integrations/discord_integration_manager.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03651 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-03652 | Line 30 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_webhookUrl` risked NullCheckError |
| DEFECT-03653 | Line 46 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03654 | Line 262 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03655 | Line 278 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03656 | Line 348 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03657 | Line 551 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/integrations/friend_social_system_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03658 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-03659 | Line 388 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03660 | Line 412 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/integrations/open_app_service.dart` (29 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03661 | Line 96 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03662 | Line 147 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03663 | Line 195 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03664 | Line 211 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03665 | Line 245 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03666 | Line 277 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03667 | Line 316 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03668 | Line 377 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03669 | Line 437 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03670 | Line 464 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03671 | Line 499 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03672 | Line 543 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03673 | Line 571 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03674 | Line 605 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03675 | Line 629 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03676 | Line 692 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03677 | Line 886 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03678 | Line 926 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03679 | Line 956 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03680 | Line 994 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03681 | Line 1004 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03682 | Line 1102 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03683 | Line 1132 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03684 | Line 1187 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03685 | Line 1246 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03686 | Line 1280 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03687 | Line 1322 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03688 | Line 1393 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03689 | Line 1402 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/launcher/agent_manager.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03690 | Line 56 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/launcher/android_bridge.dart` (53 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03691 | Line 46 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03692 | Line 78 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03693 | Line 97 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03694 | Line 109 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03695 | Line 128 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03696 | Line 138 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03697 | Line 148 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03698 | Line 158 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03699 | Line 168 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03700 | Line 187 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03701 | Line 208 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03702 | Line 222 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03703 | Line 234 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03704 | Line 260 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03705 | Line 280 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03706 | Line 298 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03707 | Line 318 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03708 | Line 338 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03709 | Line 391 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03710 | Line 403 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03711 | Line 431 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03712 | Line 443 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03713 | Line 453 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03714 | Line 464 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03715 | Line 477 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03716 | Line 489 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03717 | Line 501 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03718 | Line 511 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03719 | Line 524 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03720 | Line 536 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03721 | Line 548 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03722 | Line 561 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03723 | Line 579 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03724 | Line 591 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03725 | Line 601 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03726 | Line 611 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03727 | Line 627 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03728 | Line 641 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03729 | Line 658 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03730 | Line 683 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03731 | Line 695 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03732 | Line 707 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03733 | Line 730 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03734 | Line 747 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03735 | Line 759 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03736 | Line 770 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03737 | Line 781 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03738 | Line 791 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03739 | Line 800 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03740 | Line 810 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03741 | Line 829 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03742 | Line 839 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03743 | Line 849 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/launcher/launcher_memory_service.dart` (31 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03744 | Line 154 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03745 | Line 163 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03746 | Line 174 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03747 | Line 182 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03748 | Line 191 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03749 | Line 198 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03750 | Line 208 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03751 | Line 220 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03752 | Line 229 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03753 | Line 244 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03754 | Line 250 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03755 | Line 257 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03756 | Line 275 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03757 | Line 292 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03758 | Line 309 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03759 | Line 318 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03760 | Line 328 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03761 | Line 336 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03762 | Line 365 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03763 | Line 376 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03764 | Line 382 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03765 | Line 387 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03766 | Line 408 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03767 | Line 420 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03768 | Line 425 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03769 | Line 434 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03770 | Line 441 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03771 | Line 451 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03772 | Line 467 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03773 | Line 475 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03774 | Line 484 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |

### `services/launcher/suggestion_engine.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03775 | Line 66 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/launcher_icon_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03776 | Line 23 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03777 | Line 35 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03778 | Line 48 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/manga_providers/comick_provider.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03779 | Line 42 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03780 | Line 71 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03781 | Line 99 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03782 | Line 153 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03783 | Line 190 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03784 | Line 244 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/manga_providers/manga_dex_provider.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03785 | Line 215 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03786 | Line 222 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03787 | Line 250 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03788 | Line 277 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03789 | Line 285 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03790 | Line 307 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03791 | Line 314 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/manga_providers/nhentai_provider.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03792 | Line 48 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03793 | Line 78 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03794 | Line 100 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03795 | Line 127 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03796 | Line 181 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03797 | Line 222 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/memory_context/conversation_bookmarks_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03798 | Line 347 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03799 | Line 372 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/memory_context/conversation_thread_memory.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03800 | Line 38 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/memory_context/emotion_memory_timeline_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03801 | Line 269 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03802 | Line 284 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/memory_context/enhanced_memory_service.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03803 | Line 36 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03804 | Line 57 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03805 | Line 71 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03806 | Line 94 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03807 | Line 105 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03808 | Line 122 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03809 | Line 138 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/memory_context/memory_consolidation_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03810 | Line 64 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/memory_context/memory_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03811 | Line 54 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03812 | Line 66 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03813 | Line 81 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-03814 | Line 81 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-03815 | Line 160 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-03816 | Line 160 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |

### `services/memory_context/memory_timeline_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03817 | Line 77 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03818 | Line 131 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/memory_context/rag_embedding_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03819 | Line 128 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03820 | Line 165 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03821 | Line 202 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03822 | Line 237 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03823 | Line 268 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03824 | Line 279 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/memory_context/semantic_memory_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03825 | Line 427 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03826 | Line 571 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03827 | Line 595 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03828 | Line 645 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03829 | Line 668 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03830 | Line 690 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/memory_context/smart_photo_memory_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03831 | Line 39 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03832 | Line 496 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03833 | Line 516 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/network/internet_doctor_service.dart` (45 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03834 | Line 100 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00E676)` bypassing AppDesignTokens |
| DEFECT-03835 | Line 102 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFAB40)` bypassing AppDesignTokens |
| DEFECT-03836 | Line 104 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5252)` bypassing AppDesignTokens |
| DEFECT-03837 | Line 106 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFFFFF)` bypassing AppDesignTokens |
| DEFECT-03838 | Line 283 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `ssid` risked NullCheckError |
| DEFECT-03839 | Line 770 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03840 | Line 974 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03841 | Line 1014 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03842 | Line 1020 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03843 | Line 1052 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03844 | Line 1135 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on MissingPluginException catch (e) {` |
| DEFECT-03845 | Line 1180 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `ip` risked NullCheckError |
| DEFECT-03846 | Line 1311 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03847 | Line 1414 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on SocketException catch (e) {` |
| DEFECT-03848 | Line 1417 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `osError` risked NullCheckError |
| DEFECT-03849 | Line 1421 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03850 | Line 1443 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03851 | Line 1537 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03852 | Line 1550 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03853 | Line 1643 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on SocketException catch (e) {` |
| DEFECT-03854 | Line 1646 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on HandshakeException catch (e) {` |
| DEFECT-03855 | Line 1648 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on StateError catch (e) {` |
| DEFECT-03856 | Line 1653 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03857 | Line 1679 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on StateError catch (e) {` |
| DEFECT-03858 | Line 1682 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03859 | Line 1842 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03860 | Line 1916 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `pingStats` risked NullCheckError |
| DEFECT-03861 | Line 1921 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `wifiSignal` risked NullCheckError |
| DEFECT-03862 | Line 2072 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on SocketException catch (e) {` |
| DEFECT-03863 | Line 2080 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03864 | Line 2091 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03865 | Line 2113 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03866 | Line 2119 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03867 | Line 2151 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03868 | Line 2157 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03869 | Line 2163 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03870 | Line 2169 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03871 | Line 2175 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03872 | Line 2181 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03873 | Line 2187 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03874 | Line 2248 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |
| DEFECT-03875 | Line 2253 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03876 | Line 2273 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |
| DEFECT-03877 | Line 2275 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03878 | Line 2288 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/notifications/fcm_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03879 | Line 105 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03880 | Line 302 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03881 | Line 456 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/notifications/notification_grouping_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03882 | Line 233 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_plugin` risked NullCheckError |
| DEFECT-03883 | Line 278 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_plugin` risked NullCheckError |

### `services/notifications/notification_policy.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03884 | Line 368 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/notifications_email/waifu_alarm_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03885 | Line 124 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03886 | Line 147 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/productivity/academic_research_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03887 | Line 410 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03888 | Line 449 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/productivity/code_review_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03889 | Line 542 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03890 | Line 570 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/productivity/meeting_intelligence_service.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03891 | Line 148 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `transcript` risked NullCheckError |
| DEFECT-03892 | Line 149 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `transcript` risked NullCheckError |
| DEFECT-03893 | Line 182 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `transcript` risked NullCheckError |
| DEFECT-03894 | Line 212 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `transcript` risked NullCheckError |
| DEFECT-03895 | Line 239 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `transcript` risked NullCheckError |
| DEFECT-03896 | Line 266 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `transcript` risked NullCheckError |
| DEFECT-03897 | Line 301 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `transcript` risked NullCheckError |
| DEFECT-03898 | Line 463 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03899 | Line 495 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/productivity/project_management_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03900 | Line 309 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03901 | Line 345 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/search/life_search_service.dart` (45 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03902 | Line 77 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03903 | Line 88 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03904 | Line 536 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03905 | Line 538 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03906 | Line 585 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03907 | Line 686 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03908 | Line 691 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03909 | Line 721 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03910 | Line 734 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03911 | Line 765 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03912 | Line 853 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03913 | Line 884 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03914 | Line 894 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03915 | Line 903 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03916 | Line 915 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03917 | Line 977 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03918 | Line 1194 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03919 | Line 1245 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03920 | Line 1282 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03921 | Line 1357 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03922 | Line 1402 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03923 | Line 1431 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03924 | Line 1461 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03925 | Line 1465 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03926 | Line 1507 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03927 | Line 1511 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03928 | Line 1545 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03929 | Line 1549 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03930 | Line 1586 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03931 | Line 1590 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03932 | Line 1617 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03933 | Line 1655 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03934 | Line 1659 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03935 | Line 1694 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03936 | Line 1698 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03937 | Line 1781 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03938 | Line 1888 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03939 | Line 1920 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03940 | Line 2080 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03941 | Line 2091 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03942 | Line 2241 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03943 | Line 2252 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03944 | Line 2270 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03945 | Line 2290 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03946 | Line 2309 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/security/client_guards.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03947 | Line 86 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03948 | Line 114 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03949 | Line 117 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/security/encrypted_store.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03950 | Line 55 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03951 | Line 69 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03952 | Line 104 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03953 | Line 139 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03954 | Line 163 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03955 | Line 211 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/security/network_security.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03956 | Line 77 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03957 | Line 148 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/security/obscured_token.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03958 | Line 19 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_codes` risked NullCheckError |

### `services/security/personal_dlp_service.dart` (32 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03959 | Line 103 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03960 | Line 131 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03961 | Line 395 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03962 | Line 406 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03963 | Line 409 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03964 | Line 411 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03965 | Line 415 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dbCompleter` risked NullCheckError |
| DEFECT-03966 | Line 548 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03967 | Line 556 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03968 | Line 564 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03969 | Line 575 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03970 | Line 583 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03971 | Line 603 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03972 | Line 759 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03973 | Line 777 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03974 | Line 789 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03975 | Line 854 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03976 | Line 873 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03977 | Line 923 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03978 | Line 1010 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03979 | Line 1068 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03980 | Line 1104 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `message` risked NullCheckError |
| DEFECT-03981 | Line 1121 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `message` risked NullCheckError |
| DEFECT-03982 | Line 1124 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03983 | Line 1137 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03984 | Line 1159 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `message` risked NullCheckError |
| DEFECT-03985 | Line 1184 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03986 | Line 1299 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03987 | Line 1360 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03988 | Line 1372 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-03989 | Line 1459 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_db` risked NullCheckError |
| DEFECT-03990 | Line 1463 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/security_privacy/audit_logging_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03991 | Line 64 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03992 | Line 131 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03993 | Line 173 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03994 | Line 201 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03995 | Line 221 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03996 | Line 248 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/security_privacy/encryption_service.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-03997 | Line 41 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03998 | Line 59 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-03999 | Line 71 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04000 | Line 108 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/security_privacy/secure_encryption_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04001 | Line 75 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04002 | Line 192 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04003 | Line 222 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/smart_features/daily_briefing_service.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04004 | Line 94 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04005 | Line 123 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04006 | Line 154 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04007 | Line 182 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04008 | Line 276 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04009 | Line 298 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04010 | Line 311 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04011 | Line 323 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/smart_features/document_scanner_service.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04012 | Line 74 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04013 | Line 116 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04014 | Line 127 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04015 | Line 145 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04016 | Line 156 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04017 | Line 179 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04018 | Line 212 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04019 | Line 280 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04020 | Line 291 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/smart_features/focus_mode_service.dart` (37 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04021 | Line 90 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04022 | Line 94 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04023 | Line 99 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04024 | Line 100 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04025 | Line 101 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04026 | Line 103 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04027 | Line 121 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04028 | Line 124 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04029 | Line 125 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04030 | Line 126 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04031 | Line 127 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04032 | Line 128 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04033 | Line 129 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04034 | Line 131 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04035 | Line 132 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04036 | Line 133 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04037 | Line 138 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04038 | Line 145 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04039 | Line 151 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04040 | Line 152 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04041 | Line 153 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04042 | Line 154 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04043 | Line 155 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04044 | Line 156 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04045 | Line 158 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04046 | Line 159 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04047 | Line 160 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04048 | Line 166 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04049 | Line 185 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `endTime` risked NullCheckError |
| DEFECT-04050 | Line 188 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `endTime` risked NullCheckError |
| DEFECT-04051 | Line 194 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `endTime` risked NullCheckError |
| DEFECT-04052 | Line 266 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04053 | Line 274 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04054 | Line 275 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_activeSession` risked NullCheckError |
| DEFECT-04055 | Line 313 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `endTime` risked NullCheckError |
| DEFECT-04056 | Line 314 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `endTime` risked NullCheckError |
| DEFECT-04057 | Line 315 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `endTime` risked NullCheckError |

### `services/smart_features/inbox_copilot_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04058 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-04059 | Line 76 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04060 | Line 364 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04061 | Line 460 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04062 | Line 474 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04063 | Line 479 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/smart_features/knowledge_search_service.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04064 | Line 54 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04065 | Line 132 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04066 | Line 241 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04067 | Line 256 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04068 | Line 282 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04069 | Line 294 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04070 | Line 320 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04071 | Line 356 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/smart_features/smart_study_service.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04072 | Line 86 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04073 | Line 137 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04074 | Line 158 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04075 | Line 249 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04076 | Line 273 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04077 | Line 337 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04078 | Line 369 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/smart_features/voice_automation_service.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04079 | Line 148 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04080 | Line 166 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04081 | Line 226 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04082 | Line 437 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/social/conflict_resolution_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04083 | Line 416 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04084 | Line 449 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/social/date_night_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04085 | Line 29 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1a0022)` bypassing AppDesignTokens |

### `services/social/gift_intelligence_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04086 | Line 383 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04087 | Line 415 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/social/gift_system_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04088 | Line 88 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/social/long_distance_relationship_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04089 | Line 346 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04090 | Line 385 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/social/social_event_planner_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04091 | Line 444 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04092 | Line 484 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/timemachine/phone_time_machine.dart` (16 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04093 | Line 81 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04094 | Line 353 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04095 | Line 526 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04096 | Line 529 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04097 | Line 546 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04098 | Line 560 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_snapDir` risked NullCheckError |
| DEFECT-04099 | Line 592 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04100 | Line 673 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04101 | Line 706 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04102 | Line 721 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04103 | Line 743 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04104 | Line 840 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04105 | Line 946 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04106 | Line 970 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04107 | Line 993 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04108 | Line 1024 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/travel/travel_planner_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04109 | Line 452 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04110 | Line 491 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/ui/live2d_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04111 | Line 51 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/ui/mood_theme_service.dart` (35 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04112 | Line 21 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF69B4)` bypassing AppDesignTokens |
| DEFECT-04113 | Line 22 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1493)` bypassing AppDesignTokens |
| DEFECT-04114 | Line 23 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04115 | Line 24 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1a0022)` bypassing AppDesignTokens |
| DEFECT-04116 | Line 27 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF69B4)` bypassing AppDesignTokens |
| DEFECT-04117 | Line 28 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1493)` bypassing AppDesignTokens |
| DEFECT-04118 | Line 29 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0000)` bypassing AppDesignTokens |
| DEFECT-04119 | Line 30 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF220011)` bypassing AppDesignTokens |
| DEFECT-04120 | Line 33 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-04121 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0000)` bypassing AppDesignTokens |
| DEFECT-04122 | Line 36 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1a0000)` bypassing AppDesignTokens |
| DEFECT-04123 | Line 39 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF69B4)` bypassing AppDesignTokens |
| DEFECT-04124 | Line 40 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04125 | Line 41 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFA500)` bypassing AppDesignTokens |
| DEFECT-04126 | Line 42 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF001a1a)` bypassing AppDesignTokens |
| DEFECT-04127 | Line 45 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF808080)` bypassing AppDesignTokens |
| DEFECT-04128 | Line 46 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF696969)` bypassing AppDesignTokens |
| DEFECT-04129 | Line 47 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFC0C0C0)` bypassing AppDesignTokens |
| DEFECT-04130 | Line 48 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0a0a0a)` bypassing AppDesignTokens |
| DEFECT-04131 | Line 51 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFA9A9A9)` bypassing AppDesignTokens |
| DEFECT-04132 | Line 52 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF808080)` bypassing AppDesignTokens |
| DEFECT-04133 | Line 53 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD3D3D3)` bypassing AppDesignTokens |
| DEFECT-04134 | Line 54 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0d0d0d)` bypassing AppDesignTokens |
| DEFECT-04135 | Line 57 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4B0082)` bypassing AppDesignTokens |
| DEFECT-04136 | Line 58 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8A2BE2)` bypassing AppDesignTokens |
| DEFECT-04137 | Line 59 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9370DB)` bypassing AppDesignTokens |
| DEFECT-04138 | Line 60 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0a001a)` bypassing AppDesignTokens |
| DEFECT-04139 | Line 63 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF006400)` bypassing AppDesignTokens |
| DEFECT-04140 | Line 64 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF007A00)` bypassing AppDesignTokens |
| DEFECT-04141 | Line 65 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF98FB98)` bypassing AppDesignTokens |
| DEFECT-04142 | Line 66 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000a00)` bypassing AppDesignTokens |
| DEFECT-04143 | Line 70 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF69B4)` bypassing AppDesignTokens |
| DEFECT-04144 | Line 71 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF1493)` bypassing AppDesignTokens |
| DEFECT-04145 | Line 72 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04146 | Line 73 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1a0022)` bypassing AppDesignTokens |

### `services/user_profile/affection_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04147 | Line 74 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04148 | Line 307 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/user_profile/custom_theme_service.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04149 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-04150 | Line 30 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04151 | Line 44 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04152 | Line 56 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04153 | Line 71 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04154 | Line 86 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/user_profile/dynamic_theme_service.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04155 | Line 94 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04156 | Line 125 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6200EA)` bypassing AppDesignTokens |
| DEFECT-04157 | Line 126 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9C27B0)` bypassing AppDesignTokens |
| DEFECT-04158 | Line 127 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-04159 | Line 136 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D0D)` bypassing AppDesignTokens |

### `services/user_profile/enhanced_user_profile_service.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04160 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-04161 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_profile` |
| DEFECT-04162 | Line 383 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04163 | Line 409 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/user_profile/habit_life_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04164 | Line 41 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/user_profile/life_events_service.dart` (14 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04165 | Line 69 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04166 | Line 88 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04167 | Line 102 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04168 | Line 116 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04169 | Line 131 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04170 | Line 163 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `firstChatDate` risked NullCheckError |
| DEFECT-04171 | Line 165 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `firstChatDate` risked NullCheckError |
| DEFECT-04172 | Line 166 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `firstChatDate` risked NullCheckError |
| DEFECT-04173 | Line 174 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04174 | Line 263 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56D364)` bypassing AppDesignTokens |
| DEFECT-04175 | Line 264 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4FA8)` bypassing AppDesignTokens |
| DEFECT-04176 | Line 265 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04177 | Line 266 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBB52FF)` bypassing AppDesignTokens |
| DEFECT-04178 | Line 267 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |

### `services/user_profile/relationship_progression_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04179 | Line 25 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04180 | Line 232 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/user_profile/user_profile_service.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04181 | Line 54 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dob` risked NullCheckError |
| DEFECT-04182 | Line 55 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dob` risked NullCheckError |
| DEFECT-04183 | Line 56 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dob` risked NullCheckError |
| DEFECT-04184 | Line 106 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04185 | Line 109 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04186 | Line 145 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04187 | Line 273 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (error) {` |
| DEFECT-04188 | Line 354 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_dob` risked NullCheckError |

### `services/utilities_core/ab_testing_framework.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04189 | Line 19 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |

### `services/utilities_core/adaptive_performance_engine.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04190 | Line 181 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-04191 | Line 181 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-04192 | Line 335 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_overrideTier` risked NullCheckError |
| DEFECT-04193 | Line 339 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04194 | Line 353 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/ai_orchestrator.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04195 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_aiCopilot` |
| DEFECT-04196 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_emotionalAI` |
| DEFECT-04197 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_personalization` |

### `services/utilities_core/crash_reporting_service.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04198 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_prefs` |
| DEFECT-04199 | Line 92 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04200 | Line 103 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04201 | Line 251 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04202 | Line 361 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04203 | Line 482 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04204 | Line 500 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/data_orchestrator.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04205 | Line 13 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_offlineDb` |
| DEFECT-04206 | Line 14 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_userProfile` |

### `services/utilities_core/devops_orchestrator.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04207 | Line 12 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_crashReporting` |
| DEFECT-04208 | Line 13 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_performanceMonitoring` |

### `services/utilities_core/download_service.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04209 | Line 72 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04210 | Line 141 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04211 | Line 170 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04212 | Line 189 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/utilities_core/gaming_orchestrator.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04213 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_battleSystem` |
| DEFECT-04214 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_eventsManager` |
| DEFECT-04215 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_tournamentManager` |
| DEFECT-04216 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_guildSystem` |

### `services/utilities_core/geo_intelligence_service.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04217 | Line 195 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04218 | Line 205 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04219 | Line 224 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04220 | Line 477 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastPosition` risked NullCheckError |
| DEFECT-04221 | Line 478 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_lastPosition` risked NullCheckError |
| DEFECT-04222 | Line 514 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04223 | Line 527 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04224 | Line 554 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/geofencing_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04225 | Line 73 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04226 | Line 206 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/home_widget_service.dart` (12 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04227 | Line 35 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04228 | Line 41 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04229 | Line 54 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04230 | Line 65 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04231 | Line 80 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04232 | Line 91 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04233 | Line 104 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04234 | Line 118 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04235 | Line 137 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04236 | Line 151 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04237 | Line 170 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04238 | Line 192 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/image_gen_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04239 | Line 257 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04240 | Line 300 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-04241 | Line 300 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |

### `services/utilities_core/mega_powerful_services_orchestrator.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04242 | Line 48 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ai` |
| DEFECT-04243 | Line 49 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_data` |
| DEFECT-04244 | Line 50 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_gaming` |
| DEFECT-04245 | Line 51 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_socialIntegration` |
| DEFECT-04246 | Line 52 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_devops` |
| DEFECT-04247 | Line 134 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04248 | Line 222 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `metadata` risked NullCheckError |
| DEFECT-04249 | Line 233 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `metadata` risked NullCheckError |
| DEFECT-04250 | Line 249 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/news_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04251 | Line 55 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04252 | Line 70 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/offline_mode_service.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04253 | Line 51 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/presence_message_generator.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04254 | Line 95 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/proactive_engine_service.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04255 | Line 181 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04256 | Line 200 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04257 | Line 227 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04258 | Line 363 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04259 | Line 468 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04260 | Line 472 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04261 | Line 489 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04262 | Line 526 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/proactive_worker.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04263 | Line 125 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on TimeoutException catch (e) {` |
| DEFECT-04264 | Line 167 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04265 | Line 341 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04266 | Line 344 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04267 | Line 350 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04268 | Line 442 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/reminder_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04269 | Line 96 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04270 | Line 211 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04271 | Line 411 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/utilities_core/social_integration_orchestrator.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04272 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_friendSystem` |
| DEFECT-04273 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_discordIntegration` |
| DEFECT-04274 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_cloudSettingsSync` |
| DEFECT-04275 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_abTesting` |

### `services/utilities_core/weather_service.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04276 | Line 50 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04277 | Line 147 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04278 | Line 166 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04279 | Line 185 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04280 | Line 270 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/vrm/vrm_model_service.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04281 | Line 38 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04282 | Line 58 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04283 | Line 127 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04284 | Line 148 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/wellness/hydration_nutrition_service.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04285 | Line 35 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04286 | Line 45 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04287 | Line 65 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04288 | Line 330 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04289 | Line 366 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/wellness/meditation_guide_service.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04290 | Line 202 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04291 | Line 225 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04292 | Line 258 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/wellness/mood_repository.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04293 | Line 85 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `services/wellness/sleep_tracking_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04294 | Line 181 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04295 | Line 212 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `services/wellness/stress_detection_service.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04296 | Line 196 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04297 | Line 228 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `utils/api_call.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04298 | Line 335 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04299 | Line 464 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on TimeoutException catch (e) {` |

### `utils/lazy_service_loader.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04300 | Line 33 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `utils/load_wakeword_code.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04301 | Line 996 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_melSession` risked NullCheckError |
| DEFECT-04302 | Line 1046 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_embedSession` risked NullCheckError |
| DEFECT-04303 | Line 1112 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_clsSession` risked NullCheckError |

### `utils/o2_async_utils.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04304 | Line 1 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(#296) Consolidate duplicate Debouncer/Throttler/AppHaptic` |
| DEFECT-04305 | Line 35 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on Exception catch (e) {` |

### `utils/o2_haptics.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04306 | Line 1 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(#296) Consolidate duplicate AppHaptics vs O2Haptics — thi` |

### `utils/restoration_helper.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04307 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `searchQuery` |
| DEFECT-04308 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `searchFilter` |

### `utils/stt.dart` (14 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04309 | Line 331 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04310 | Line 343 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04311 | Line 351 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04312 | Line 450 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04313 | Line 454 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04314 | Line 564 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04315 | Line 669 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04316 | Line 803 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04317 | Line 855 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04318 | Line 920 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04319 | Line 998 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04320 | Line 1104 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04321 | Line 1139 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04322 | Line 1163 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `widgets/animated_background.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04323 | Line 222 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04324 | Line 223 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `particles` |
| DEFECT-04325 | Line 258 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `controller` risked NullCheckError |
| DEFECT-04326 | Line 259 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `controller` risked NullCheckError |
| DEFECT-04327 | Line 262 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `controller` risked NullCheckError |
| DEFECT-04328 | Line 389 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0A1A)` bypassing AppDesignTokens |

### `widgets/animated_heart.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04329 | Line 11 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-04330 | Line 12 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowCtrl` |
| DEFECT-04331 | Line 13 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleAnim` |
| DEFECT-04332 | Line 14 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_opacityAnim` |

### `widgets/anime_visual_effects.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04333 | Line 92 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04334 | Line 93 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particles` |
| DEFECT-04335 | Line 210 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04336 | Line 295 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04337 | Line 440 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04338 | Line 535 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04339 | Line 610 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04340 | Line 611 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_opacity` |
| DEFECT-04341 | Line 612 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_position` |

### `widgets/app_lock_wrapper.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04342 | Line 185 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} on PlatformException catch (e) {` |
| DEFECT-04343 | Line 188 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04344 | Line 262 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF14040A)` bypassing AppDesignTokens |
| DEFECT-04345 | Line 264 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF250014)` bypassing AppDesignTokens |

### `widgets/best_records_display_widget.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04346 | Line 72 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `widgets/chat/typing_indicator.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04347 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04348 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_dotBounces` |

### `widgets/chat_bubble_renderer.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04349 | Line 135 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `imagePath` risked NullCheckError |
| DEFECT-04350 | Line 204 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE9EDF5)` bypassing AppDesignTokens |
| DEFECT-04351 | Line 310 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `imagePath` risked NullCheckError |
| DEFECT-04352 | Line 666 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1200)` bypassing AppDesignTokens |
| DEFECT-04353 | Line 702 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF202630)` bypassing AppDesignTokens |

### `widgets/chat_dashboard.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04354 | Line 36 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4081)` bypassing AppDesignTokens |
| DEFECT-04355 | Line 38 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04356 | Line 40 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFAA00FF)` bypassing AppDesignTokens |

### `widgets/chat_header_area.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04357 | Line 86 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04358 | Line 204 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |

### `widgets/chat_message_list.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04359 | Line 310 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04360 | Line 311 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_anim` |

### `widgets/chat_theme_enhanced.dart` (10 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04361 | Line 113 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04362 | Line 114 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |
| DEFECT-04363 | Line 115 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideAnim` |
| DEFECT-04364 | Line 116 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleAnim` |
| DEFECT-04365 | Line 291 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `reaction` risked NullCheckError |
| DEFECT-04366 | Line 363 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04367 | Line 516 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04368 | Line 517 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |
| DEFECT-04369 | Line 615 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04370 | Line 616 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bounceAnim` |

### `widgets/common/app_empty_state.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04371 | Line 25 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22D3EE)` bypassing AppDesignTokens |

### `widgets/common/async_button.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04372 | Line 43 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22D3EE)` bypassing AppDesignTokens |
| DEFECT-04373 | Line 103 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22D3EE)` bypassing AppDesignTokens |

### `widgets/common/refreshable.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04374 | Line 16 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22D3EE)` bypassing AppDesignTokens |

### `widgets/common/status_dot.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04375 | Line 22 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF34D399)` bypassing AppDesignTokens |
| DEFECT-04376 | Line 26 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF64748B)` bypassing AppDesignTokens |
| DEFECT-04377 | Line 30 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFBBF24)` bypassing AppDesignTokens |
| DEFECT-04378 | Line 34 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF87171)` bypassing AppDesignTokens |

### `widgets/companion/companion_banner.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04379 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04380 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulse` |
| DEFECT-04381 | Line 72 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B9D)` bypassing AppDesignTokens |
| DEFECT-04382 | Line 74 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEF4444)` bypassing AppDesignTokens |
| DEFECT-04383 | Line 76 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB57BFF)` bypassing AppDesignTokens |
| DEFECT-04384 | Line 78 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFC107)` bypassing AppDesignTokens |
| DEFECT-04385 | Line 79 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |
| DEFECT-04386 | Line 109 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x1A1A1025)` bypassing AppDesignTokens |

### `widgets/companion/companion_quick_card.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04387 | Line 30 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |
| DEFECT-04388 | Line 33 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB57BFF)` bypassing AppDesignTokens |
| DEFECT-04389 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B9D)` bypassing AppDesignTokens |
| DEFECT-04390 | Line 37 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFC107)` bypassing AppDesignTokens |
| DEFECT-04391 | Line 39 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEF4444)` bypassing AppDesignTokens |
| DEFECT-04392 | Line 68 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x181A1025)` bypassing AppDesignTokens |

### `widgets/connectivity_banner.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04393 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04394 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slide` |

### `widgets/fade_slide_transition.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04395 | Line 39 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04396 | Line 40 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fade` |
| DEFECT-04397 | Line 41 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slide` |

### `widgets/frosted_glass_card.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04398 | Line 117 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_borderCtrl` risked NullCheckError |
| DEFECT-04399 | Line 195 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |

### `widgets/gesture_control_overlay.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04400 | Line 104 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `widgets/holographic_card.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04401 | Line 41 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_holoCtrl` |
| DEFECT-04402 | Line 90 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0080)` bypassing AppDesignTokens |
| DEFECT-04403 | Line 91 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FFFF)` bypassing AppDesignTokens |
| DEFECT-04404 | Line 92 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF8000FF)` bypassing AppDesignTokens |
| DEFECT-04405 | Line 93 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0080)` bypassing AppDesignTokens |

### `widgets/inner_thoughts_bubble.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04406 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04407 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeScale` |
| DEFECT-04408 | Line 147 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |

### `widgets/launcher/activity_rings_widget.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04409 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04410 | Line 118 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04411 | Line 174 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x99FF2D6F)` bypassing AppDesignTokens |

### `widgets/launcher/ai_insights_widget.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04412 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseController` |
| DEFECT-04413 | Line 17 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_progressController` |
| DEFECT-04414 | Line 45 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |

### `widgets/launcher/ai_orb_widget.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04415 | Line 165 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9333EA)` bypassing AppDesignTokens |
| DEFECT-04416 | Line 166 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1E0030)` bypassing AppDesignTokens |
| DEFECT-04417 | Line 243 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0012)` bypassing AppDesignTokens |

### `widgets/launcher/ai_quick_actions_widget.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04418 | Line 78 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher/analytics_dashboard_widget.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04419 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animController` |
| DEFECT-04420 | Line 58 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |
| DEFECT-04421 | Line 59 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFA855F7)` bypassing AppDesignTokens |
| DEFECT-04422 | Line 60 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04423 | Line 61 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF14B8A6)` bypassing AppDesignTokens |
| DEFECT-04424 | Line 62 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |
| DEFECT-04425 | Line 63 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF97316)` bypassing AppDesignTokens |
| DEFECT-04426 | Line 68 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04427 | Line 101 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher/app_icon.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04428 | Line 87 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE11D48)` bypassing AppDesignTokens |

### `widgets/launcher/aurora_background.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04429 | Line 27 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04430 | Line 93 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF150024)` bypassing AppDesignTokens |
| DEFECT-04431 | Line 94 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0012)` bypassing AppDesignTokens |
| DEFECT-04432 | Line 95 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF030007)` bypassing AppDesignTokens |
| DEFECT-04433 | Line 159 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD6266E)` bypassing AppDesignTokens |
| DEFECT-04434 | Line 177 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |

### `widgets/launcher/battery_tips_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04435 | Line 61 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-04436 | Line 62 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |

### `widgets/launcher/clock_face_widget.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04437 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_secondController` |
| DEFECT-04438 | Line 56 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |
| DEFECT-04439 | Line 84 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |
| DEFECT-04440 | Line 183 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |
| DEFECT-04441 | Line 248 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |
| DEFECT-04442 | Line 265 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |
| DEFECT-04443 | Line 266 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |

### `widgets/launcher/combined_date_weather_widget.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04444 | Line 59 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04445 | Line 95 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB300)` bypassing AppDesignTokens |
| DEFECT-04446 | Line 97 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF90CAF9)` bypassing AppDesignTokens |
| DEFECT-04447 | Line 98 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4FC3F7)` bypassing AppDesignTokens |
| DEFECT-04448 | Line 99 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE0F7FA)` bypassing AppDesignTokens |
| DEFECT-04449 | Line 101 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB74D)` bypassing AppDesignTokens |
| DEFECT-04450 | Line 103 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF81D4FA)` bypassing AppDesignTokens |

### `widgets/launcher/conversation_context_widget.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04451 | Line 36 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher/countdown_widget.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04452 | Line 41 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher/crypto_tracker_widget.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04453 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseController` |
| DEFECT-04454 | Line 90 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04455 | Line 102 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD97706)` bypassing AppDesignTokens |
| DEFECT-04456 | Line 220 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF3B30)` bypassing AppDesignTokens |

### `widgets/launcher/customizable_dock.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04457 | Line 34 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseController` |
| DEFECT-04458 | Line 72 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04459 | Line 401 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `packageName` risked NullCheckError |

### `widgets/launcher/daily_quote_widget.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04460 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_currentQuoteText` |

### `widgets/launcher/expense_tracker_widget.dart` (18 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04461 | Line 35 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04462 | Line 133 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_summary` risked NullCheckError |
| DEFECT-04463 | Line 134 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_summary` risked NullCheckError |
| DEFECT-04464 | Line 171 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_summary` risked NullCheckError |
| DEFECT-04465 | Line 173 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_summary` risked NullCheckError |
| DEFECT-04466 | Line 239 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0B14)` bypassing AppDesignTokens |
| DEFECT-04467 | Line 426 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04468 | Line 434 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0B14)` bypassing AppDesignTokens |
| DEFECT-04469 | Line 436 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0B14)` bypassing AppDesignTokens |
| DEFECT-04470 | Line 503 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1B2E)` bypassing AppDesignTokens |
| DEFECT-04471 | Line 536 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_summary` risked NullCheckError |
| DEFECT-04472 | Line 548 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_summary` risked NullCheckError |
| DEFECT-04473 | Line 555 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_summary` risked NullCheckError |
| DEFECT-04474 | Line 562 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_summary` risked NullCheckError |
| DEFECT-04475 | Line 563 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_summary` risked NullCheckError |
| DEFECT-04476 | Line 564 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_summary` risked NullCheckError |
| DEFECT-04477 | Line 744 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0B14)` bypassing AppDesignTokens |
| DEFECT-04478 | Line 1 | CRITICAL | `LEAK_CONTROLLER` | 4 TextEditingController instances in State without dispose() |

### `widgets/launcher/focus_mode_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04479 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseController` |
| DEFECT-04480 | Line 78 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C3AED)` bypassing AppDesignTokens |

### `widgets/launcher/gradient_chip.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04481 | Line 18 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pressController` |

### `widgets/launcher/habit_tracker_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04482 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04483 | Line 176 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |

### `widgets/launcher/hourly_weather_detail.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04484 | Line 15 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideController` |
| DEFECT-04485 | Line 16 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_barController` |
| DEFECT-04486 | Line 60 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0891B2)` bypassing AppDesignTokens |

### `widgets/launcher/launcher_card.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04487 | Line 28 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleController` |
| DEFECT-04488 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleAnim` |

### `widgets/launcher/launcher_greeting.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04489 | Line 67 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE8E0FF)` bypassing AppDesignTokens |

### `widgets/launcher/launcher_greeting_hero.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04490 | Line 1 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(#74,#298) Launcher God Object extraction — this file was ` |
| DEFECT-04491 | Line 41 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04492 | Line 63 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher/launcher_top_bar.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04493 | Line 24 | MEDIUM | `CODE_TODO` | Technical debt marker: `// TODO(#102) Consolidate responsive padding — extracted to helpe` |

### `widgets/launcher/magic_eight_ball.dart` (8 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04494 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shakeController` |
| DEFECT-04495 | Line 37 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-04496 | Line 43 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFA855F7)` bypassing AppDesignTokens |
| DEFECT-04497 | Line 48 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-04498 | Line 113 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4B5368)` bypassing AppDesignTokens |
| DEFECT-04499 | Line 114 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF151722)` bypassing AppDesignTokens |
| DEFECT-04500 | Line 115 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF05060A)` bypassing AppDesignTokens |
| DEFECT-04501 | Line 149 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF17213D)` bypassing AppDesignTokens |

### `widgets/launcher/mini_calendar_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04502 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_currentMonth` |
| DEFECT-04503 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_today` |

### `widgets/launcher/music_player_widget.dart` (12 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04504 | Line 39 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animController` |
| DEFECT-04505 | Line 233 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04506 | Line 249 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-04507 | Line 249 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-04508 | Line 263 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {}` |
| DEFECT-04509 | Line 263 | CRITICAL | `ERR_EMPTY_CATCH` | Swallowed exception in completely empty catch block |
| DEFECT-04510 | Line 419 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A2A38)` bypassing AppDesignTokens |
| DEFECT-04511 | Line 420 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF14141E)` bypassing AppDesignTokens |
| DEFECT-04512 | Line 421 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A2A38)` bypassing AppDesignTokens |
| DEFECT-04513 | Line 422 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF12121A)` bypassing AppDesignTokens |
| DEFECT-04514 | Line 423 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A2A38)` bypassing AppDesignTokens |
| DEFECT-04515 | Line 631 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE11D48)` bypassing AppDesignTokens |

### `widgets/launcher/music_viz_widget.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04516 | Line 13 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |

### `widgets/launcher/news_headlines_widget.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04517 | Line 29 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseController` |
| DEFECT-04518 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideController` |
| DEFECT-04519 | Line 106 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C3AED)` bypassing AppDesignTokens |

### `widgets/launcher/notes_widget.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04520 | Line 20 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_expandController` |
| DEFECT-04521 | Line 50 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04522 | Line 153 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C3AED)` bypassing AppDesignTokens |

### `widgets/launcher/now_card.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04523 | Line 48 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher/pomodoro_timer_widget.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04524 | Line 26 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_progressController` |
| DEFECT-04525 | Line 48 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04526 | Line 256 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0891B2)` bypassing AppDesignTokens |
| DEFECT-04527 | Line 257 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE11D48)` bypassing AppDesignTokens |

### `widgets/launcher/premium_glass_card.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04528 | Line 184 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFC107)` bypassing AppDesignTokens |
| DEFECT-04529 | Line 185 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-04530 | Line 186 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |

### `widgets/launcher/pressable_action.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04531 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pressController` |

### `widgets/launcher/quick_contacts_widget.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04532 | Line 225 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE11D48)` bypassing AppDesignTokens |
| DEFECT-04533 | Line 251 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0012)` bypassing AppDesignTokens |
| DEFECT-04534 | Line 256 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE11D48)` bypassing AppDesignTokens |
| DEFECT-04535 | Line 342 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE11D48)` bypassing AppDesignTokens |
| DEFECT-04536 | Line 400 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE11D48)` bypassing AppDesignTokens |
| DEFECT-04537 | Line 415 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE11D48)` bypassing AppDesignTokens |
| DEFECT-04538 | Line 447 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0012)` bypassing AppDesignTokens |
| DEFECT-04539 | Line 591 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0012)` bypassing AppDesignTokens |
| DEFECT-04540 | Line 1 | CRITICAL | `LEAK_CONTROLLER` | 2 TextEditingController instances in State without dispose() |

### `widgets/launcher/quick_settings_grid.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04541 | Line 66 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04542 | Line 87 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04543 | Line 95 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04544 | Line 165 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher/quick_settings_panel.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04545 | Line 67 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0020)` bypassing AppDesignTokens |
| DEFECT-04546 | Line 153 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |

### `widgets/launcher/recent_apps_widget.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04547 | Line 480 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |

### `widgets/launcher/screen_time_widget.dart` (27 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04548 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04549 | Line 28 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE11D48)` bypassing AppDesignTokens |
| DEFECT-04550 | Line 30 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-04551 | Line 31 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |
| DEFECT-04552 | Line 33 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04553 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF14B8A6)` bypassing AppDesignTokens |
| DEFECT-04554 | Line 36 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFF97316)` bypassing AppDesignTokens |
| DEFECT-04555 | Line 37 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFA855F7)` bypassing AppDesignTokens |
| DEFECT-04556 | Line 38 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |
| DEFECT-04557 | Line 101 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04558 | Line 177 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04559 | Line 183 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04560 | Line 225 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04561 | Line 252 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04562 | Line 272 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04563 | Line 306 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04564 | Line 313 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04565 | Line 384 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04566 | Line 411 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04567 | Line 578 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04568 | Line 623 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_value` |
| DEFECT-04569 | Line 624 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04570 | Line 654 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0A14)` bypassing AppDesignTokens |
| DEFECT-04571 | Line 659 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04572 | Line 688 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04573 | Line 699 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |
| DEFECT-04574 | Line 771 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFEC4899)` bypassing AppDesignTokens |

### `widgets/launcher/smart_search_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04575 | Line 45 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04576 | Line 67 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F172A)` bypassing AppDesignTokens |

### `widgets/launcher/smart_suggestions_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04577 | Line 126 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04578 | Line 190 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x998B5CF6)` bypassing AppDesignTokens |

### `widgets/launcher/system_monitor_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04579 | Line 78 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04580 | Line 133 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |

### `widgets/launcher/system_stats_widget.dart` (3 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04581 | Line 22 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04582 | Line 109 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |
| DEFECT-04583 | Line 241 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF10B981)` bypassing AppDesignTokens |

### `widgets/launcher/tasks_widget.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04584 | Line 77 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher/upcoming_events_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04585 | Line 24 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04586 | Line 72 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher/voice_activation_widget.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04587 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseController` |
| DEFECT-04588 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_waveController` |
| DEFECT-04589 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_rotateController` |
| DEFECT-04590 | Line 106 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9333EA)` bypassing AppDesignTokens |
| DEFECT-04591 | Line 107 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1E1B4B)` bypassing AppDesignTokens |
| DEFECT-04592 | Line 111 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6B46C1)` bypassing AppDesignTokens |
| DEFECT-04593 | Line 193 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideController` |
| DEFECT-04594 | Line 194 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_waveController` |
| DEFECT-04595 | Line 259 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0012)` bypassing AppDesignTokens |

### `widgets/launcher/wallpaper_engine.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04596 | Line 23 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0015)` bypassing AppDesignTokens |
| DEFECT-04597 | Line 24 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0040)` bypassing AppDesignTokens |
| DEFECT-04598 | Line 38 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particleController` |
| DEFECT-04599 | Line 39 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_waveController` |
| DEFECT-04600 | Line 158 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF05000A)` bypassing AppDesignTokens |
| DEFECT-04601 | Line 179 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |

### `widgets/launcher/weather_card_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04602 | Line 56 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04603 | Line 103 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0891B4)` bypassing AppDesignTokens |

### `widgets/launcher/weather_forecast_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04604 | Line 21 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideController` |
| DEFECT-04605 | Line 73 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher/wellness_dashboard_widget.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04606 | Line 25 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF22C55E)` bypassing AppDesignTokens |

### `widgets/launcher/why_engine_widget.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04607 | Line 37 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_explanation` risked NullCheckError |

### `widgets/launcher/world_clock_widget.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04608 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_zones` |
| DEFECT-04609 | Line 51 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04610 | Line 67 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |
| DEFECT-04611 | Line 77 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3B82F6)` bypassing AppDesignTokens |

### `widgets/launcher/zero_two_companion_widget.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04612 | Line 54 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_bounce` |
| DEFECT-04613 | Line 97 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |

### `widgets/launcher_selection_dialog.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04614 | Line 23 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF120024)` bypassing AppDesignTokens |

### `widgets/liveliness_widgets.dart` (87 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04615 | Line 47 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6EB4)` bypassing AppDesignTokens |
| DEFECT-04616 | Line 48 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x18FF4FA8)` bypassing AppDesignTokens |
| DEFECT-04617 | Line 107 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFD070FF)` bypassing AppDesignTokens |
| DEFECT-04618 | Line 108 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x14BB52FF)` bypassing AppDesignTokens |
| DEFECT-04619 | Line 164 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF69B4)` bypassing AppDesignTokens |
| DEFECT-04620 | Line 165 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x18FF4FA8)` bypassing AppDesignTokens |
| DEFECT-04621 | Line 188 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04622 | Line 189 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFE54C)` bypassing AppDesignTokens |
| DEFECT-04623 | Line 190 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x14FFD700)` bypassing AppDesignTokens |
| DEFECT-04624 | Line 195 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |
| DEFECT-04625 | Line 196 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF56A6FF)` bypassing AppDesignTokens |
| DEFECT-04626 | Line 197 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x1279C0FF)` bypassing AppDesignTokens |
| DEFECT-04627 | Line 202 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B35)` bypassing AppDesignTokens |
| DEFECT-04628 | Line 203 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF4500)` bypassing AppDesignTokens |
| DEFECT-04629 | Line 204 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x14FF6B35)` bypassing AppDesignTokens |
| DEFECT-04630 | Line 209 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9EB0)` bypassing AppDesignTokens |
| DEFECT-04631 | Line 210 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB6C1)` bypassing AppDesignTokens |
| DEFECT-04632 | Line 211 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x12FF9EB0)` bypassing AppDesignTokens |
| DEFECT-04633 | Line 216 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD166)` bypassing AppDesignTokens |
| DEFECT-04634 | Line 217 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFE08A)` bypassing AppDesignTokens |
| DEFECT-04635 | Line 218 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x14FFD166)` bypassing AppDesignTokens |
| DEFECT-04636 | Line 223 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF607D8B)` bypassing AppDesignTokens |
| DEFECT-04637 | Line 224 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF78909C)` bypassing AppDesignTokens |
| DEFECT-04638 | Line 225 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x10607D8B)` bypassing AppDesignTokens |
| DEFECT-04639 | Line 230 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7B68EE)` bypassing AppDesignTokens |
| DEFECT-04640 | Line 231 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF9370DB)` bypassing AppDesignTokens |
| DEFECT-04641 | Line 232 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x147B68EE)` bypassing AppDesignTokens |
| DEFECT-04642 | Line 237 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x00000000)` bypassing AppDesignTokens |
| DEFECT-04643 | Line 238 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x00000000)` bypassing AppDesignTokens |
| DEFECT-04644 | Line 239 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x00000000)` bypassing AppDesignTokens |
| DEFECT-04645 | Line 269 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04646 | Line 270 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleAnim` |
| DEFECT-04647 | Line 271 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |
| DEFECT-04648 | Line 272 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideAnim` |
| DEFECT-04649 | Line 354 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04650 | Line 355 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_anim` |
| DEFECT-04651 | Line 363 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A1E)` bypassing AppDesignTokens |
| DEFECT-04652 | Line 364 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D0A24)` bypassing AppDesignTokens |
| DEFECT-04653 | Line 365 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A1E)` bypassing AppDesignTokens |
| DEFECT-04654 | Line 370 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0D00)` bypassing AppDesignTokens |
| DEFECT-04655 | Line 371 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A1500)` bypassing AppDesignTokens |
| DEFECT-04656 | Line 372 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0A00)` bypassing AppDesignTokens |
| DEFECT-04657 | Line 377 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1E0015)` bypassing AppDesignTokens |
| DEFECT-04658 | Line 378 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF3A0030)` bypassing AppDesignTokens |
| DEFECT-04659 | Line 379 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0015)` bypassing AppDesignTokens |
| DEFECT-04660 | Line 384 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0800)` bypassing AppDesignTokens |
| DEFECT-04661 | Line 385 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A1000)` bypassing AppDesignTokens |
| DEFECT-04662 | Line 386 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF150600)` bypassing AppDesignTokens |
| DEFECT-04663 | Line 391 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF001629)` bypassing AppDesignTokens |
| DEFECT-04664 | Line 392 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00203D)` bypassing AppDesignTokens |
| DEFECT-04665 | Line 393 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF001020)` bypassing AppDesignTokens |
| DEFECT-04666 | Line 398 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF120020)` bypassing AppDesignTokens |
| DEFECT-04667 | Line 399 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1E0035)` bypassing AppDesignTokens |
| DEFECT-04668 | Line 400 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0E0018)` bypassing AppDesignTokens |
| DEFECT-04669 | Line 405 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF080E1A)` bypassing AppDesignTokens |
| DEFECT-04670 | Line 406 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F1628)` bypassing AppDesignTokens |
| DEFECT-04671 | Line 407 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF060A14)` bypassing AppDesignTokens |
| DEFECT-04672 | Line 412 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF050810)` bypassing AppDesignTokens |
| DEFECT-04673 | Line 413 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0E1B)` bypassing AppDesignTokens |
| DEFECT-04674 | Line 414 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF040609)` bypassing AppDesignTokens |
| DEFECT-04675 | Line 419 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0515)` bypassing AppDesignTokens |
| DEFECT-04676 | Line 420 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D0820)` bypassing AppDesignTokens |
| DEFECT-04677 | Line 421 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0515)` bypassing AppDesignTokens |
| DEFECT-04678 | Line 426 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0A2E)` bypassing AppDesignTokens |
| DEFECT-04679 | Line 427 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2D0F3E)` bypassing AppDesignTokens |
| DEFECT-04680 | Line 432 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D19)` bypassing AppDesignTokens |
| DEFECT-04681 | Line 433 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF16161E)` bypassing AppDesignTokens |
| DEFECT-04682 | Line 434 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0D0D19)` bypassing AppDesignTokens |
| DEFECT-04683 | Line 534 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04684 | Line 691 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_syncCtrl` |
| DEFECT-04685 | Line 692 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_dotAnims` |
| DEFECT-04686 | Line 693 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_blushCtrl` |
| DEFECT-04687 | Line 694 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_blushAnim` |
| DEFECT-04688 | Line 707 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B35)` bypassing AppDesignTokens |
| DEFECT-04689 | Line 708 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |
| DEFECT-04690 | Line 709 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF79C0FF)` bypassing AppDesignTokens |
| DEFECT-04691 | Line 712 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04692 | Line 886 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04693 | Line 887 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleAnim` |
| DEFECT-04694 | Line 926 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B35)` bypassing AppDesignTokens |
| DEFECT-04695 | Line 927 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5252)` bypassing AppDesignTokens |
| DEFECT-04696 | Line 932 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF5252)` bypassing AppDesignTokens |
| DEFECT-04697 | Line 975 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04698 | Line 999 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1E1E2E)` bypassing AppDesignTokens |
| DEFECT-04699 | Line 1060 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04700 | Line 1061 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glowAnim` |
| DEFECT-04701 | Line 1180 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |

### `widgets/main_bottom_nav.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04702 | Line 60 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `items` risked NullCheckError |
| DEFECT-04703 | Line 167 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04704 | Line 168 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scale` |
| DEFECT-04705 | Line 169 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glow` |

### `widgets/milestone_celebration.dart` (6 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04706 | Line 80 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04707 | Line 81 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scale` |
| DEFECT-04708 | Line 82 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fade` |
| DEFECT-04709 | Line 172 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04710 | Line 261 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04711 | Line 262 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particles` |

### `widgets/mini_typing_indicator.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04712 | Line 12 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controllers` |
| DEFECT-04713 | Line 13 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_anims` |

### `widgets/o2_background_engine.dart` (31 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04714 | Line 30 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0010)` bypassing AppDesignTokens |
| DEFECT-04715 | Line 32 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-04716 | Line 33 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBF00FF)` bypassing AppDesignTokens |
| DEFECT-04717 | Line 34 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04718 | Line 35 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-04719 | Line 37 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-04720 | Line 41 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF000A1A)` bypassing AppDesignTokens |
| DEFECT-04721 | Line 43 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04722 | Line 44 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0066FF)` bypassing AppDesignTokens |
| DEFECT-04723 | Line 45 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00FF88)` bypassing AppDesignTokens |
| DEFECT-04724 | Line 46 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04725 | Line 48 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04726 | Line 52 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A0010)` bypassing AppDesignTokens |
| DEFECT-04727 | Line 55 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-04728 | Line 56 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB3D1)` bypassing AppDesignTokens |
| DEFECT-04729 | Line 65 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBF00FF)` bypassing AppDesignTokens |
| DEFECT-04730 | Line 66 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF6600CC)` bypassing AppDesignTokens |
| DEFECT-04731 | Line 67 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF00AA)` bypassing AppDesignTokens |
| DEFECT-04732 | Line 68 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBF00FF)` bypassing AppDesignTokens |
| DEFECT-04733 | Line 70 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBF00FF)` bypassing AppDesignTokens |
| DEFECT-04734 | Line 74 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0F0800)` bypassing AppDesignTokens |
| DEFECT-04735 | Line 76 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04736 | Line 77 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6600)` bypassing AppDesignTokens |
| DEFECT-04737 | Line 78 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-04738 | Line 79 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04739 | Line 81 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04740 | Line 115 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04741 | Line 116 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particles` |
| DEFECT-04742 | Line 332 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04743 | Line 342 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04744 | Line 343 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_nodes` |

### `widgets/o2_error_screen.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04745 | Line 147 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `details` risked NullCheckError |

### `widgets/o2_map_widget.dart` (19 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04746 | Line 41 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseCtrl` |
| DEFECT-04747 | Line 42 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pathCtrl` |
| DEFECT-04748 | Line 43 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulse` |
| DEFECT-04749 | Line 44 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pathProgress` |
| DEFECT-04750 | Line 135 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `lastPosition` risked NullCheckError |
| DEFECT-04751 | Line 136 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `lastPosition` risked NullCheckError |
| DEFECT-04752 | Line 266 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04753 | Line 334 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentPos` risked NullCheckError |
| DEFECT-04754 | Line 335 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentPos` risked NullCheckError |
| DEFECT-04755 | Line 365 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04756 | Line 369 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04757 | Line 379 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04758 | Line 426 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBF00FF)` bypassing AppDesignTokens |
| DEFECT-04759 | Line 433 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBF00FF)` bypassing AppDesignTokens |
| DEFECT-04760 | Line 442 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBF00FF)` bypassing AppDesignTokens |
| DEFECT-04761 | Line 460 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04762 | Line 486 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentPos` risked NullCheckError |
| DEFECT-04763 | Line 487 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `currentPos` risked NullCheckError |
| DEFECT-04764 | Line 539 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x8800D1FF)` bypassing AppDesignTokens |

### `widgets/o2_premium_kit.dart` (23 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04765 | Line 16 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF0057)` bypassing AppDesignTokens |
| DEFECT-04766 | Line 17 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF00D1FF)` bypassing AppDesignTokens |
| DEFECT-04767 | Line 18 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBF00FF)` bypassing AppDesignTokens |
| DEFECT-04768 | Line 19 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFD700)` bypassing AppDesignTokens |
| DEFECT-04769 | Line 20 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF0A0010)` bypassing AppDesignTokens |
| DEFECT-04770 | Line 21 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x1AFFFFFF)` bypassing AppDesignTokens |
| DEFECT-04771 | Line 22 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x33FFFFFF)` bypassing AppDesignTokens |
| DEFECT-04772 | Line 23 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x1AFFFFFF)` bypassing AppDesignTokens |
| DEFECT-04773 | Line 138 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04774 | Line 139 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_glow` |
| DEFECT-04775 | Line 223 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04776 | Line 255 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x55FF0057)` bypassing AppDesignTokens |
| DEFECT-04777 | Line 256 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x55FF00FF)` bypassing AppDesignTokens |
| DEFECT-04778 | Line 257 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x5500D1FF)` bypassing AppDesignTokens |
| DEFECT-04779 | Line 258 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x5500FF88)` bypassing AppDesignTokens |
| DEFECT-04780 | Line 392 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04781 | Line 393 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scale` |
| DEFECT-04782 | Line 517 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0x22FFFFFF)` bypassing AppDesignTokens |
| DEFECT-04783 | Line 553 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04784 | Line 554 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_intensity` |
| DEFECT-04785 | Line 705 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04786 | Line 706 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_count` |
| DEFECT-04787 | Line 784 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |

### `widgets/o2_tooltip.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04788 | Line 36 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xE6161625)` bypassing AppDesignTokens |

### `widgets/optimized_background.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04789 | Line 30 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04790 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particles` |
| DEFECT-04791 | Line 141 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04792 | Line 142 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_breatheAnim` |
| DEFECT-04793 | Line 323 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB7C5)` bypassing AppDesignTokens |
| DEFECT-04794 | Line 329 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B35)` bypassing AppDesignTokens |
| DEFECT-04795 | Line 333 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6B35)` bypassing AppDesignTokens |
| DEFECT-04796 | Line 352 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF4CAF50)` bypassing AppDesignTokens |
| DEFECT-04797 | Line 449 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |

### `widgets/particle_effects_engine.dart` (16 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04798 | Line 61 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04799 | Line 62 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particles` |
| DEFECT-04800 | Line 225 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_touchPoint` risked NullCheckError |
| DEFECT-04801 | Line 226 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_touchPoint` risked NullCheckError |
| DEFECT-04802 | Line 377 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFB7C5)` bypassing AppDesignTokens |
| DEFECT-04803 | Line 394 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFE082)` bypassing AppDesignTokens |
| DEFECT-04804 | Line 411 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE8EAF6)` bypassing AppDesignTokens |
| DEFECT-04805 | Line 428 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6F00)` bypassing AppDesignTokens |
| DEFECT-04806 | Line 445 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFBB86FC)` bypassing AppDesignTokens |
| DEFECT-04807 | Line 462 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF7C4DFF)` bypassing AppDesignTokens |
| DEFECT-04808 | Line 479 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF81D4FA)` bypassing AppDesignTokens |
| DEFECT-04809 | Line 496 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFB3E5FC)` bypassing AppDesignTokens |
| DEFECT-04810 | Line 513 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFE91E63)` bypassing AppDesignTokens |
| DEFECT-04811 | Line 758 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF6F00)` bypassing AppDesignTokens |
| DEFECT-04812 | Line 759 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF3D00)` bypassing AppDesignTokens |
| DEFECT-04813 | Line 763 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFFAB00)` bypassing AppDesignTokens |

### `widgets/premium_animations.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04814 | Line 91 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04815 | Line 92 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_particles` |
| DEFECT-04816 | Line 205 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04817 | Line 206 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pieces` |

### `widgets/premium_chat_bubble.dart` (13 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04818 | Line 67 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (_) {` |
| DEFECT-04819 | Line 116 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-04820 | Line 117 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_fadeAnim` |
| DEFECT-04821 | Line 118 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideAnim` |
| DEFECT-04822 | Line 119 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleAnim` |
| DEFECT-04823 | Line 596 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04824 | Line 600 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_dotPulses` |
| DEFECT-04825 | Line 757 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04826 | Line 758 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slideAnimations` |
| DEFECT-04827 | Line 1211 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04828 | Line 1282 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_ctrl` risked NullCheckError |
| DEFECT-04829 | Line 1322 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_ctrl` risked NullCheckError |
| DEFECT-04830 | Line 1329 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_ctrl` risked NullCheckError |

### `widgets/premium_drawer.dart` (9 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04831 | Line 139 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animCtrl` |
| DEFECT-04832 | Line 140 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_curves` |
| DEFECT-04833 | Line 141 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_slots` |
| DEFECT-04834 | Line 143 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shellFade` |
| DEFECT-04835 | Line 144 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_shellSlide` |
| DEFECT-04836 | Line 920 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFFFF9800)` bypassing AppDesignTokens |
| DEFECT-04837 | Line 998 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `label` risked NullCheckError |
| DEFECT-04838 | Line 1118 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pressCtrl` |
| DEFECT-04839 | Line 1119 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_scaleAnim` |

### `widgets/premium_input_bar.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04840 | Line 140 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xED12131B)` bypassing AppDesignTokens |

### `widgets/premium_ui_kit.dart` (2 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04841 | Line 649 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04842 | Line 650 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_anim` |

### `widgets/reactive_pulse.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04843 | Line 23 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_pulseController` |

### `widgets/screenshot_capture.dart` (1 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04844 | Line 49 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |

### `widgets/shimmer_loading.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04845 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04846 | Line 36 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animation` |
| DEFECT-04847 | Line 60 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF1A1A2E)` bypassing AppDesignTokens |
| DEFECT-04848 | Line 64 | MEDIUM | `STYLE_HARDCODED_COLOR` | Hex color `Color(0xFF2A2A4E)` bypassing AppDesignTokens |

### `widgets/theme_animation_helpers.dart` (14 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04849 | Line 34 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04850 | Line 35 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animation` |
| DEFECT-04851 | Line 98 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04852 | Line 99 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animation` |
| DEFECT-04853 | Line 155 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04854 | Line 156 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animation` |
| DEFECT-04855 | Line 223 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04856 | Line 224 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animation` |
| DEFECT-04857 | Line 278 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04858 | Line 279 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_animation` |
| DEFECT-04859 | Line 332 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04860 | Line 333 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_radiusAnimation` |
| DEFECT-04861 | Line 527 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_ctrl` |
| DEFECT-04862 | Line 528 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_anim` |

### `widgets/typing_indicator.dart` (5 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04863 | Line 31 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |
| DEFECT-04864 | Line 32 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_dot1` |
| DEFECT-04865 | Line 33 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_dot2` |
| DEFECT-04866 | Line 34 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_dot3` |
| DEFECT-04867 | Line 265 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_controller` |

### `widgets/vrm/vrm_companion_overlay.dart` (7 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04868 | Line 107 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04869 | Line 229 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04870 | Line 269 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04871 | Line 459 | CRITICAL | `ERR_BARE_CATCH` | Catch without stacktrace or typed handling: `} catch (e) {` |
| DEFECT-04872 | Line 844 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_lowPerformanceMode` |
| DEFECT-04873 | Line 845 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_enableAnimations` |
| DEFECT-04874 | Line 846 | MEDIUM | `SAFETY_LATE_VAR` | Uninitialized late field `_autoLoadDefault` |

### `widgets/waifu_background.dart` (4 issues)

| Issue ID | Line | Severity | Code | Defect Description |
| :--- | :--- | :--- | :--- | :--- |
| DEFECT-04875 | Line 73 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `customAssetPaths` risked NullCheckError |
| DEFECT-04876 | Line 74 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `customAssetPaths` risked NullCheckError |
| DEFECT-04877 | Line 75 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `customAssetPaths` risked NullCheckError |
| DEFECT-04878 | Line 130 | HIGH | `SAFETY_BANG_OPERATOR` | Force-unwrapping ! on `_pulseCtrl` risked NullCheckError |

