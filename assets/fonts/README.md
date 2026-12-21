# Offline Bundled Fonts

`RepairIt` bundles static `.ttf` font files directly inside `assets/fonts/` and registers them via the `fonts:` section of `pubspec.yaml`—zero runtime network fetching and zero `google_fonts` dependency.

## Bundled Families

### Headings / Display — `BricolageGrotesque`
- `BricolageGrotesque-SemiBold.ttf` (`600`)
- `BricolageGrotesque-Bold.ttf` (`700`)

### Body & Controls — `DMSans`
- `DMSans-Regular.ttf` (`400`)
- `DMSans-Medium.ttf` (`500`)
- `DMSans-SemiBold.ttf` (`600`)
- `DMSans-Bold.ttf` (`700`)

### Error Codes & Timers Only — `JetBrainsMono` (with `FontFeature.tabularFigures()`)
- `JetBrainsMono-Medium.ttf` (`500`)
- `JetBrainsMono-Bold.ttf` (`700`)

## Sources
- Bricolage Grotesque: https://fonts.google.com/specimen/Bricolage+Grotesque
- DM Sans: https://fonts.google.com/specimen/DM+Sans
- JetBrains Mono: https://fonts.google.com/specimen/JetBrains+Mono
