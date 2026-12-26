# Circles and conversation polish

## Placement and behavior

Circles replaces the visible Crew label. Conversations lead the page; compact create/join actions follow, then a smaller shared-progress and member section. Existing eight-person membership enforcement is unchanged, but it is not advertised in the creation card. A new circle shows its invitation once in a confirmation dialog. Current invites, activity sharing, leave and owner-only deletion are in its conversation menu. Invites remain single-use and rotate after joining.

V8 preserves legacy memberships in circle_memberships. The old memberships table becomes only a selected-circle pointer. Creating or joining another circle retains existing memberships, ownership and conversation access. Explicit circle IDs are authenticated on every chat read/write and destructive operation, so two tabs do not accidentally send to the selected circle in another tab. Leaving/deleting a circle keeps other circles, workouts, reflections and private AI histories.

Activity messages are generated from current records, with weekly movement-day progress, rather than persisted as duplicate chat messages. Only current members with activity sharing enabled appear. Reflections never appear. Removing an activity removes its chat update. Pausing sharing hides activity messages and removes that member's contribution/target from the shared total; personal progress is unchanged. Existing history is visible to current members, consistent with the original sharing behavior.

## Conversations

Background polling remains every five seconds while the chat is active. It does not show progress bars, disable the composer or scroll an unchanged history. Sending shows an in-place pending bubble; failed sends retain their original immutable payload and message ID for retry. Private AI requests show a thinking label rather than a page refresh bar. Home refresh reads independent resources in parallel. Network latency still exists; no instant-delivery or real-time push claim is made.

@Milo / @Sage requests require a confirmation before provider sharing. Only the requesting member's explicitly tagged messages and the matching companion's replies in that circle form AI context. Other members' chat, private AI chats, activities and reflections are excluded. Replies are visibly AI-labeled and shared with circle members. Context is bounded at 60,000 characters without silent truncation. Retries do not generate a duplicate reply after a committed send. Forwarded text is literal; forwarding an @mention never invokes an AI companion.

Private AI controls move into its menu: privacy, turn off, clear and read last reply. The mic sits beside the composer and starts the existing voice conversation. The Circle mic performs AssemblyAI live dictation into the draft, up to one minute; the user reviews and sends it. It is not a stored audio voice note or a group audio call. Actual microphone/provider access still needs a live device test with the configured speech secret.

## Photos and sharing

Chat attachments are small JPEG thumbnails: JPEG/PNG/WebP inputs under 8 MB are fitted inside 256 pixels without cropping, re-encoded, stripped of source metadata, validated/re-encoded again on the server and capped at 90,000 characters. This keeps Lambda response payloads bounded; full-resolution media/object storage is not implemented. Circle history returns up to 40 text/photo messages and 10 activity updates. Private AI photo storage is bounded at two million characters per conversation. Clearing/deleting a chat message removes its attachment.

Lightning remains the sole configured text model. Photos in private AI chats are saved but **never sent for image interpretation**. The UI explains this before first attachment, and the model receives only a textual notice that the image is unavailable. No calorie, food-safety or posture verdict is inferred from a photo. Profile photos stay excluded. A later vision model still requires a separate decision.

Message options can forward a selected message/AI reply to a chosen circle after confirmation; only the selected content is shared. Forwarding does not share the rest of the private history.

## Rollout and checks

Publish a fresh backend image with the existing GitHub image-publisher workflow, which applies V8, then deploy that image through tool/amplify-release.sh. Redeploy Amplify main. Keep the speech-secret ARN configured as described in ASSEMBLY_VOICE.md. No additional AI provider key is required for mentions or attachments.

The frontend falls back to the old single-circle listing if /circles returns 404, hides unsupported photo/dictation controls, and refuses to replace an old-server membership by creating another circle. The new backend should nevertheless be deployed before reviewing the new functionality.

Coverage includes legacy membership migration, multi-circle isolation/ownership, shared activity deletion/privacy, explicit mention consent and context isolation, image validation/provider exclusion, duplicate send behavior, quiet polling and 320-pixel composer layout. CI also builds Flutter web, tests PostgreSQL migrations and smoke-tests the packaged Lambda-profile API. Paid speech calls and actual mobile file/microphone permissions require live acceptance.
