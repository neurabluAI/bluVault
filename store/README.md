# Store listings

Texts for the App Store and Google Play, one folder per language
(file names follow the fastlane `deliver` / `supply` layout).

| | App Store | Google Play |
|---|---|---|
| English | `app-store/en-GB` | `google-play/en-US` |
| German | `app-store/de-DE` | `google-play/de-DE` |
| Spanish | `app-store/es-ES` | `google-play/es-ES` |

Limits — App Store: name 30, subtitle 30, promotional text 170, keywords 100,
description 4000. Google Play: title 30, short description 80, full description 4000.

The app itself is available in English and German; Spanish devices see the
English interface, so the Spanish texts don't claim a Spanish UI.

Links per language: privacy policy `https://neurablu.ai/{en,de,es}/products/bluvault/privacy/`,
support `https://neurablu.ai/{en,de,es}/contact/`.

## Screenshots

`screenshots/ipad-13/{en,de}` — iPad 13" (2064 × 2752), generated with demo
content by the real app on the iPad Pro 13" simulator:

```bash
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/store_screenshots_test.dart \
  --dart-define=LANG=en -d <iPad Pro 13-inch simulator id>
```

Output goes to `build/store_screenshots/`. The settings screenshot isn’t uploaded.

`screenshots/phone/{en,de}` (1080 × 1920, emulator `Store_Phone`) and
`screenshots/tablet/{en,de}` (2560 × 1600, emulator `Pixel_Tablet`) for Google
Play, made the same way with `--dart-define=DEVICE=phone|tablet`.

`google-play/graphics/`: Play icon (512 × 512) and feature graphic
(1024 × 500) per language. The feature graphic is rendered from
`feature-graphic-source/<lang>.html` (next to a copy of the 1024 app icon
named `icon.png`) with headless Chrome:
`chrome --headless=new --window-size=1024,500 --screenshot=out.png file.html`.
