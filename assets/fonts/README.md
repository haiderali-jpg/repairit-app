# Offline Bundled Font Checklist

`RepairIt` sets `GoogleFonts.config.allowRuntimeFetching = false;` so the app runs 100% offline with zero network font requests.

Download static `.ttf` files from Google Fonts (do **not** rename them) and place them directly in this folder (`assets/fonts/`):

## Required Weights (`w500` and `w700`)
- `PlusJakartaSans-Medium.ttf` (`FontWeight.w500`)
- `PlusJakartaSans-Bold.ttf` (`FontWeight.w700`)
- `IBMPlexMono-Medium.ttf` (`FontWeight.w500`)
- `IBMPlexMono-Bold.ttf` (`FontWeight.w700`)

## Recommended Safety Fallback (`w400` for internal Material widgets)
- `PlusJakartaSans-Regular.ttf` (`FontWeight.w400`)
- `IBMPlexMono-Regular.ttf` (`FontWeight.w400`)

## Notes
- Source URLs:
  - Plus Jakarta Sans: https://fonts.google.com/specimen/Plus+Jakarta+Sans
  - IBM Plex Mono: https://fonts.google.com/specimen/IBM+Plex+Mono
- Keep these files under `assets/fonts/` (declared under `flutter: assets:` in `pubspec.yaml`). Do **not** add a separate `fonts:` block in `pubspec.yaml`; `google_fonts` discovers bundled files automatically.
- After copying the `.ttf` files on the lab PC, run `flutter clean` followed by `flutter pub get`.
