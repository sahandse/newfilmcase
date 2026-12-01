# Graphify audit — 2026-12-01

Graphify was installed and used locally on Filmcase, not added to the production runtime.

- Upstream: https://github.com/Graphify-Labs/graphify
- Package: `graphifyy==0.9.124`, Apache-2.0.
- Reproduce: `python tools/graphify/run.py install`, then `python tools/graphify/run.py build`.
- Extraction: local AST/code-only, no semantic backend or API key.
- Stage 1 working-tree snapshot: 925 nodes, 1716 links, 63 communities (includes the changes being prepared on top of `50d6ae7`; not proof of a clean HEAD).
- Query used: `ApiService Catalog Browse player download authentication`; focused `explain PlayerScreen` and API queries used for navigation.
- Outputs: ignored `graphify-out/graph.json`, `GRAPH_REPORT.md`, `graph.html`.
- Exclusions: credentials, storage, generated artifacts, signing files and static catalog exports. The runner validates excluded source paths did not enter the graph.

## Findings verified against source

1. `ApiService` is shared by home, search, details and library. Relative `uploads/...` URLs from PHP were not resolved against the deployed API directory. Fixed in the API boundary, with contract coverage.
2. The library performed serial detail fetches without an error boundary. A connection error left it loading indefinitely. Added bounded batches, error state and retry without deleting bookmarks on transient errors.
3. API clients in detail/search/library were not closed on disposal. Added lifecycle cleanup.
4. The async bookmark callback captured a builder `BuildContext` but guarded only State.mounted. The actual Actions log reported `use_build_context_synchronously`; changed the guard to context.mounted and committed lint configuration to make local and CI checks identical.
5. Root `assets/` and `public/assets/` contain duplicated frontend code. SHA-256 confirms app.js/ui.js currently match. Retained both distribution paths; do not casually delete the static entry point.
6. The app README still described a stale GitHub Pages fallback. Documentation is corrected separately; the app must use the configured central endpoint.

## Limits

Graphify reported code files with no extracted symbols, including PHP entry/route files, and repaired malformed field types in its output. Generic community labels remain because no LLM backend is configured. Routes, authorization, SQL, media behavior and runtime lifecycle still require direct source inspection and tests. The graph is not a security or feature-completeness certification.

Stage 1 local checks: Flutter analyze with flutter_lints: no issues; 11 Flutter tests passed. PHP catalog, spreadsheet, OMDb, cinema feed, sync, HTTP and installer checks passed. DOM interaction and JavaScript checks passed. A new APK/AAB CI run is required; device testing remains pending.

## Additional production-failure finding

Direct inspection of the web API helper found a static fallback that synthesized an authenticated admin session, successful admin writes, fixed catalog counts and a replacement title when the server failed. This was misleading client state, not proof of an authorization bypass on the PHP server. Both web distribution copies now preserve HTTP/JSON/network/timeout failures and never substitute static data. `tests/api-failure.mjs` executes the actual API function to verify these failure paths and equality of the two distribution copies. Existing DOM and frontend regression checks also pass.

Graphify's Dart extractor in this pinned version uses regular expressions (`graphify/extractors/dart.py`), whereas supported languages such as PHP/JavaScript use structural parsers. Flutter graph edges therefore need particular care and direct code/test verification. No universal AST precision is claimed.
