# Filmcase delivery contract

Source: shared conversation https://chatgpt.com/share/6b0e4d40-ff0c-83eb-8375-a0d0e0a8ced8 (read on 2026-12-01), plus the current Work request.
Branch: `android-live-sync`. Final merge and public release require Sahand's approval.

## Non-negotiable behavior

- Filmcase has its own identity, separate from Highfilm and Filimo.
- Central PHP/API/database is authoritative across admin, web, Android and Android TV. Preserve cPanel support and existing changes.
- Keep free playback and purchase-per-title. Never expose a paid stream/download without server authorization.
- No fabricated catalog, rankings, news, dates, entitlement claims or nonfunctional controls.
- Report each stage start and finish. A commit, green web job or passing static analysis does not prove a feature works on Android.

## Acceptance checklist

| Stage | Required checks | Current evidence/status |
| --- | --- | --- |
| 1. Bugs and Actions | PHP, MySQL, DOM, Flutter contracts, APK and AAB build; do not auto-publish | bfa054b: PHP catalog 76 checks, series spreadsheet, OMDb, sync 19 checks, HTTP/session, installer, cinema feeds 10 checks, JS and DOM passed locally. Flutter contracts passed. Android APK and AAB build plus artifact upload passed in Actions run 46579136138 on commit 2a5ff79; web/admin/MySQL CI also passed. Live server/device checks remain unverified. |
| 2. UI | Independent visual identity; cinematic home; responsive phone/tablet/wide views; readable RTL/Vazirmatn; loading/error/empty states; all menu actions real | In progress. Five lazy-loaded tabs, retained pages, Back-to-home, theme-aware surfaces and persisted dark/light/system modes are implemented. Fresh sections use central feeds. Tests cover 360/800/1280/1920 widths, narrow cards and large text. Admin-controlled home, complete visual review and TV remain pending. |
| 3. Explore | Persian/English/people search; genre, country, language, year, IMDb score, access and sorting; history, suggestions, pagination, missing-title request and voice search | Pending. Reels only for actual trailers: vertical swipe, stop on exit, metadata, detail, bookmark and sharing. No invented trailer URLs. |
| 4. Details | All OMDb fields; people profiles with sourced images; related titles; ratings, moderated comments, broken-link reports, share; free/paid versions | Existing partial implementation; end-to-end audit pending. Series also needs season/episode quality, watched markers, resume, next episode, series status, next release date, follow and new-episode notifications. |
| 5. Player | Quality/audio/subtitle selection; subtitle size/colors/background; saved progress; gestures; screen lock; PiP; Chromecast; credits skipping with real timestamps; next episode; compatible adaptive sources; network retry | Pending. Unsupported source tracks must not be invented. Device-level checks required. |
| 6. Downloads | Copy actual selected download URL; explicit ADM and Tondro (`ir.tondro.app`) integration; quality/language/file size; paid authorization | Pending native implementation and real receiver-app tests. Prior roadmap also includes internal queue, progress, pause/resume, concurrency, storage and offline playback of permitted files. |
| 7. User data | Library tabs: bookmarks/history/downloads/followed series; history deletion; actual web/mobile sync; guest and real accounts; profile/device management; settings, cache, low-data, notifications, light/dark, parental controls, update check, support/legal | Pending. Nonfunctional profile controls and the local-only sync-code dialog are no longer shown. Real account, sync, purchases and advanced settings remain pending; actual theme selection and About are available. |
| 8. Cinema | Central news, box office, release calendar, latest titles/episodes, coming soon, trailers, release reminders and archive changes | Removed fabricated hardcoded news in stage 1; upstream parsing tests now deterministic. App screens and actual provider availability still need completion. |
| 9. Discovery | Archive-backed movie assistant by genre/runtime/preferences; curated director/franchise/award/admin collections; actual watched count/hours/genre/monthly statistics | Pending. Personal recommendations, weekly popularity and top ten must use actual data. |
| 10. Central control | Admin-controlled slider/banner/category/home rail order/title/count/visibility; menu switches; purchasing; OMDb/Upera; comments/requests/reports; notifications; viewing/download metrics; app version/min-version/maintenance | Pending. Verify edits/publication/removal across web, Android and TV using the same API. |
| 11. Android TV | Dedicated landscape surface and side menu; visible focus; D-pad/back/media keys; voice; QR sign-in; mobile sync; FHD/4K; next episode | Pending. A wide navigation rail is not a verified Android TV implementation. |
| 12. Delivery | Actual player/media/receiver/remote/device tests; performance/memory/size; APK/AAB candidate builds and signing verification; final approval before merge/release | Pending. Generated Android scaffold currently uses the Flutter template signing behavior; do not label it store-ready. |

## Repository-only development scope

The user explicitly excluded `filmcase.ir` from this work. Do not probe that domain or treat its deployment as a blocker. Implement and test Web/admin/Android/TV contracts against this repository's PHP backend. Deployment API URLs remain configurable and are supplied separately when deployment is in scope. Historical observations about the domain are not evidence about the local implementation.

## Verification boundaries

- Test fixture titles and RSS responses are isolated contract test data; never ship them in the production catalog.
- ADM/Tondro dispatch must be checked against each receiver's actual Android manifest and tested on a device/emulator with that app installed. No claim has been made that these tests passed.
- Do not silently drop requirements when the next stage begins. Keep pending items visible here.

## Latest detailed specification precedence

- Brand colors: cinema black and orange (replaces the short-lived rose palette). Default dark, with actual light/system selection.
- Mobile navigation: Home / Explore / Fresh / Library / Profile.
- External downloads: copy URL / ADM / Tondro `ir.tondro.app`; track only dispatch history unless a receiver supplies actual progress. Do not invent completion percentages.
- Secrets and production signing must come from secure configuration; do not generate fake release credentials.
- If no AI provider is configured, label archive filtering as recommendations/search, not as an AI model.
- Keep PR #1 draft; no automatic public release, no final merge without approval.
- Graphify is installed as project-local development tooling; see tools/graphify/README.md and docs/GRAPHIFY-AUDIT.md.

## Progress checkpoint

Stage 1 candidate-build criterion passed (2a5ff79; run 46579136138). This does not certify every feature in the 12-stage roadmap. Stage 2 is in progress. Latest UI work passes local lint and 19 unit/widget tests, including actual theme persistence and feed error/retry behavior. Theme screenshots were inspected; real media playback, purchases, native download receivers and TV devices remain unverified. Stages 3–12 have not been declared complete.

## Home management implementation checkpoint

- Central HomeLayout configuration is stored in the existing settings table; no destructive migration or duplicated catalog is introduced.
- Admin settings now include a working layout editor for section title/order/count/filters/manual IDs/visibility and scheduled slides with mobile/web/TV images.
- Public home output omits empty sections, hidden or missing titles, expired slides and protected paid links. An explicitly empty layout does not silently fall back to old rows.
- Web and Flutter consume the same sections/slides, retaining compatibility with the earlier central API response. Flutter episode rows use horizontal cards.
- Tests: HomeLayout PHP checks, authenticated/CSRF HTTP round trip, DOM ordering and slider visibility, editor save/failure preservation, Flutter home parsing and ordering.
- This completes the central-home work within stage 2, not the entire 12-stage roadmap. Personalization/popularity/statistics, notification center, complete media/device tests and later-stage capabilities remain tracked.
