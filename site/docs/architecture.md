# Architecture

## From source to page

`web/build.mjs` reads the template, the text and a few facts straight from the app, and writes static files. There is no server code.

- **Text** comes from `content/<lang>.json`, `web/words.mjs`, `web/film-words.mjs`, and the app's own `assets/l10n/<lang>.json` for names of prayers, cities and radio stations.
- **Radio stations** are read from `lib/data/quran_radio.dart`. The build stops if the film's list and the app's list disagree.
- **A missing key** in any language stops the build.
- **Two bundles** come out: `web.min.js` (the film, with three.js) and `rest.min.js` (everything under it, no dependencies). They are separate so that the lower page never waits for WebGL.

## How a page starts

1. `lang.js` runs before anything is drawn. On `/` it sends a first visit to the device's language; a language picked by hand always wins and is remembered in `localStorage`.
2. It then decides between the film and the ordinary page. The ordinary page is used without WebGL 2, with `?plain`, or when the browser's text size is set much larger.
3. `first.webp` shows the opening frame at once. The film bundle starts on the first sign of a visitor (touch, wheel, key), or shortly after load.
4. If the film fails to start, the class `film` is taken off and the same HTML reads as an ordinary page.

With JavaScript off the page is complete: text, pictures, downloads and languages.

## The clock

The film is one number, `u`, measured in hundredths of a screen of scrolling. `web/time.js` turns it into scenes (`acts`), captions (`caps`) and sound cues (`cues`). Nothing plays by itself: the same scroll position always gives the same picture, in both directions.

To give a scene more room, change its `go` (the move towards it) or `stay` (the hold). Everything after it, and the page height, follow.

The film's length is measured on the pinned frame (`filmTop` in `core.js`), not on the window, because a phone's toolbar comes and goes while scrolling. On a touch screen the picture follows the thumb almost at once; with a wheel it glides.

## Performance

- Drawing stops in a hidden tab. With reduced motion, a frame is drawn only when something changes.
- Render resolution adapts to the device (`film.q`), so slow GPUs lose sharpness before smoothness.
- Images and fonts are first-party and cached; fonts are subsets and only the page's own script is loaded.

## Accessibility

- Every caption is real HTML; the canvas is decoration for a screen reader.
- With `prefers-reduced-motion` the movement stops and the final state stays.
- Nothing in the page takes a swipe away from scrolling.

## Security

`_headers` allows nothing but the site's own files: no inline script, no inline style, no third-party host, no framing. A `style="…"` attribute will be refused by the browser; use a class, or set properties from script.
