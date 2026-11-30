# Filmcase / فیلم کیس

Source of truth: design/tokens.json. Persian RTL, Vazirmatn 400/600/800/900. Preserve the film-app-ui.html palette: #0B0B0D background, #18181C panels, #FF6A00 accent, #F5F5F7 text, #9B9BA5 metadata. Avoid adding competing accent colors to primary controls.

## Composition

Use the original cinematic layout, with a restrained editorial treatment: photography with right-side contrast, generous vertical space, useful headlines, and three clear cinema entrances. Web preview and admin are React; Android/TV retain Flutter. Both read the same attributed cinema JSON. Main actions are orange, supporting actions translucent. Round buttons 12px, posters 14px and heroes 22px. The original 2:3 posters and large outlined ranking numbers remain identity elements; secondary date labels show Iranian and Gregorian values together.

## Motion

Motion handles presence, card hover, restrained stagger and spring navigation (stiffness 300, damping 28). Anime.js animates actual dashboard counts. Never invent metrics to animate. Respect prefers-reduced-motion and Flutter disableAnimations. Native Flutter cards keep 6px hover lift and TV 1.1 scale, 3px orange focus outline and glow. D-pad focus must update the hero without trapping navigation.

## Accessibility

Use semantic buttons/links and labelled inputs. Radix Dialog provides keyboard focus containment and Escape closing. Show focus outlines. Never rely only on color for publication/source status. Mobile controls remain large enough to touch; horizontal rows scroll inside the viewport. Forms show live preview without requiring a save. News photographs retain source provenance; no article body is reproduced. Posterless records use an honest graphic fallback.

## Admin and sources

Static Pages edits are browser-local and explicitly labelled. Export/import overrides without embedding a GitHub token in the client. Permanent shared edits live in data/editorial-overrides.json and require a repository commit. Production identity and database remain in server/. IMDb access errors are visible in source status; no proxy or anti-bot evasion. The free documented Box Office Mojo publishing widget and FirstShowing schedule/RSS are labelled substitutes, never presented as a direct IMDb feed. Translation is machine-generated and preserves original titles.

Run `python3 tools/sync_design.py` after changing the shared palette. It updates both React CSS variables and Flutter theme constants; `--check` detects drift without changing files.
