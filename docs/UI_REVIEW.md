# Frontend review for the submission

Reviewed 25 December 2026 against the Flutter source at 2401b42 and the actual CI widget captures for Today, Progress, Crew, Settings, preferences and conversation layout. This is a design/interaction assessment, not a claim of browser performance, live audio quality, user research or measured retention. Keep the required mobile-only frame, default palette, Manrope, existing mutations and privacy rules.

## Overall judgement

The interface is coherent and usable enough to move into public acceptance. Its weakest point is repeated presentation: many sections share the same bordered card, muted explanatory text and motivational wording. More decoration alone will not create a more distinctive product. The strongest next improvements are clearer completed-workout states, more informative progress, a quieter chat header and fewer competing secondary actions. Deployment and a real two-browser walkthrough take priority over a last-minute theme rewrite.

## Screen-by-screen decisions

| Area and evidence | User consequence | Recommended next refinement | Timing |
| --- | --- | --- | --- |
| Today: start action is prominent, week/date markers and count share one card | The primary loop is clear; selecting an old date correctly removes the timer action | After a workout, lead with today's actual sessions/minutes and a secondary Add session action. Keep the weekly day credit explicit. Never imply another session earns another day. | Next small UI iteration |
| Today: a guidance card repeats the selected movement and duration | Helpful initially, repetitive on daily use | Compress familiar guidance into an expandable row after the first completed session. Keep manual logging visible and labelled. | After public acceptance |
| Progress: four totals, recap, milestones and history stack vertically | Useful evidence, but users must scroll before seeing recent entries | Show a seven-day activity strip and most recent entries before the longer milestone list. Use only real logged days/minutes and label self-reports. Do not add a chart for empty history. | Next small UI iteration |
| Progress: all earned/unearned milestones occupy similar visual weight | The next achievable step is hard to spot | Feature one next milestone with a real remaining count; put earned milestones in a compact expandable collection. Keep streak gaps nonpunitive. | After deployment |
| Crew: conversations and actual group progress are separate sections | The distinction is honest, but returning users may want a direct chat entry | With membership, show the crew conversation first, then Milo/Sage as optional entries; retain distinct AI labels. Give new solo users one clear choice to start a crew or open a companion. | Next small UI iteration |
| Chat: sent/received bubbles and quiet wallpapers now distinguish speakers | Conversation is more readable than the earlier flat transcript | Reduce the always-visible introductory copy after consent; keep a persistent AI identity badge and a Privacy/details disclosure. Keep consent, provider sharing and clear/delete discoverable. | After live provider test |
| Settings: persistent back action, photo row, themes, preview tools and privacy sections | Saving is no longer required to escape; reviewer utilities are less prominent | Keep everyday preferences and appearance first; move preview utilities last or behind an explicit preview configuration for a public pilot. Do not remove guest-access limitations from privacy information. | Submission polish |
| Preferences/manual logs: wrapped chips now have 12px row spacing | The reported touching rows are fixed | Keep a common section-spacing scale. Check custom 20-character labels and large durations at 320px, keyboard-open and enlarged-text states on a real phone. Avoid fixed-height forms. | Public acceptance |
| Photos: separate page with upload/removal and sharing explanation | Personalization has a clear location without lengthening onboarding | Consider an adjustable crop preview later. Current square crop should be explained; keep initials when no image exists. | Later |
| Visual character: dark surfaces, accent themes, shared radii and typography | Consistency is good; repeated cards make the screens feel templated | Reserve the strongest accent for the next useful action. Use spacing, dividers and typography for secondary groups instead of putting everything inside a glowing panel. Replace repeated motivational phrases with concrete labels. | Incremental, after hosting |
| Motion: simple navigation and static chat wallpapers | Low distraction; adding particle loops could worsen scrolling and video capture | Use short one-off transitions only for completion, saved state and route entry. Respect reduced-motion settings. Assess smoothness in a release build on the user's devices. | After deployment |

## What to retain

- Immediate guest onboarding, one clear daily start, editable goals and 1–7 movement days.
- Explicit additional-session handling, retry idempotency and one movement-day credit per date.
- Real crew membership/invites and AI identities; no invented activity or leaderboard pressure.
- Private reflections excluded from social recaps, crew chat and AI by default.
- Phone-width navigation/routes on desktop and accessible scrolling on short/enlarged-text screens.

## Submission acceptance order

1. Deploy the existing verified build and API; check origin/CORS and persistence.
2. Review 320/360/390px widths, keyboard-open states and desktop framing on actual browsers. Inspect all five accents, long custom movement names, long messages and reflections.
3. Use two browser profiles to create/join a crew, message, delete an owned message, leave and delete a crew with appropriate authorization. Verify personal history survives crew deletion.
4. Configure the intended model, test both companions and real audio permission/cancel/playback. Test image picker upload/cancel/removal independently of AI.
5. Record a concise demo of the actual working flows. Do not substitute an animated mockup for the public application.

Do not add food-safety judgements, exercise-form diagnosis, a second speech stack or a full visual rewrite before these checks. Those expand the product and the failure surface without proving the assignment's beginner movement/community loop.

## Executed journey polish

Completed-day state now leads with actual minutes/sessions and one day credit; starting another session is secondary. Familiar guidance collapses after success, with separate manual logging retained. Progress starts with a week-to-date insight and next milestone, followed by the three latest activities; full history is explicitly expandable. Totals, recap and earned collection follow. Crew choices/membership precede optional companions. A fixed weekly participation goal uses real current member credits and requires at least two members for shared completion; no invented friend activity, extra logging or leaderboard. Its membership-relative rule is explained in the UI. Week comparisons cover equal elapsed weekdays and count distinct dates.

This is a fixed shared goal, not a configurable challenge system or proof of retention. Source/widget acceptance does not replace live cross-device, voice, accessibility and provider checks. All-AWS deployment instructions are in AMPLIFY.md; earlier hosting references describe prior plans.

## Companion and motion pass

The user explicitly chose Lightning-only text and deferred image interpretation. No image button, vision model or provider substitution is introduced. Chat has editable starter prompts and a compact AI identity plus expandable privacy details. User-requested background points drift by at most seven logical pixels during a single 1.8-second entrance and then stop; reduced-motion uses a static field. Paint is isolated and noninteractive. Product direction: calm, encouraging movement; the signature remains real weekly participation, not decorative effects.

Design references consulted: Unslop by Damir Sokolovsky (@heydamir), https://github.com/heydamir/unslop (CC BY 4.0), and local Hallmark guidance. Their web/CSS tooling is not proof of Flutter accessibility or render correctness. 21st.dev/Astryx were not available as connected tools. No full-app certification or live AI-image capability is claimed.
