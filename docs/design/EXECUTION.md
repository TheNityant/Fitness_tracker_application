# Preview redesign and functionality plan

The working source is Fitness_tracker_application only. Habit Tracker stays untouched.

## Direction

Product: approachable movement with private progress and optional company.
Character: steady, companionable, direct.
World: a personal training log, not a marketing landing page.
Moments: actual weekly movement and earned achievements; no invented social proof.
Signature: today has an outlined day marker; completed days have a check.

## Audit and reference use

- Unslop by Damir Sokolovsky (https://github.com/heydamir/unslop), CC BY 4.0: applied its spacing, restrained chrome, sentence-case copy and real-data guidance. Local reference clone stays outside app source.
- Hallmark by Together AI (https://github.com/Nutlope/hallmark), MIT: applied its app-screen redesign/kept-wiring guidance and accessibility floor. HTML/CSS lint cannot certify Flutter's canvas. Do not report its DOM checks as a Flutter pass.
- Astryx (https://github.com/meta/astryx), MIT: public component and theming documentation as reference, not a Flutter dependency.
- 21st (https://21st.dev): public references only. Authenticated MCP was unavailable; user approved the public-reference approach. No claim of MCP tool execution.

Observed problems: repeated oversized cards, tracked uppercase labels, progress headline separated from its evidence, controls competing with copy, no grouped conversation list. Preserve Manrope, dark/lime default, guest persistence, all mutations and privacy/consent text. Introduce compact numeric evidence, coherent selectable themes and grouped conversations. Delete no routes/files.

## Ordered checklist

1. [ ] Restyle shared controls and redesign Progress using genuine history; retain every action.
2. [ ] Persist optional dark accent themes in Settings; keep recruiter lime default and avoid adding onboarding steps.
3. [ ] Review past/current/future days; only current day can start a timer. Manual backdated logs remain explicitly self-reported.
4. [ ] Single-use invitation claims with permanent server membership and clear browser-storage limits.
5. [ ] Crew conversation with member-only access, bounded messages, refresh/error states and deletion/privacy rules.
6. [ ] Two opt-in AI personas, independent contexts and no automatic journal sharing.
7. [ ] Gemini live audio integration with server credentials, bounded sessions, microphone consent, transcripts/context and failure states. Verify protocol with fixtures; live voice remains unverified until credentials and device checks.
8. [ ] Cross-screen regression tests at narrow phones/desktop, enlarged text, keyboard and reduced motion; release compilation and PostgreSQL migration checks.
9. [ ] Exact verification report and local backend instructions. No unconditional/perfect certification: report the checks and remaining limits.

Visual review: widget geometry/behavior checks cover Flutter layout; physical browser/audio checks remain separate. Preview changes are reversible. Required mobile-only frame overrides the references' desktop-dashboard layouts. Existing consent/legal text stays verbatim. No static-copy HTML preview is substituted for the Flutter app.
