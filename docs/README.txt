ANIME OFFICIAL — VIOLET COMMUNITY REDESIGN

WHAT CHANGED
- Reworked the visual theme to a violet, gold and near-black editorial anime style based on the supplied profile reference. It is not a TikTok-style layout.
- Profile uses a banner, circular avatar, separated follower/following/likes statistics, creator actions and two-column media grid.
- Conversation board uses a dark message-board card layout based on the supplied video reference.
- The first account created on a fresh installation becomes the local app owner. No fake 10K follower baseline or automatic mutual follows are added.
- Verified badge is still earned by completing the 1K-follower achievement and claiming it in Achievements.
- Public follower, view, like, comment, favourite and share counts are not fabricated. The separate owner-target card shown in the supplied profile screenshot is not present in this ZIP source.
- Rate rules: up to 30 follows and 40 likes per rolling hour; repeated excess activity triggers a 1-hour restriction, then 24 hours, then three warnings, then a 30-day suspension, and repeated violations after that may result in a ban. Suspended users can submit a local appeal.
- Existing Short Drama series/episode upload workflow remains: Episode 1 can publish alone; later episodes can be added; episode audio and images are supported; any episode image can be used as the series cover; status can be ongoing or completed.
- Search remains a compact two-column layout.
- The app uses the browser's normal network connection, so Wi-Fi and mobile data both work when the app is hosted online.

IMPORTANT: WHAT IS NOT YET PRODUCTION-REAL
This ZIP is a front-end installable web app. It stores accounts and uploaded media in the browser on one device. It does not contain a cloud authentication service, shared database, server-side media storage, real moderation staff queue, or cross-device sync. The first-account-is-owner rule is local to that browser and is not secure against someone clearing or editing browser storage. Appeals are saved locally only. To make a public multi-user service truly real, connect a backend (for example Supabase or Firebase) with authentication, database, storage, server-enforced rate limits, owner role assignment, and moderation/appeal endpoints. Do not publish it as a secure production social network until that backend is connected.

INSTALL
1. Extract the ZIP.
2. Host the folder on an HTTPS static host.
3. Open the site in Android Chrome and choose Install app / Add to Home screen from the browser menu.
4. Wi-Fi or mobile data is used automatically by the browser.

This package is not an APK.

LATEST REQUESTED UPDATES
- Long post descriptions now show a short preview with a “Show more” control; users can expand and collapse the full text.
- Comment buttons in the Short Drama player open the comments panel for that series.
- Drama episode playback preloads media and keeps separate episode audio synchronized with the video; tapping the video toggles playback.
- Owner favourite pacing target is now 23–25 times slower.
- Adding episodes remains a Short Drama series creator/owner action; ordinary Shorts and videos do not get episode controls.

CROSS-DEVICE MODERATION FOUNDATION (Netlify + Supabase)

This ZIP now includes a Netlify Functions foundation for checking a shared moderation status at login:
- netlify/functions/moderation-status.mjs checks the central Supabase moderation table.
- netlify/functions/moderation-admin.mjs lets an authorized moderator set an email's central status.
- supabase-moderation.sql creates the protected table.
- netlify.toml configures the functions and /api routes.

SETUP REQUIRED BEFORE THIS WORKS
1. Create or open a Supabase project.
2. In Supabase SQL Editor, run the complete contents of supabase-moderation.sql.
3. In Netlify, open your Anime Official site -> Site configuration / Environment variables.
4. Add SUPABASE_URL (your project URL).
5. Add SUPABASE_SERVICE_ROLE_KEY (the secret service_role key). Add it ONLY as a Netlify server environment variable. Never put it in index.html, a public repository, or a browser setting.
6. Add MODERATION_ADMIN_KEY as a long, private random value. Keep it secret.
7. Redeploy the site so Netlify Functions receive the variables.

To set a central status, an authorized moderator sends a POST request to /api/moderation-admin with header x-admin-key set to MODERATION_ADMIN_KEY and JSON such as:
{"email":"person@example.com","status":"suspended","restrictionUntil":"2027-01-30T12:00:00Z","reason":"Repeated community-rule violations"}
Allowed statuses: active, restricted, suspended, banned. For a permanent ban use status "banned". To clear a record use status "active".

IMPORTANT LIMITATIONS
- This is a first backend connection, not a complete production moderation/authentication migration.
- The app still uses its existing local browser accounts and passwords. The shared check is based on the email stored in that local account; it does not prove the person controls that email. A technically capable user could tamper with the front-end or local data.
- Automatic warning/strike events are still generated locally and are NOT automatically copied to the central table. A moderator must currently set the shared status using the protected admin endpoint.
- For reliable identity and automatic cross-device warnings, the next step is migrating signup/login to Supabase Auth and moving moderation actions/rate limits fully server-side. Do not describe the current version as tamper-proof or fully production-secure.
- If the Netlify variables are missing, the app continues with its old local-only checks.

CLOUD ACCOUNT FOUNDATION (NEW)
The project now includes an optional Supabase Auth account path:
- When Netlify has SUPABASE_URL and SUPABASE_ANON_KEY configured, signup/login use Supabase Auth.
- Usernames are stored in a shared Supabase profile table with a case-insensitive unique index, so duplicate usernames are rejected across devices.
- Cloud users can sign in on another device with their email and password (subject to the Supabase email-confirmation setting).
- The Supabase service-role key is used only by Netlify Functions for the existing moderation check. Never place it in browser code.

SETUP THE CLOUD ACCOUNT FOUNDATION
1. In Supabase, open SQL Editor and run the complete file supabase-cloud-setup.sql.
2. Also run supabase-moderation.sql for the shared moderation check.
3. In Netlify environment variables, add:
   - SUPABASE_URL = your Supabase project URL
   - SUPABASE_ANON_KEY = your Supabase publishable/anon public key
   - SUPABASE_SERVICE_ROLE_KEY = your private service_role key (server-side only)
   - MODERATION_ADMIN_KEY = a long private random value for the existing moderator endpoint
4. Redeploy the Netlify site.
5. Test by creating a NEW cloud account, then signing in from a second device using the same email and password.

IMPORTANT: EXISTING ACCOUNTS AND MILLION-USER READINESS
- Existing accounts created before cloud setup remain in that device's local storage. They are not automatically migrated; users should not clear browser data until a proper migration/export path is built.
- Once cloud mode is configured, new signups and sign-ins use Supabase Auth. Cloud sign-in uses email and password. Offline/local mode remains available only when cloud configuration is absent.
- This is an account-identity foundation, NOT a completed million-user social network. Feed posts, video/audio/image files, comments, likes, favourites, follows, profile edits, notifications and many moderation/rate-limit actions still use local browser storage or IndexedDB in the existing app. The SQL file creates starter shared social tables but the app screens are not yet migrated to them.
- No one-million-user load test has been run. Before a public large-scale launch, migrate all social data and media to cloud services, add server-side authorization/rate limits, configure backups and monitoring, and run load/security tests. Supabase and Netlify usage limits depend on the selected plans and configuration.
- Do not claim this version can already serve one million active users. It is a first step toward cross-device accounts and globally unique usernames.

OWNER ACCOUNT BACKUP UPDATE
- Settings now includes an owner-only “Export account backup” action.
- It exports the local Anime Official owner profile and available local app data to anime-official-owner-backup.json, excluding passwords and auth tokens.
- See OWNER-ACCOUNT-MIGRATION.txt. This is a backup step only; it does not automatically transfer the owner account to Supabase.
