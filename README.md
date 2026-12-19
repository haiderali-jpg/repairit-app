# RepairIt

Offline-first Pakistani household and appliance troubleshooting app built in Flutter and Dart (Material 3, Android 7.0+ / API 24+).

## Course Details
- **Course:** `[Course Code - Course Title]`
- **Instructor:** `[Instructor Name]`
- **Semester:** `[Semester / Year]`
- **Department:** `[Department / University Name]`

## Team & Module Ownership

| Team Member | Module | Owned Paths | Responsibilities |
| :--- | :--- | :--- | :--- |
| `[Member 1 - Roll No.]` | Module 1: Engine & Domain Data | `lib/engine/`, `assets/data/`, `test/engine/` | Pure Dart models, safety keyword detector, `ErrorCodeMatcher`, `DiagnosticEngine`, `CostSafetyEvaluator`, 24 guides, 30 error codes, unit tests |
| `[Member 2 - Roll No.]` | Module 2: Services | `lib/services/`, `test/services/` | `AssetRepository`, `MediaService`, `DemoModeService`, `GeminiTriageService`, `StorageService`, `EmergencyCallService`, mocked tests |
| `[Member 3 - Roll No.]` | Module 3: State, UI & Accessibility | `lib/state/`, `lib/ui/`, `lib/app.dart`, `lib/main.dart`, `test/ui/` | `RepairProvider`, `SettingsProvider`, `DESIGN.md` tokens, centralized `app_icons.dart`, 4 tabs + 3 dedicated screens, haptics, countdown timer, 360x800 widget tests |

## Lab PC Setup Instructions

1. Generate the Android Gradle wrapper and Kotlin `MainActivity` (without overwriting existing Dart files):
   ```powershell
   flutter create --platforms=android --org pk.edu.repairit .
   ```
2. Verify our custom permissions and `<queries>` intents remain intact:
   ```powershell
   git diff android/app/src/main/AndroidManifest.xml
   ```
   Ensure the file keeps `INTERNET`, optional `camera` feature, and `<queries>` for `tel:` (`ACTION_DIAL`) and image capture/pick.
3. Open `android/app/build.gradle` (or `android/app/build.gradle.kts`) and configure:
   - `minSdk = 24` (supports older Android lab phones)
   - `targetSdk = flutter.targetSdkVersion`
4. Copy the required static `.ttf` fonts into `assets/fonts/` following [`assets/fonts/README.md`](assets/fonts/README.md).
5. Install dependencies (pin the resolved `flutter_lucide` version in `pubspec.yaml` after `pub get` succeeds):
   ```powershell
   flutter pub get
   ```
6. Run static analysis and tests:
   ```powershell
   flutter analyze
   flutter test
   ```
7. Run the app on an Android phone or emulator:
   ```powershell
   # Offline Demo Mode works with no key
   flutter run

   # Optional: provide a Gemini API key at build time (never commit keys)
   flutter run --dart-define=GEMINI_API_KEY=YOUR_KEY_HERE
   ```

## Emergency Numbers Configured
- **Rescue:** `1122`
- **Gas emergency (SNGPL / SSGC 24/7):** `1199`

## Under-60-Second Live Viva Script
1. **0:00-0:10 (Offline Search & Roman Urdu):** Launch straight into `Diagnose`. Type `pankha` or `bijli` with Wi-Fi off to show instant offline matching against the 24 bundled guides.
2. **0:10-0:22 (Error Code Lookup):** Open `Codes`, enter `e-06` (normalized automatically to `E6`), show Gree/Orient `E6` results and the model-dependent note, then tap into the linked guide.
3. **0:22-0:34 (Photo / Demo Mode Triage):** Open `Start photo triage`, trigger the offline `AC E6` demo scenario to display ranked match percentages and `"Why this matched"` reasoning without needing internet.
4. **0:34-0:46 (Hard Safety Stop Gate):** Run the `Main DB breaker burnt smell` demo scenario to show the red Hard Safety Stop blocking all DIY steps and exposing tap-to-call buttons for Rescue `1122` and Gas `1199` (with clipboard fallback on emulators).
5. **0:46-0:58 (Repair Log & PKR Savings):** In `Settings`, tap `Seed sample log`, switch to `Log`, point to the flat ledger strip showing total estimated PKR saved in `IBM Plex Mono`, tick a step, and demonstrate delete + Undo.
