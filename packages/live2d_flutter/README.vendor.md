# Vendored: `live2d_flutter` 1.0.3

This is a local copy of the pub.dev package
[`live2d_flutter` 1.0.3](https://pub.dev/packages/live2d_flutter)
(github.com/hunmer/flutter_live2d — repository no longer available).

## Why vendored

The published pub.dev archive is broken: its `pubspec.yaml` declares

```yaml
flutter:
  assets:
    - assets/web/flutter_live2d_web.js
    - assets/web/shaders/
```

but the archive contains **no `assets/` directory at all** (the publisher's
build output was gitignored before `pub publish`). Every consuming app then
fails at asset-bundle time with:

```
Error: unable to find directory entry in pubspec.yaml: .../assets/web/shaders/
No file or variants found for asset: packages/live2d_flutter/assets/web/flutter_live2d_web.js.
```

`live2d_flutter` 1.0.3 is the only published version, and the GitHub repo
returns 404, so there is nothing to upgrade or point a git dependency at.

## What was done here

1. Package source copied verbatim (`lib/`, `android/`, `ios/`, `macos/`,
   `windows/`, `web_runtime/`, root files). No code changes.
2. The missing `assets/web/` rebuilt from the bundled runtime sources:

   ```sh
   cd web_runtime && npm ci && node build.mjs
   ```

   `build.mjs` emits exactly `../assets/web/flutter_live2d_web.js` and
   `../assets/web/shaders/` (copied from `web_runtime/vendor/framework`).
   These outputs are committed so builds stay offline/hermetic.
3. The consuming app depends on it via `path: packages/live2d_flutter`.

## Updating

To pick up a fixed upstream release (if one ever appears), replace this
directory and switch `pubspec.yaml` back to a hosted version. Keep the
`assets/web/` rebuild step if the archive still omits it.

`web_runtime/node_modules/` is git-ignored; run `npm ci` before rebuilding.
