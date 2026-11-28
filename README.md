# 🛡️ FocusVault — Production-Grade Offline Exam & Productivity Vault

> **100% Offline/Local-First, Modular Android Productivity & Exam-Prep Application for UPSC CSE & GATE Aspirants.**  
> Built with Flutter 3.50.0+ (Dart 3.14+), Riverpod (v2+), Drift SQLite with an Uninstall-Proof Dual-Layer Persistence Engine, and In-App YouTube Focus Player.

---

## 🌟 Key Architecture Highlights

1. **100% Offline & Private (Zero Cloud / Zero Firebase):**
   - Zero telemetry, zero external login servers, zero trackers.
   - All relational data, historical study logs, syllabus progress, and playlists reside on-device.

2. **Uninstall-Proof Local Persistence Engine (`VaultSyncService`):**
   - Standard Android internal storage (`/data/data/`) is wiped on app uninstall. FocusVault overcomes this with a **Dual-Layer Persistence Engine**:
     1. **Live Engine:** High-performance Drift/SQLite relational database for sub-millisecond queries, aggregation, and analytics.
     2. **External Persistent Vault:** Prompts once for Storage Access Framework (SAF) / public Documents folder access (`Documents/FocusVault/`).
     3. **Atomic Rolling Auto-Backup:** Every write/update/delete across ANY module automatically serializes the entire database to `vault_backup.json` (with a rolling `vault_backup_prev.json` safety copy to prevent data corruption).
     4. **Zero-Click Auto-Restore:** If the database is empty upon launching a fresh install or APK update, it automatically loads `Documents/FocusVault/vault_backup.json` and seamlessly restores all historical records!
     5. **Manual JSON Export & Import:** Full control in Settings to export timestamped backups or restore from external JSON files.

3. **In-App Distraction-Free YouTube Player:**
   - Powered by `youtube_player_flutter` (v11+ Native Engine with `YoutubePlayerController.fromVideoId`).
   - Plays videos **directly inside the app** without redirecting to external browsers or the official YouTube app.
   - Playback speed controls (`1.0x`, `1.25x`, `1.5x`, `1.75x`, `2.0x`), +/-10s skip buttons, and automatic resume from `lastPositionSeconds`.
   - Automatic oEmbed title and thumbnail retrieval without requiring a YouTube API key.

4. **Hourly Non-Repeating Kannada + English Bilingual Inspiration:**
   - Bundled with 125+ authentic quotes (Kuvempu, D.V.G.'s *Mankuthimmana Kagga*, Basavanna & Sharana Vachanas, Swami Vivekananda, Dr. B.R. Ambedkar, Sir M. Visvesvaraya, APJ Abdul Kalam, Chanakya, and deep discipline canons).
   - Shuffled non-repeating queue persisted across app restarts, advancing once per wall-clock hour.

5. **Pure AMOLED Dark Mode Design:**
   - `#000000` deep black background for maximum OLED battery savings during 10+ hour study days.
   - High-contrast accents: Electric Amber (`#FFB74D`), Neon Cyan (`#00E5FF`), Vivid Emerald (`#00E676`).
   - Clean Unicode support for Kannada Noto Sans typography.

---

## 📂 Feature Modules (`lib/features/`)

```
lib/
├── core/
│   ├── database/              # Drift tables, AppDatabase, DatabaseService
│   ├── models/                # Typed domain models (JSON serializable)
│   ├── storage/               # VaultSyncService (Uninstall-proof engine)
│   └── theme/                 # AMOLED Dark theme & Typography
├── features/
│   ├── bilingual_quotes/      # Hourly non-repeating Kannada+English quotes banner
│   ├── daily_planner/         # Date-indexed to-do list with carry forward
│   ├── dashboard/             # Home screen, dual countdowns, active slot, KPIs
│   ├── gs_syllabus/           # UPSC GS 1–4 tracker (33 core chapters)
│   ├── settings/              # Manual backup/restore & storage controls
│   ├── study_tracker/         # Pomodoro engine, stopwatch, 365-day heatmap
│   ├── timetable/             # Switchable schedule templates ("Dr. AIT Weekday")
│   └── yt_focus_vault/        # Distraction-free in-app YouTube player & playlists
└── main.dart                  # App bootstrap, Riverpod ProviderScope
```

### Module Breakdown

| Module | Purpose & Core Capabilities |
| :--- | :--- |
| **`study_tracker`** | • Stopwatch & Pomodoro Timer with presets (50/10 Coding/Math, 35/5 CA Chunk, 25/5 NCERT, custom).<br>• Pre-seeded subjects (UPSC CA, UPSC GS, GATE Math, AI/ML, Dr. AIT, YouTube Content).<br>• Optional link to UPSC GS chapters for automatic time accumulation.<br>• Permanent study session history and GitHub-style 365-day consistency heatmap. |
| **`gs_syllabus`** | • Pre-seeded 33 core chapters across GS-1 (9), GS-2 (9), GS-3 (8), GS-4 (7).<br>• Track status (`notStarted` 0%, `ncertDone` 25%, `standardDone` 60%, `mastered` 100%).<br>• Revision counters, study time accumulation, and quick "Start Pomodoro" deep-link. |
| **`daily_planner`** | • Date-indexed (`YYYY-MM-DD`) task management.<br>• Horizontal date strip + full calendar picker.<br>• High/Medium/Low priority tags, subject tagging, and 1-tap "Carry Forward Incomplete Tasks" action. |
| **`timetable`** | • Switchable templates ("Dr. AIT Weekday", "Weekend Deep Study", "Semester Exam Mode").<br>• Pre-seeded Dr. AIT Weekday schedule (06:30 to 23:30 in 10 time blocks).<br>• Real-time highlight of current slot with quick start button on Home Dashboard. |
| **`yt_focus_vault`** | • Study playlists with automatic YouTube oEmbed metadata lookup.<br>• In-app playback with native controls, speeds, and resume position.<br>• Clean two-tab separation: **"To Be Watched"** and **"Watched"** with auto-move at 90% completion. |
| **`bilingual_quotes`**| • Top banner showing motivational quote in Kannada Unicode script + English translation.<br>• Shuffled non-repeating queue, hourly rotation, and manual refresh option. |

---

## ⏱️ Dual Countdown Engines

- **GATE 2029 (3rd Yr):** Target date: February 3, 2029.
- **UPSC CSE 2030:** Target date: May 26, 2030.

Both countdowns are computed in real time from wall-clock date and displayed as high-visibility chips on the Home Dashboard.

---

## 🚀 GitHub Actions CI/CD (`.github/workflows/android-apk.yml`)

FocusVault is configured with automated CI/CD compiling a release APK on every push to `main`:

```yaml
name: Build & Release Android APK

on:
  push:
    branches: [ main ]
  pull_request:
    branches: [ main ]
  workflow_dispatch:

jobs:
  build-apk:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with:
          distribution: 'temurin'
          java-version: '17'
      - uses: subosito/flutter-action@v2
        with:
          channel: 'stable'
          cache: true
      - run: flutter pub get
      - run: dart run build_runner build --delete-conflicting-outputs
      - run: flutter build apk --release
      - uses: actions/upload-artifact@v4
        with:
          name: focusvault-release-apk
          path: build/app/outputs/flutter-apk/app-release.apk
```

---

## 🛠️ Local Build Instructions

```bash
# 1. Clone the repository
git clone <repo-url>
cd prep_app

# 2. Get dependencies
flutter pub get

# 3. Generate Drift code
dart run build_runner build --delete-conflicting-outputs

# 4. Run on an Android device or emulator
flutter run

# 5. Build release APK
flutter build apk --release
```

Output APK will be generated at:
`build/app/outputs/flutter-apk/app-release.apk`
