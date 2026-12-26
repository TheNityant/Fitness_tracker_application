# RepTogether

**Small moves. Your people.** A mobile-first fitness companion for beginners, built with Flutter and Spring Boot.

The challenge explicitly requires **mobile layout only, including on a laptop**. The app stays within a 440 px frame, with motion reduced when the platform requests it. It supports guest access, weekly commitments, a session timer, manual activity logging, private long-form reflections, progress history, and shared crews in API mode.

## Run immediately on Windows

Use Flutter **3.41.5** (Dart 3.11). Update your existing fitness checkout first:

```powershell
git switch main
git pull --ff-only origin main
```

From the repository root:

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

For the step-by-step public API build, static Vercel preview commands and AWS backend sequence, see [the launch runbook](docs/LAUNCH.md). The CI workflow can compile a connected release using its `api_base_url` manual input or public `API_BASE_URL` repository variable. Without either, the artifact is offline. It now includes a folder-specific static Vercel configuration; only deploy an artifact from a successful run.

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

## Preview themes, crew conversations and companions

Settings keeps the required Original dark/lime theme as default, with optional Pink, Blue, Purple and Mono accents. The choice persists for each guest space. Today lets you review days without starting a workout in the past/future. Timed logs are validated as today-only; manual history remains explicitly self-reported.

Two guest spaces in Settings let you try a crew without passwords. Both are accessible to whoever uses that browser, and clearing browser storage loses guest access. This is persistent local storage, not a recoverable account system.

Crew invitations are single-use. After one new member joins, their membership persists on the server and a new invitation is created for the next friend. A retry by the same joined guest is safe. Refresh/copy from the member's app to get the current unused code. Crew conversations are available to current members only, show the latest 50 messages, update every five seconds while open, and support deleting your own messages. Leaving a crew removes access; deleting a guest removes their messages. This is not an end-to-end encrypted messenger. No private reflections enter the conversation feed.

Milo (movement/motivation) and Sage (rest, sleep and everyday food) are clearly identified AI companions. Each has independent opt-in consent and saved history. Find them in Crew or Settings. They never receive reflections or crew messages automatically.

### Local Nebius text setup

The text fallback is **Nebius Token Factory**, using the exact model `nvidia/Nemotron-3_5-Lightning`. Gemini is no longer a text provider. With no COMPANION primary configured, Nebius handles all text replies.

In the backend terminal (JDK 21):

```powershell
$env:NEBIUS_API_KEY="YOUR_NEBIUS_TOKEN_FACTORY_KEY"
$env:NEBIUS_MODEL="nvidia/Nemotron-3_5-Lightning"
$env:NEBIUS_URL="https://api.tokenfactory.nebius.com/v1/chat/completions"
cd backend
.\mvnw.cmd spring-boot:run
```

The model and endpoint above are also the defaults. This requires a Nebius **Token Factory API key**, not an NVIDIA-hosted API key or Nebius Cloud IAM token. Keep it server-side and never commit it or put it in Flutter. Check that the model is available to your account.

Run the frontend in another terminal:

```powershell
cd app
flutter run -d edge --web-port 5300 --dart-define=API_BASE_URL=http://localhost:8080/api
```

Open Milo or Sage and enable that conversation. Each retains its separate saved context and consent. Existing histories are preserved. Requests explicitly use nonstreaming chat completions and disable thinking for the selected Lightning model; only the answer content is used.

### Optional primary and Nebius fallback

COMPANION_API_KEY, COMPANION_MODEL and COMPANION_URL still configure an optional primary (OpenRouter or another compatible endpoint). When it is present, a 429, 5xx or network/timeout failure can make **one** Nebius fallback request using the same system prompt and full saved context. Primary success makes no fallback call. Authentication/permission errors and malformed requests do not silently change providers. If Nebius also fails, the request returns an error without appending a fabricated conversation turn.

To use Nebius exclusively after previously setting NVIDIA/OpenRouter variables, remove COMPANION_API_KEY and COMPANION_MODEL from the backend process environment and restart. The companion request budget allows time for the two bounded attempts. Provider labels identify the configured primary/fallback chain, not a claim about which service generated a particular earlier reply.

### Live voice conversations

AssemblyAI streaming transcription → saved conversation + Nebius reply → AssemblyAI streamed speech is implemented for the web. Set ASSEMBLYAI_API_KEY on the backend; AWS secret/deployment steps are in [docs/ASSEMBLY_VOICE.md](docs/ASSEMBLY_VOICE.md). No speech API key belongs in Flutter or Amplify frontend variables. AssemblyAI takes priority when configured; optional Gemini Live remains available when AssemblyAI is unset.

Open Milo or Sage, enable the conversation and choose Start voice conversation. Grant microphone permission. Read last reply speaks without recording. End voice releases microphone, sockets and queued audio; route disposal also ends the call. Each persona retains its own saved context. Calls last up to five minutes with a ten-second issuance cooldown. Text/context limits still apply. Interrupted replies may remain saved even if playback was cut short. Native apps currently get text only.

Microphone capture requires HTTPS or localhost and a supported Web Audio browser. Automated fixtures cover tokens, audio conversion, duplicate transcript handling and cleanup. Real account access, speech quality, mobile playback and actual interruption must still be tested with credentials; CI does not make paid live calls.

Duration presets are 5/10/20 for convenience. Custom time accepts positive whole minutes within the database integer range (2,147,483,647), with no 60/180-minute product cap. Forward Flyway migrations update existing databases without editing the original migrations.

The design execution/verification checklist and source credits are in docs/design/EXECUTION.md. Astryx and 21st public references informed the design; no authenticated 21st MCP access or React-component installation is claimed.

## Review fixes: controls, conversations and profiles

Wrapped movement/time choices now have explicit row spacing on onboarding, preferences and manual logging. Settings and Edit preferences have a fixed Back to app action; leaving without saving discards form edits. Theme changes still save immediately. The second guest switch is under **Settings → Preview tools**; it is a review utility, not an account login.

A second workout on the same day is supported intentionally. It adds minutes and a session, but only one movement-day credit. Today labels the action as another session after a log. Saving an identical manual movement/date/duration asks you to confirm it was a separate workout; retries of the same request remain idempotent.

Crew, Milo and Sage use distinct quiet, nonmoving conversation wallpapers. Your messages align right with an accent tint; replies align left. Your crew messages have **Message options → Delete message**, with confirmation. Deletion removes that message for the crew. These are shared server records, not end-to-end encrypted messages.

The crew creator can **Delete crew for everyone**, removing its messages/invites/memberships while preserving each person's private activities/reflections. Other members can leave. Ownership transfers to the earliest remaining member when an owner leaves or deletes their profile. Creating/joining another circle now preserves the existing membership. Existing crews without creator records assign ownership to their earliest current member during migration. An empty crew is automatically deleted.

**Settings → Change profile photo** opens the photo page. On the web, JPEG/PNG/WebP files under 8 MB are square-cropped/re-encoded locally to a 256 px JPEG. The server validates size/type/dimensions and re-encodes it again. Only the thumbnail is persisted; crew members can see it. Remove photo restores initials. Photos are never included in companion prompts. The browser file-selection/cancel flow still needs a device check; CI does not certify an actual file-picker interaction.

## Enable Milo and Sage

Run API mode and configure a backend text provider using the Nebius instructions above. Open **Crew → Milo (AI) → Allow AI conversation**, then return and enable **Sage (AI)** in the same way. Both can stay enabled, with separate histories and consent; enabling one does not silently enable the other. Type into the composer. Voice controls appear when AssemblyAI and a text provider are configured, or optional Gemini Live is configured. With AssemblyAI, replies use the same saved-context text provider as the composer. Restart the backend after changing its environment.

A root `.env` is read by Docker Compose; `mvnw spring-boot:run` does not automatically load that file. For Maven, set the variables in the same PowerShell terminal used to start the backend, or configure the IDE run environment. Keep keys off Git and out of Flutter.

### Alternative direct NVIDIA primary (optional)

The OpenAI-compatible text adapter can use NVIDIA's hosted endpoint. In the backend terminal:

```powershell
$env:COMPANION_API_KEY="YOUR_NVIDIA_KEY"
$env:COMPANION_MODEL="nvidia/nemotron-3.5-lightning-30b-a3b"
$env:COMPANION_URL="https://integrate.api.nvidia.com/v1/chat/completions"
cd backend
.\mvnw.cmd spring-boot:run
```

Use a model your account can access; the identifier above is an official NVIDIA example, not a promise of account entitlement. The UI identifies the NVIDIA endpoint correctly. Server fixtures verify bearer authentication and complete stored user/assistant turn forwarding; no real NVIDIA request was made. This optional primary takes precedence over Nebius and uses Nebius as the configured fallback for transient failures. Gemini Live remains a separate optional voice path.

### Speech and deferred image analysis

AssemblyAI handles speech only; Nebius Lightning supplies reasoning and the application supplies saved conversation context. See docs/ASSEMBLY_VOICE.md for setup and live acceptance checks.

Some Nemotron **vision-language** variants accept image content; a text-only model does not gain vision because its API is JSON. A later opt-in label-reading feature should use a supported vision model, bounded image uploads, explicit provider sharing and user confirmation of serving sizes/label values. Image-based calorie estimates, food-safety verdicts and exercise-form diagnosis are not implemented. They would broaden this beginner consistency/community submission substantially. Profile-photo upload is separate and never calls a vision model.

Official references checked 25 December 2026:
- https://build.nvidia.com/nvidia/nemotron-3.5-lightning-30b-a3b/apireference
- https://docs.nvidia.com/nim/vision-language-models/1.3.0/examples/llama-nemotron-nano/api.html
- https://www.assemblyai.com/docs/faq/do-you-offer-voice-to-voice-or-text-to-speech-tts

## Automatic deployment and frontend review

The workflow can deploy from `main` after both test jobs pass: API image → Supabase migration → existing AWS Lambda function → readiness/CORS check → static Vercel release. Both deployment jobs are disabled until their account setup and enable variables are configured. See [automatic release setup](docs/LAUNCH.md#8-automatic-releases-from-main). Passing CI is not a claim that a public URL exists.

The current screen-by-screen frontend assessment, priorities and public-device acceptance checklist are in [UI_REVIEW.md](docs/UI_REVIEW.md). No major UI rewrite is introduced during deployment setup.

Nebius references: https://docs.tokenfactory.nebius.com/quickstart and https://github.com/nebius/token-factory-cookbook/tree/main/models/nemotron. The exact requested ID is `nvidia/Nemotron-3_5-Lightning`; casing and the underscore are intentional. No live Nebius inference was performed during this change.


## Current cloud route: Lambda + Supabase

Use [LAMBDA.md](docs/LAMBDA.md) for first-time setup. It preserves the Java backend and Flutter frontend; Lambda uses the separate Dockerfile.lambda/profile, while Supabase supplies a private PostgreSQL schema. It needs packaging, connection settings, migrations and account configuration—not a complete business-logic rewrite, and not zero changes. No cloud resources have been created.

The new `/api/ready` endpoint checks database/schema access; `/api/health` remains process liveness. Lambda disables per-cold-start migrations. Apply migrations with the verified JAR's `--migrate-only` mode before switching code, then apply `infra/supabase-private.sql`. Do not use the Habit Tracker database. For this bounded preview use Supabase's Session pooler (5432); do not silently substitute transaction pooling.

All-AWS deployment: see [Amplify + Lambda guide](docs/AMPLIFY.md). This supersedes the Supabase/Vercel route when using the Amplify database.

## Circles and chat update

Conversations now lead the Circles tab. Multiple circles are preserved, with invites/sharing/leave/delete in conversation menus; activity updates appear in chat. Explicit @Milo/@Sage mentions, thumbnail attachments, reply forwarding, quiet polling and composer microphones are covered in [docs/CIRCLE_CHAT.md](docs/CIRCLE_CHAT.md). Photos are saved but not interpreted by Lightning. Deploy the fresh backend image and V8 migration before reviewing these features.
