# Graph Report - newfilmcase  (2026-11-30)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 630 nodes · 898 edges · 29 communities (25 shown, 4 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 4 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `a841d9d4`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Community 0
- Community 1
- Community 2
- Community 3
- Community 4
- Community 5
- Community 6
- Community 7
- Community 8
- Community 9
- Community 10
- Community 11
- Community 12
- Community 13
- Community 14
- Community 15
- Community 16
- Community 17
- Community 18
- Community 19
- Community 20
- Community 21
- Community 22
- Community 23
- Community 24
- Community 25
- Community 26

## God Nodes (most connected - your core abstractions)
1. `App()` - 15 edges
2. `Admin()` - 14 edges
3. `Cinema()` - 12 edges
4. `with` - 11 edges
5. `Home()` - 11 edges
6. `dependencies` - 10 edges
7. `refresh()` - 10 edges
8. `Button` - 8 edges
9. `Dates()` - 8 edges
10. `query()` - 8 edges

## Surprising Connections (you probably didn't know these)
- `challenge()` --calls--> `query()`  [INFERRED]
  server/tests/integration.php → server/src/bootstrap.php
- `challenge()` --calls--> `digest()`  [INFERRED]
  server/tests/integration.php → server/src/bootstrap.php
- `Admin()` --calls--> `Button`  [EXTRACTED]
  preview/src/main.jsx → preview/src/components/button.jsx
- `App()` --calls--> `Button`  [EXTRACTED]
  preview/src/main.jsx → preview/src/components/button.jsx
- `AppPreview()` --calls--> `Button`  [EXTRACTED]
  preview/src/main.jsx → preview/src/components/button.jsx

## Import Cycles
- None detected.

## Communities (29 total, 4 thin omitted)

### Community 0 - "Community 0"
Cohesion: 0.04
Nodes (48): concurrency, cancel-in-progress, group, APP_KEY, APP_URL, DB_DSN, DB_PASSWORD, DB_USER (+40 more)

### Community 1 - "Community 1"
Cohesion: 0.16
Nodes (35): Button, variants, dualDate(), faNumber(), loadLocal(), mergeEntries(), money(), publicEntries() (+27 more)

### Community 2 - "Community 2"
Cohesion: 0.06
Nodes (30): approve, auth, build, busy, channel, code, createState, deadline (+22 more)

### Community 3 - "Community 3"
Cohesion: 0.06
Nodes (30): build, busy, createState, date, dispose, edit, editorial, entry (+22 more)

### Community 4 - "Community 4"
Cohesion: 0.08
Nodes (31): dependencies, animejs@^4.0.0, class-variance-authority@^0.7.1, clsx@^2.1.1, lucide-react@^0.468.0, motion@^12.0.0, @radix-ui/react-dialog@^1.1.6, @radix-ui/react-slot@^1.1.2 (+23 more)

### Community 5 - "Community 5"
Cohesion: 0.06
Nodes (30): dependencies, flutter, flutter_localizations, flutter_secure_storage, http, qr_flutter, shamsi_date, shared_preferences (+22 more)

### Community 6 - "Community 6"
Cohesion: 0.12
Nodes (10): entry(), fetch(), parse_imdb(), walk(), parse_news(), parse_schedule(), parse_widget(), refresh() (+2 more)

### Community 7 - "Community 7"
Cohesion: 0.07
Nodes (25): accept, approveDevice, AuthFailure, AuthUser, call, client, configured, configuredUrl (+17 more)

### Community 8 - "Community 8"
Cohesion: 0.07
Nodes (19): both, CinemaDate, jalali, build, captions, chooseSource, controller, createState (+11 more)

### Community 9 - "Community 9"
Cohesion: 0.08
Nodes (20): build, change, CinemaHub, _CinemaHubState, count, createState, entry, grouped (+12 more)

### Community 10 - "Community 10"
Cohesion: 0.08
Nodes (19): autofocus, build, child, children, compact, createState, focused, height (+11 more)

### Community 11 - "Community 11"
Cohesion: 0.15
Nodes (18): currentUser(), db(), digest(), env(), fail(), googleClient(), identity(), limited() (+10 more)

### Community 12 - "Community 12"
Cohesion: 0.09
Nodes (14): AuthClient, EditorialStore, auth, catalog, dispose, editorial, error, FilmcaseStore (+6 more)

### Community 13 - "Community 13"
Cohesion: 0.08
Nodes (20): build, comments, createState, dispose, episodes, InfoCard, input, movie (+12 more)

### Community 14 - "Community 14"
Cohesion: 0.09
Nodes (16): build, cinema, createState, desktopNav, details, dispose, filter, Home (+8 more)

### Community 15 - "Community 15"
Cohesion: 0.09
Nodes (17): captions, CatalogRepository, color, Episode, episodes, fetch, fromOmdb, introEnd (+9 more)

### Community 16 - "Community 16"
Cohesion: 0.09
Nodes (22): all, animation, brand, categories, community, continuing, Fa, filters (+14 more)

### Community 17 - "Community 17"
Cohesion: 0.09
Nodes (3): HeroBanner, launch, main

### Community 18 - "Community 18"
Cohesion: 0.10
Nodes (19): auth, CinemaEntry, CinemaSection, delete, entries, _feed, _feedLoaded, feedUrl (+11 more)

### Community 19 - "Community 19"
Cohesion: 0.10
Nodes (19): BoxOfficeCard, CinemaHeader, CinemaImage, NewsCard, NewsDetail, ReleaseCard, Brand, PosterArt (+11 more)

### Community 20 - "Community 20"
Cohesion: 0.17
Nodes (14): AdminScreen, _AdminScreenState, EditorialEditor, _EditorialEditorState, FocusCard, _FocusCardState, FilmcaseApp, _FilmcaseAppState (+6 more)

### Community 21 - "Community 21"
Cohesion: 0.13
Nodes (11): background, card, chip, dark, data, FilmcaseTheme, muted, orange (+3 more)

### Community 22 - "Community 22"
Cohesion: 0.17
Nodes (11): autoload, psr-4, name, Filmcase\\, require, ext-curl, ext-pdo, google/apiclient (+3 more)

### Community 23 - "Community 23"
Cohesion: 0.17
Nodes (11): background_color, description, dir, display, icons, lang, name, orientation (+3 more)

### Community 25 - "Community 25"
Cohesion: 0.50
Nodes (3): analyzer, exclude, include

## Knowledge Gaps
- **242 isolated node(s):** `store`, `section`, `pending`, `editorial`, `kind` (+237 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 387 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AuthClient` connect `Community 12` to `Community 2`, `Community 18`, `Community 7`?**
  _High betweenness centrality (0.022) - this node is a cross-community bridge._
- **What connects `store`, `section`, `pending` to the rest of the system?**
  _242 weakly-connected nodes found - possible missing edges._
- **Should `Community 0` be split into smaller, more focused modules?**
  _Cohesion score 0.04421768707482993 - nodes in this community are weakly interconnected._
- **Why does `EditorialStore` connect `Community 12` to `Community 9`, `Community 18`, `Community 3`?**
  _High betweenness centrality (0.010) - this node is a cross-community bridge._
- **Should `Community 2` be split into smaller, more focused modules?**
  _Cohesion score 0.06417112299465241 - nodes in this community are weakly interconnected._
- **Why does `CinemaEntry` connect `Community 18` to `Community 9`, `Community 3`?**
  _High betweenness centrality (0.007) - this node is a cross-community bridge._
- **Should `Community 3` be split into smaller, more focused modules?**
  _Cohesion score 0.06060606060606061 - nodes in this community are weakly interconnected._