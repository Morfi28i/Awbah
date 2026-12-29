# Languages and sound

## Change a line

Edit the same key in all 13 files of `content/`, then `npm test` and `npm run build`. The test fails if a file has a missing, extra or empty key. Lines that only the film uses are in `web/words.mjs` and `web/film-words.mjs`, one row per language.

If a new line uses characters the site has not used before, run `npm run fonts` to cut the fonts again.

## Add a language

1. `content/<lang>.json`, with the same keys in the same order.
2. A row in `web/words.mjs` and `web/film-words.mjs`.
3. An entry in `L` in `web/build.mjs` (code, name, locale), and in `RTL` or `FONT` if it needs one.
4. The app needs `assets/l10n/<lang>.json`, for prayer and city names.
5. App captures in `web/img/<lang>/`: `today`, `radio`, and the seven `w-…` widgets.

Then look at it at 360 px wide: long words show up there first.

## Sound

Sounds are off until the visitor turns them on. Each one belongs to something seen to move.

The files come from licensed libraries, so **they are not in Git**. `web/sfx.py` cuts them from the owner's library into `web/sfx/`. Without them a review build still works, silently; a release build stops.

`/listen.html` in a review build plays three candidates for each sound over the picture. The choice is the `cast` object in `web/sound.js`; a release build copies exactly those files and stops if one is missing.

Most sounds play when the page scrolls past a moment in `cues` (`web/time.js`). The tasbih is different: one tick for each bead that is told, at most ten in a second.
