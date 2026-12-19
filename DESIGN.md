# RepairIt — Design System Blueprint (`DESIGN.md`)

> **Status:** Locked visual specification for Phase 3 (`lib/ui/`). Every screen, widget, and test must comply verbatim with the tokens and constraints below.

---

## 1. Visual Direction & Aesthetic

- **Aesthetic:** Crisp, daylight-first utilitarian ledger UI (inspired by Wise and Things 3), engineered for high legibility both in bright Pakistani outdoor sunlight (rooftop water tank, outdoor AC unit) and dim utility rooms (DB panel, basement motor).
- **Theme Mode:** **Light mode only — no dark mode.** (`ThemeMode.light` locked in `MaterialApp`).
- **Voice & Copy:** Sentence case and left-alignment by default. Plain, practical instructions. Zero hype copy, zero marketing slogans, zero redundant subtitles, zero conversational AI filler.

---

## 2. Strict Anti-AI-Slop Bans

Violating any item below is a build-blocking review defect:

1. **Zero gradients** (no `LinearGradient`, `RadialGradient`, or `SweepGradient`).
2. **Zero colored glows** and **zero drop shadows** (`elevation: 0`, `shadowColor: Colors.transparent` everywhere — the only permitted elevation is Flutter's default modal bottom sheet scrim/surface separation, using a crisp `1px #E5E2DC` top border and `#FFFFFF` flat surface).
3. **Zero glassmorphism or blur** (no `BackdropFilter` or translucent frosted bars).
4. **Zero emojis** anywhere in UI labels, error messages, guide content, WhatsApp summaries, or sample data.
5. **Zero sparkle / AI-magic / wand / brain icons** anywhere. Use utilitarian camera, search, check, wrench, and alert icons only.
6. **Uniform `20px` thin-stroke `flutter_lucide` icons**, centralized in `lib/ui/theme/app_icons.dart` so icon names are maintained in one place.
7. **Max 1 container nesting level:** Never nest cards inside cards. Inside a flat `#FFFFFF` surface container, separate rows strictly with `1px #E5E2DC` hairline dividers.
8. **Max 1 solid filled primary CTA button per screen:** All secondary actions must use a `1px` outlined button (`#CFCBC2` border) or plain text button.
9. **Never pill/stadium shapes:** `StadiumBorder` and `BorderRadius.circular(999)` are banned. Only `12px` and `6px` radii are allowed.
10. **Zero bouncy springs or shimmer loops:** Motion is restricted to crisp minimal fades `<= 200ms`, and must honor `MediaQuery.of(context).disableAnimations`.

---

## 3. Exact Color Tokens (`AppColors`)

| Token Name | Hex | Role & Strict Usage Rule |
| :--- | :--- | :--- |
| `canvas` | `#F6F4EF` | App scaffold background (`Scaffold.backgroundColor`) |
| `surface` | `#FFFFFF` | Flat cards, bottom bar, bottom sheets, input fills |
| `divider` | `#E5E2DC` | `1px` container borders and internal row hairline dividers |
| `borderInteractive` | `#CFCBC2` | `1px` border for text inputs, unselected chips, secondary outlined buttons |
| `inkPrimary` | `#141413` | Primary headings, body text, icons, mono values |
| `inkSecondary` | `#5C5A54` | Secondary descriptions, labels, metadata |
| `inkMuted` | `#6E6B63` | Hints, timestamps, inactive nav icons, empty-state icons |
| `accent` | `#14532D` | **Single brand accent.** Restricted strictly to: (1) the single filled primary CTA per screen, (2) active bottom nav tab, (3) active filter/selector state |
| `accentInk` | `#FFFFFF` | Text and icon color on `accent` surfaces |
| `positive` | `#15803D` | Positive status text/icon/border (`Safe`, `Fixed DIY`, valid API key) |
| `positiveTint` | `#EDF7F0` | Subtle fill for positive status badges/banners |
| `caution` | `#B45309` | Caution status text/icon/border (`Caution`, `Unverified AI suggestion`, offline warning) |
| `cautionTint` | `#FDF4E7` | Subtle fill for caution banners and unverified AI fallback boxes |
| `negative` | `#B91C1C` | Danger status text/icon/border (`Danger`, Hard Safety Stop, API error) |
| `negativeTint` | `#FCEEEE` | Subtle fill for Hard Safety Stop gate and error banners |

> **Contrast Verification:** `#141413` on `#F6F4EF` (> 15:1) and `#FFFFFF` on `#14532D` (> 9.5:1) exceed WCAG AAA for outdoor legibility. `#6E6B63` on `#FFFFFF` (~5.2:1) passes WCAG AA.

---

## 4. Typography (`AppTypography`)

- **UI Font:** `Plus Jakarta Sans` — weights **`FontWeight.w500`** and **`FontWeight.w700`** ONLY.
- **Monospace Font:** `IBM Plex Mono` — weights **`FontWeight.w500`** and **`FontWeight.w700`** ONLY, always with `fontFeatures: const [FontFeature.tabularFigures()]`.
  - Used strictly for: appliance error codes (`E6`, `LOS RED`), PKR cost ranges (`PKR 500–1,500`), total estimated PKR saved, match percentage (`88%`), countdown wait timer (`04:59`), and step/dataset counts (`24 guides · 30 codes · 4 demo cases`).
- **Offline Bundling:** `GoogleFonts.config.allowRuntimeFetching = false;` in `main()` before `runApp()`. Static `.ttf` files live in `assets/fonts/` (registered in `pubspec.yaml`). Every `TextTheme` slot is explicitly bound to `w500` or `w700` so Flutter never triggers an unbundled weight lookup.

### Strict 5-Size Scale (ONLY these 5 sizes)

| Size | Style Token | Font | Weight | Line Height | Usage |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `32` | `metricDisplay` | `IBM Plex Mono` | `w700` | `1.15` | Countdown timer readout (`05:00`), hero PKR saved ledger figure |
| `22` | `screenTitle` | `Plus Jakarta Sans` | `w700` | `1.25` | Screen titles, Hard Safety Stop headline |
| `16` | `sectionHeading` | `Plus Jakarta Sans` | `w700` | `1.35` | Section titles, guide titles, diagnostic question text, primary CTA label |
| `16` | `body` | `Plus Jakarta Sans` | `w500` | `1.45` | Repair step instructions, primary list item text, inputs |
| `14` | `bodyCompact` | `Plus Jakarta Sans` | `w500` / `w700` | `1.40` | Secondary copy, filter chips, button labels, `notSureHint` tips |
| `14` | `monoData` | `IBM Plex Mono` | `w500` / `w700` | `1.35` | Error code badges, PKR ranges, match `%` |
| `12` | `label` | `Plus Jakarta Sans` | `w500` / `w700` | `1.30` | Bottom nav labels, skill tags, timestamps, field captions |
| `12` | `monoCaption` | `IBM Plex Mono` | `w500` / `w700` | `1.30` | Model-dependent note codes, small counts, status counters |

> **Rule:** Never use `10`, `11`, `13`, `15`, `18`, `20`, `24`, or `28` font sizes anywhere. Only `{12, 14, 16, 22, 32}`.

---

## 5. Grid, Spacing & Corner Radii (`AppSpacing`, `AppRadii`)

- **Strict 8px Grid Tokens ONLY:** `4`, `8`, `12`, `16`, `24`, `32`.
  - Screen horizontal padding: `16px`.
  - Vertical gap between top-level flat sections: `16px` or `24px`.
  - Internal card padding: `16px` (or `12px` for compact banners).
  - Gap between icon and label: `8px`.
  - Chip wrap spacing: `8px` horizontal, `8px` run spacing.
- **Strict 2 Corner Radii ONLY:**
  - `AppRadii.container = 12.0`: Flat surface containers, category tiles, primary/secondary buttons, bottom sheets (top corners `12px`), alert/safety cards.
  - `AppRadii.control = 6.0`: Text fields, filter chips, status/skill/code badges, thumbnail boxes.

---

## 6. Component Specifications

### 6.1 Flat Ledger Card (`LedgerCard`)
- Background: `#FFFFFF`, Border: `1px solid #E5E2DC`, Radius: `12px`, Elevation: `0`.
- Internal rows separated by `Divider(height: 1, thickness: 1, color: AppColors.divider)` — **never** place another bordered card inside.

### 6.2 Buttons (Min Height `48px` >= `44px` tap target)
- **Primary CTA (max 1 per screen):** Filled `#14532D`, `#FFFFFF` text (`16px w700`), `12px` radius, `0` elevation.
- **Secondary Outlined Button:** `#FFFFFF` fill, `1px #CFCBC2` border, `#141413` text (`14px w700`), `12px` radius.
- **Text Action:** Transparent fill, `#14532D` or `#141413` text (`14px w700`), min `44x44` tap target.
- **Emergency Call Button (Hard Safety Stop ONLY):** Filled `#B91C1C` for Rescue `1122`, with gas helpline `1199` (SNGPL/SSGC 24/7) as `1px #B91C1C` outlined button — still max 1 filled primary CTA on screen, with all normal CTAs hidden.

### 6.3 Filter Chips & Badges
- **Filter Chip:** Radius `6px`, min height `44px` (padded tap target), `1px` border.
  - Unselected: `#FFFFFF` fill, `#CFCBC2` border, `#141413` text (`14px w500`).
  - Selected: `#14532D` fill, `#14532D` border, `#FFFFFF` text (`14px w700`).
  - Always laid out in `Wrap(spacing: 8, runSpacing: 8)` — never horizontally clipped `Row`.
- **Status / Skill / Code Badges:** Radius `6px`, `4px` vertical / `8px` horizontal padding, `12px w700` (or `IBM Plex Mono` for codes).
  - Safe: `#EDF7F0` bg, `#15803D` text.
  - Caution: `#FDF4E7` bg, `#B45309` text.
  - Danger: `#FCEEEE` bg, `#B91C1C` text.
  - Neutral skill tag (`Hostel / No tools`, `Home DIY`, `Tech only`): `#F6F4EF` bg, `1px #E5E2DC` border, `#5C5A54` text.

### 6.4 Bottom Navigation Bar (4 Tabs)
- Tabs: `Diagnose`, `Codes`, `Log`, `Settings`.
- Surface: `#FFFFFF` with `1px #E5E2DC` top border, `elevation: 0`, height `64px`.
- Active tab: `#14532D` icon (`20px`) + `#14532D` `12px w700` label.
- Inactive tab: `#6E6B63` icon (`20px`) + `#6E6B63` `12px w500` label.
- No pill indicator bubble; use a crisp `2px` top accent bar or clean color state only.

### 6.5 Countdown Wait Timer Widget (`GuideDetailScreen`)
- Inline section separated by a hairline divider (obeying max 1 nesting level — never a nested bordered card).
- Readout: `32px IBM Plex Mono w700 tabularFigures` (`05:00`).
- Controls: `Start` / `Pause` and `Reset` (`1px #CFCBC2` outlined buttons, min `44x44`).
- At `00:00`: fires `HapticFeedback.mediumImpact()` and displays `"Wait complete"` in `#15803D`.

---

## 7. Budget Phone (`360x800`) & `1.15x` Text Scale Layout Rules

Every screen is widget-tested at `Size(360, 800)` with both `TextScaler.linear(1.0)` and `TextScaler.linear(1.15)`:

1. **Zero horizontal `Row` overflow:** Every text child inside a `Row` is wrapped in `Expanded` or `Flexible` with `maxLines` and `TextOverflow.ellipsis` where appropriate.
2. **Chip wrapping:** All filter chips, category tags, and action pairs use `Wrap` (or `Expanded` columns) so `1.15x` text scaling wraps cleanly to a second line instead of throwing `RenderFlex overflowed`.
3. **2-column Category Grid (`Diagnose`):** Use `GridView.builder` with `SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 116)` to comfortably fit `1.15x` 2-line titles and guide counts without clipping.
4. **44x44 Minimum Tap Targets:** Icon buttons (`Bookmark`, `Back`, `Delete`, `Password eye toggle`, `Copy summary`) use `BoxConstraints(minWidth: 44, minHeight: 44)`.
5. **Single-scroll vertical safety:** Forms, bottom sheets, and detail views wrap content in `SingleChildScrollView` / `ListView` with `MediaQuery.viewInsets.bottom` padding so the Android software keyboard never causes overflow.

---

## 8. Screen-by-Screen CTA Budget

| Screen | Single Filled Primary CTA (`#14532D`) | Secondary / Outlined Actions |
| :--- | :--- | :--- |
| **1. Diagnose Tab** | `"Start photo triage"` | `"Resume check"` banner tap, dismiss safety notice, skill filter chips, category tiles, search clear |
| **2. Codes Tab** | None (search-first ledger; tapping any code opens guide) | Brand filter chips, `"Clear filters"` on empty search |
| **3. Log Tab** | None (ledger-first view; empty state uses outlined `"Browse guides"`) | Status filter chips, bookmark tap, history tap-to-resume, delete icon + Undo SnackBar |
| **4. Settings Tab** | `"Test key"` (outlined if key empty) | Demo Mode switch, eye toggle, `"Seed sample log"`, `"Reset local data"` |
| **5. PhotoTriageScreen** | `"Take photo"` (when no photo yet) OR `"Open top match"` (when results shown) | `"Choose from gallery"`, `"Demo scenarios"`, `"Search symptom"`, `"Run Offline Demo Mode"` |
| **6. DiagnosticTreeScreen** | `"Yes"` (during tree) / `"View repair steps"` (on safe/caution terminal) / `"Call Rescue 1122"` (`#B91C1C` on Hard Danger Stop) | `"No"`, `"Not sure"`, `"Back"`, `"Copy summary"`, `"Call gas 1199"` |
| **7. GuideDetailScreen** | `"Save to repair log"` / `"Update repair log"` | Bookmark toggle, `"Copy summary"`, timer `Start`/`Pause`/`Reset`, checklist row taps |

---

## 9. Complete UI State Matrix

| # | State | Visual Treatment & Recovery Action |
| :--- | :--- | :--- |
| 1 | **Loading bundled assets** | Calm centered static flat card on `#F6F4EF` with `20px` muted icon + `"Loading repair guides..."` (zero shimmer loops, zero spinning gradients). |
| 2 | **Empty bookmarks / Empty repair log** | Flat `#FFFFFF` container (`1px #E5E2DC`), left-aligned `16px w700` heading + `14px` `#5C5A54` hint + `1px` outlined `"Browse guides"` button. |
| 3 | **No-match search / error code** | Flat `#FFFFFF` card stating `"No matching guides found"` (or `"No matching error codes"`) + `1px` outlined `"Clear filters"` button. |
| 4 | **Camera / gallery permission denied** | `#FDF4E7` caution banner (`1px #B45309`) explaining permission was denied + direct buttons to use the **Text symptom box** or **Demo scenarios** (no dead end). |
| 5 | **Offline / no API key** | `#FDF4E7` caution strip (`1px #B45309`) noting photo AI requires a Gemini key and internet + 1-tap `"Run Offline Demo Mode"` and `"Open Settings"` actions. |
| 6 | **API errors (`401/403`, `429`, `503`, timeout, offline, parse error)** | `#FCEEEE` negative banner (`1px #B91C1C`) with exact plain-English reason (e.g., `"Invalid Gemini API key"`, `"Rate limit reached"`, `"Request timed out"`) + 1-tap **"Run Offline Demo Mode"** fallback. |
| 7 | **Missing thumbnail file on disk** | `48x48` `#F6F4EF` box (`6px` radius, `1px #E5E2DC`) showing `20px` `#6E6B63` `AppIcons.imageOff` icon. Never throws `FileSystemException`. |
| 8 | **Hard Safety Stop gate (`danger`)** | Replaces/hides ALL DIY repair steps. `#FCEEEE` surface with `1px #B91C1C` border, `22px w700` `"Stop — safety hazard detected"`, specific warning text, triggers `HapticFeedback.heavyImpact()`, and displays tap-to-call buttons for **Rescue `1122`** and **Gas helpline `1199` (SNGPL/SSGC 24/7)** with automatic clipboard copy + SnackBar fallback if no dialer exists. |
| 9 | **Unverified AI fallback** | Displayed ONLY when zero local guides/codes score `>= 0.25`. `#FDF4E7` surface with `1px #B45309` border, bold badge **`"Unverified AI suggestion"`**, numbered AI `fallbackSteps`, and a clear note: `"No bundled local guide matched. Verify carefully or contact a qualified technician."` |
| 10 | **Storage corruption recovery** | Silently resets corrupt/incompatible `SharedPreferences` JSON to `schemaVersion: 1` defaults and shows one calm non-blocking `SnackBar`: `"Saved local data could not be read and was reset."` |

---

## 10. Motion & Haptics Matrix

- **Motion:** Only `AnimatedOpacity` / `AnimatedSwitcher` fades with `Duration(milliseconds: 180)`. If `MediaQuery.of(context).disableAnimations == true`, set duration to `Duration.zero`.
- **Haptics:**
  - `HapticFeedback.selectionClick()`: Ticking/unticking a repair checklist step on `GuideDetailScreen`.
  - `HapticFeedback.mediumImpact()`: Countdown timer reaching `00:00`, and saving/completing a log entry in `"Save / Update log"` bottom sheet.
  - `HapticFeedback.heavyImpact()`: Triggering the red Hard Safety Stop danger gate.
