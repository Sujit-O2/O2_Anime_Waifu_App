# Asset Migration Guide — GIF → WebP & JPG → WebP

> **AJ6 + AJ8** — Convert GIF animations to animated WebP and static JPGs to WebP.  
> Expected APK size reduction: **30–50%** (60–80 MB → ~40–50 MB).

---

## Why This Matters

| Format  | Typical size | WebP equivalent | Saving |
|---------|-------------|-----------------|--------|
| GIF (animated) | ~2–5 MB each | ~0.8–2 MB | ~60% |
| JPG (background/avatar) | ~200–800 KB each | ~100–400 KB | ~45% |
| PNG (icon/UI) | ~50–200 KB each | ~30–120 KB | ~40% |

The app currently ships **19 GIFs** and **19 JPGs** as persona assets — the largest APK contributors.

---

## Step 1 — Install Tools

```bash
# Ubuntu / Debian
sudo apt-get install webp imagemagick

# macOS
brew install webp imagemagick
```

---

## Step 2 — Run the Optimiser Script

```bash
# Dry-run first (shows estimated savings, no files changed)
bash optimise_assets.sh

# Apply conversions
bash optimise_assets.sh --apply

# GIF only
bash optimise_assets.sh --gif-only --apply

# JPG/PNG only
bash optimise_assets.sh --jpg-only --apply
```

---

## Step 3 — Update pubspec.yaml Asset Declarations

After conversion, `*.gif` and `*.jpg` files in `assets/img/` are replaced by `*.webp`.
The directory declarations in `pubspec.yaml` cover all files automatically — **no changes needed**
as long as you use directory-level declarations (e.g. `assets/img/zero_two/`).

If you reference files by exact name in Dart code, update those references:

```dart
// Before
'assets/img/zero_two/sleep.gif'
'assets/img/zero_two/bg.jpg'

// After
'assets/img/zero_two/sleep.webp'
'assets/img/zero_two/bg.webp'
```

---

## Step 4 — Update Dart Asset References

### Files to update

Search for `.gif` and `.jpg` in `lib/`:

```bash
grep -rn '\.gif\|\.jpg' lib/ --include="*.dart" | grep "assets/"
```

### Known reference locations

| File | Old asset | New asset |
|------|-----------|-----------|
| `lib/core/constants.dart` (AppAssets) | `*.gif` | `*.webp` |
| `lib/widgets/waifu_background.dart` | `bg.jpg`, `bg2.jpg` | `bg.webp`, `bg2.webp` |
| `lib/services/waifu_profile_applier.dart` | `sleep.gif`, `sidebar_bg.gif` | `*.webp` |
| `lib/screens/chat/chat_home_page.dart` | persona GIF references | `*.webp` |
| `lib/widgets/premium_drawer.dart` | avatar/sidebar GIFs | `*.webp` |

---

## Step 5 — Validate WebP Playback

Flutter's `Image.asset()` natively supports WebP (static + animated) on Android API 24+
(the app's `minSdk` is 24 — fully compatible).

```dart
// Static WebP — works exactly like JPG/PNG
Image.asset('assets/img/zero_two/bg.webp')

// Animated WebP — works exactly like GIF
Image.asset('assets/img/zero_two/sleep.webp')
```

---

## Step 6 — On-Demand Download for Non-Default Personas (AJ6 bonus)

To push APK size below 40 MB, consider **not bundling** Rem, Celty, and Mikasa asset packs.
Only Zero Two (default persona) ships in the APK; others download on first selection.

### Implementation sketch

```dart
// In WaifuProfileApplier or PersonaProvider
Future<void> ensureAssetsDownloaded(WaifuProfile profile) async {
  if (profile.id == 'zero_two') return; // Always bundled
  final dir = await getApplicationDocumentsDirectory();
  final assetDir = Directory('${dir.path}/persona_assets/${profile.id}');
  if (assetDir.existsSync()) return; // Already downloaded
  await _downloadPersonaAssets(profile.id, assetDir);
}
```

Asset pack URLs should be hosted on **Cloudinary CDN** (already used for media in this app).

---

## Asset Inventory

### GIFs → animated WebP (19 files)

| File | Usage |
|------|-------|
| `img/celty/debug_area.gif` | Dev mode background |
| `img/celty/sidebar_bg.gif` | Drawer background |
| `img/celty/sidebar_top.gif` | Drawer top area |
| `img/celty/sleep.gif` | Sleep mode |
| `img/mikasa/debug_area.gif` | Dev mode background |
| `img/mikasa/greeting.gif` | Chat greeting |
| `img/mikasa/notification.gif` | Notification animation |
| `img/mikasa/sidebar_bg.gif` | Drawer background |
| `img/mikasa/sidebar_top.gif` | Drawer top area |
| `img/mikasa/sleep.gif` | Sleep mode |
| `img/rem/greeting.gif` | Chat greeting |
| `img/rem/notification.gif` | Notification animation |
| `img/rem/sidebar_bg.gif` | Drawer background |
| `img/rem/sidebar_top.gif` | Drawer top area |
| `img/rem/sleep.gif` | Sleep mode |
| `img/zero_two/debug_area.gif` | Dev mode background |
| `img/zero_two/sidebar_bg.gif` | Drawer background |
| `img/zero_two/sidebar_top.gif` | Drawer top area |
| `img/zero_two/sleep.gif` | Sleep mode |

### JPGs → static WebP (19 files)

| File | Usage |
|------|-------|
| `img/celty/app_icon.jpg` | App icon source |
| `img/celty/avatar.jpg` | Chat avatar |
| `img/celty/bg.jpg` | Main background |
| `img/celty/bg2.jpg` | Alt background |
| `img/celty/bll.jpg` | Blur-layer background |
| `img/mikasa/app_icon.jpg` | App icon source |
| `img/mikasa/avatar.jpg` | Chat avatar |
| `img/mikasa/bg.jpg` | Main background |
| `img/mikasa/bg2.jpg` | Alt background |
| `img/mikasa/bll.jpg` | Blur-layer background |
| `img/rem/app_icon.jpg` | App icon source |
| `img/rem/avatar.jpg` | Chat avatar |
| `img/rem/bg.jpg` | Main background |
| `img/rem/bg2.jpg` | Alt background |
| `img/zero_two/app_icon.jpg` | App icon source |
| `img/zero_two/avatar.jpg` | Chat avatar |
| `img/zero_two/bg.jpg` | Main background |
| `img/zero_two/bg2.jpg` | Alt background |
| `img/zero_two/bll.jpg` | Blur-layer background |

---

> **Note on launcher icons (PNG):** The `android/app/src/main/res/mipmap-*/` PNG files must
> stay as PNG — Android launcher icons do not support WebP on all API levels.
> Do not convert these.
