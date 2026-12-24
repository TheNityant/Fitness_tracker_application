# RepTogether

**Small moves. Your people.** A mobile-first fitness companion for beginners, built with Flutter and Spring Boot.

The challenge explicitly requires **mobile layout only, including on a laptop**. The app stays within a 440 px frame, with motion reduced when the platform requests it. It supports guest access, weekly commitments, a session timer, manual activity logging, private long-form reflections, progress history, and shared crews in API mode.

## Run immediately on Windows

Use Flutter **3.41.5** (Dart 3.11). From the repository root:

```powershell
cd app
flutter pub get
flutter run -d edge --web-port 5300
```

This starts **local demo mode**. Your own logs persist in this browser. Crew shows an honest empty state; local mode does not share data with another device. No production Habit Tracker API or database is used.

## Run real shared crews

Start the backend in another terminal with JDK **21** and Maven 3.9+:

```powershell
cd backend
.\mvnw.cmd spring-boot:run
```

The default local backend uses a persistent H2 file in `backend/data`. No external database or API key is required. On macOS/Linux use `sh mvnw spring-boot:run`.

Then run Flutter:

```powershell
cd app
flutter run -d edge --web-port 5300 --dart-define=API_BASE_URL=http://localhost:8080/api
```

Use a normal and an incognito browser window to create two guests. Create a crew in one, copy its invitation and join in the other. Log an activity and refresh the other window. Reflections never enter the crew feed. Crews hold up to 8 people. Guest access is stored in the browser; clearing its storage loses access. The profile menu lets you edit goals/preferences without losing history or delete your data. Progress includes a copyable weekly recap and milestones derived from real history. Reflections are excluded from recaps.

Local-demo records and API-mode records have separate storage. They do not silently migrate. The backend has no password accounts or health-provider connection.

## PostgreSQL with Docker

Copy `.env.example` to `.env`, choose a strong local database password, then:

```powershell
docker compose up --build
```

Flyway creates the schema. PostgreSQL data persists in the named volume; `docker compose down -v` deletes that volume. The database port is not exposed publicly.

## Verify and build

```powershell
cd app
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn
cd ../backend
.\mvnw.cmd verify
```

Release web files are in `app/build/web`. Serve the folder over HTTP, rather than double-clicking index.html. For connected release builds add `--dart-define=API_BASE_URL=https://YOUR_API_DOMAIN/api`. Do not place secrets in a dart-define: browser builds expose their configuration.

The GitHub Actions workflow runs Flutter analysis/tests/release compilation, backend behavior tests, and a real PostgreSQL migration smoke test. See the current Actions run before treating a commit as verified.

## Android

Web is the assignment target; no APK is needed. Android scaffolding from the reference remains for later mobile work. Run `flutter create --platforms=android .` if wrapper scripts need regeneration, review the generated diff, accept Android licenses, then use `flutter run -d DEVICE_ID`. The backend is separate from Android's Gradle/JDK setup. APK signing and device testing are not part of the web-release verification.

## Project map

- `app/lib`: typed models, API adapter, single app store and mobile UI.
- `app/test`: progress rules, persistence, duplicate retry and mobile/frame checks.
- `backend/src`: session ownership, activities, crews, JDBC and migrations.
- `docs/PLAN.md`: implementation scope, acceptance checks and remaining launch work.
- `docs/LAUNCH.md`: Flutter/Vercel and AWS release procedure.
- `docs/AI_NOTES.md`: actual AI use, limitations and interview explanation.
- `SOURCE_REFERENCE.md`: original snapshot and reuse record.

## Product rules

Weekly progress counts distinct movement days, capped at the chosen weekly goal. Additional sessions still contribute to personal activity/minute totals. Crew credits follow the same cap, using a Monday-to-Sunday challenge in the crew creator's chosen time zone; logged dates use each profile's chosen zone. The current day streak stays active through yesterday until today is completed. Lifetime best is computed from actual history. A gap of three days offers a shorter comeback session without erasing history.

Manual logs are self-reported. The timer saves elapsed whole minutes, never the planned duration, and supports pause/resume. Activities are general suggestions, not medical advice. There is no exercise detection, wearable sync, calorie estimation or AI-generated exercise plans.

## Privacy and launch limits

Guest bearer tokens are random and stored hashed on the server. Use HTTPS outside localhost. Reflections are private; crew members see names and activity summaries. Data can be deleted from Settings. Guest sessions currently have no recovery or automatic expiry; do not present this MVP as a production health-record service. The API includes bounded per-instance request limits (20 guest creations/hour and 120 writes/minute per remote address by default). Before public launch, configure distributed edge rate limits, retention, backups, monitoring, a privacy notice, and appropriate security headers; see `docs/LAUNCH.md`.

Manrope is bundled for predictable first load and offline rendering. Its SIL Open Font License is included in `app/assets/fonts/OFL.txt`.

## Attribution

Started from Nityant Tiwari's Habit Tracker `updates` snapshot, imported intact before cleanup. Reworked for the fitness challenge. Original repository was not modified. All source is in this repository; no license for third-party distribution is implied beyond the applicable original/third-party terms.

Manual logging supports dates within the previous year through today in your selected time zone. Profile edits affect future logs; existing recorded calendar dates are preserved. Retiring the last membership also retires the empty crew invite.

Custom movement names (up to 20 characters) and positive whole-minute planned durations are available in onboarding and preferences. Custom timers use general pacing cues, without exercise-specific instructions. Weekly goals remain 1–7 days.

## Guest spaces and AI companion

Settings offers two guest spaces for trying a shared crew without login. Create each guest and use a crew invite between spaces, or use separate browser profiles for independent devices. Both spaces on one browser are accessible to whoever uses it; this is not a password-protected account switcher. Each space retains its own guest token, activity history and server-side AI consent/conversation.

Crew includes a clearly labelled AI companion. It is opt-in and configured on the backend only:

```text
COMPANION_API_KEY=<OpenRouter API key>
COMPANION_MODEL=<chosen chat-capable model slug>
```

The default endpoint is https://openrouter.ai/api/v1/chat/completions. COMPANION_URL is a server-only override used for integration tests. Model availability and cost depend on your chosen provider/model. Do not put keys in Flutter, Git or browser storage. No live provider was called during implementation; CI uses a local HTTP stub. An unconfigured backend honestly reports unavailable.

Only chat text is sent to the provider, with all saved prior turns. Activity history, reflections and crew details are excluded. Messages are limited to 2,000 characters and a conversation to 60,000 characters of context; a full conversation asks to clear/start fresh rather than silently dropping earlier turns. Clear deletes stored conversation and disables consent. Provider-side retention follows that provider's policy. Deleting the guest cascades conversation deletion. Disabling consent stops new calls while preserving history. Replies are general wellbeing suggestions, not medical or diet prescriptions. Configure provider budget/rate limits before public use.

Live voice, speech input and audio playback are not implemented. The chat has no pretend microphone control. The Sound plugin available in ChatGPT does not expose a runtime integration to this deployed application; this release remains text-only.

Duration presets remain 5/10/20 for convenience. The custom field accepts positive whole minutes within the database integer range (2,147,483,647); no 60/180-minute product cap remains. A forward migration updates existing databases without editing earlier Flyway migrations.
