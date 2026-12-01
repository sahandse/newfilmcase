# Graphify for Filmcase

Official upstream: https://github.com/Graphify-Labs/graphify. CLI package: `graphifyy==0.9.124` (Apache-2.0).

Requires Python 3.11.5–3.14; `uv` is optional. From the repository root:

```bash
python tools/graphify/run.py install
python tools/graphify/run.py build
python tools/graphify/run.py query "ApiService Catalog Browse"
python tools/graphify/run.py explain "PlayerScreen"
```

The project-local installation lives in `.tools/graphify`. Build uses `--code-only`: no LLM, account, API key, source upload or semantic document/media extraction. `.graphifyignore` excludes secrets, storage, generated files, static catalog data and signing files. Never remove these exclusions to get a bigger graph.

Read `graphify-out/GRAPH_REPORT.md`; open `graphify-out/graph.html` for the map. Outputs are local development products and are excluded from Git and the cPanel distribution. No Graphify dependency runs on Android or cPanel. Rebuild after source changes; compare `built_at_commit` with HEAD and note uncommitted changes separately.

Graphify relationships are navigation aids, not proof of correctness. Inspect original source and tests, particularly route files for which no symbol was extracted. Community names can remain generic without an LLM; this is expected. Warnings must remain visible.
