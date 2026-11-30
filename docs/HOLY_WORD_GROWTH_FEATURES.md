# Holy Word NGN — Bible Study & Spiritual Growth Feature Plan

## Product decisions
- Guided and user-created Bible reading plans.
- Chapter-level and verse-level reading progress.
- Offline-first reading history and saved study data.
- Bible bookmarks, highlights, verse comments, and collections.
- Bible search across locally bundled translations and available downloaded content.
- Original Holy Word NGN study library authored and maintained by authorized administrators.
- Audio Bible reading using device text-to-speech as the initial implementation, with translation/content licensing checked before speech output.
- Private personal prayer journal and optional local reminders.
- Four Android home-screen widgets: Daily Devotion, Scripture of the Day, Bible Reading Progress, and Prayer Reminder.
- Community expansion remains out of scope for this phase.

## Existing architecture observed
- Flutter application.
- Supabase is already initialized and used for administrator authentication and ministry content.
- Bible text is bundled locally and accessed through BibleRepository.
- SharedPreferences and SQLite are already dependencies; local notes currently use SharedPreferences.
- Android home-screen widgets use the home_widget package and a shared HomeScreenWidgetService.
- The current AdminDashboardPage checks membership in admin_members and already manages ministry content.

## Proposed feature modules

### 1. Bible reader enhancements
- Persist bookmark/highlight records by canonical book/chapter/verse reference, never by translation-specific text.
- Support chapter completion and verse completion independently.
- Keep completion records idempotent and timestamped.
- Add a clear manual completion action; merely opening a chapter must not mark it read.
- Preserve all records when switching translations.
- Provide local search over bundled Bible data; do not require network access for local translations.

### 2. Reading plans and progress
- Guided plans are admin-published templates with schedules and passage assignments.
- Personal plans are created and owned by the local user.
- Track plan enrollment, current schedule day, completion state, pause/resume state, and history.
- Support chapter and verse granularities.
- Calculate progress from completed passage units rather than a manually editable percentage.
- Calendar and streaks use the device's local date and avoid counting duplicate completions twice.

### 3. Original Bible Study Library
- Admins create and edit original study entries in the Admin Dashboard.
- Content structure: book/chapter/verse range, title, overview, historical/context notes, verse explanations, cross references, practical application, reflection questions, author/editor, publication status, and timestamps.
- Draft, review, publish, unpublish, and schedule states.
- Users can read published studies offline after a successful sync/cache.
- Do not scrape or redistribute copyrighted commentary. Imported historical sources require a documented rights review and attribution.
- AI-generated drafts must remain unpublished until reviewed and approved by an authorized editor.

### 4. Audio Bible
- Initial reader uses platform text-to-speech for Bible text only after checking the relevant translation's licence and terms.
- Playback controls: play/pause, stop, previous/next chapter, speech rate, and remembered position.
- Background playback and lock-screen controls require platform audio-session implementation and device testing.
- Clearly label synthetic narration; do not present it as a human-recorded audio Bible.
- No audio downloads in the first release; this avoids unnecessary storage and licensing complexity.

### 5. Personal Prayer Journal
- Private local-first entries with title, body, category, created/updated timestamps, optional reminder, and optional answered status/date.
- Local notifications are opt-in and user-configurable.
- Prayer journal content must not be exposed to administrators or community members.
- Provide export/backup and deletion controls before enabling optional cloud sync.

### 6. Widgets
- Daily Devotion: preview only, with reliable tap-through to the full devotion; support Android widget resizing where platform layouts allow.
- Scripture of the Day: complete verse/reference and tap-through.
- Bible Reading Progress: derive from the same canonical local progress records as the app.
- Prayer Reminder: show only user-selected reminder content; tapping opens the private journal/reminder screen.
- Widgets must never fabricate progress and must refresh after relevant changes and app resume.

## Data and privacy rules
- Local-first storage for reading progress, bookmarks, highlights, plans, and prayer journal.
- Optional cloud synchronization is a separate, explicit phase; do not silently upload private journal content.
- If sync is later added, define conflict resolution, account ownership, row-level security, backup, and deletion behavior first.
- Use stable canonical Scripture references across translations.
- Preserve existing Supabase configuration, Firebase setup, existing content, and GitHub release workflow.

## Delivery sequence
1. Inspect and test existing Bible data/repository, admin content model, widget Android implementation, and CI workflow.
2. Add local persistence models and tests for bookmarks, highlights, verse/chapter progress, and personal plans.
3. Add Bible reader controls and search.
4. Add reading plan dashboard and connect the reading-progress widget.
5. Add prayer journal and opt-in reminders.
6. Add admin-managed original study content, publication workflow, and offline user reader.
7. Add licensed text-to-speech with playback controls.
8. Finish the remaining devotion/widget and admin reliability fixes.
9. Run formatting, Flutter analyze, unit/widget tests, Android release build, and manual device checks before any release.

## Release safeguards
- Work only on the feature branch and keep main/released APK unchanged until review.
- Do not apply database migrations or change production Supabase data without an explicit migration review.
- Do not claim a feature or build is complete until the corresponding tests and Android build pass.
