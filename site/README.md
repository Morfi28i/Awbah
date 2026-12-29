# AWBAH website

The public page of [AWBAH](https://github.com/Morfi28i/Awbah): one film that is moved by scrolling, followed by the downloads and the rest of what the app does. 13 languages, no framework, no cookies, no analytics, no requests to any other host.

![Four moments of the film: the sun, the Mushaf in the phone, qibla from any place, Qur’an radio](docs/film.webp)

## Run it

Needs Node 22 or later, and Python 3 for the local server.

```bash
cd site
npm ci
npm run build    # dist/ for review: hidden from search engines, with /listen.html for choosing sounds
npm run serve    # http://localhost:5196, with the same security headers as the live site
npm test         # prayer times against the app, and the 13 language files against each other
```

`npm run release` writes `dist/` as it is published. It stops if the sounds are missing (see [Languages and sound](docs/languages-and-sound.md)).

## Where things are

| Path | What it holds |
| :--- | :--- |
| `content/<lang>.json` | Every line of text, one file per language, same keys in the same order |
| `web/index.html` | The page template; the build fills it once per language |
| `web/web.css` | All styles |
| `web/lang.js` | Runs first: device language, and film or ordinary page |
| `web/time.js` | The clock of the film: scenes, captions, sound cues |
| `web/main.js`, `world.js`, `things.js`, `grains.js`, `core.js` | The film (three.js, WebGL 2) |
| `web/rest.js` | Everything under the film that moves; works without WebGL |
| `web/rail.js`, `sound.js` | The scroll rail, the sounds |
| `web/words.mjs`, `film-words.mjs` | Short lines that only the film uses |
| `web/img`, `web/fonts` | Real captures of the app per language, fonts cut to the characters in use |
| `prayer.mjs`, `cities.mjs` | Prayer times by the app's own rules |
| `web/build.mjs` | Template + text + bundles → `dist/` |

`old/` holds earlier prototypes on the owner's machine. It is not in Git and nothing here uses it.

## Read next

- [Architecture](docs/architecture.md): how a page starts, the film's clock, performance, fallbacks
- [Scenes](docs/scenes.md): the order of the film and what moves under it
- [Languages and sound](docs/languages-and-sound.md): adding a language, changing a line, the sound files
- [Deployment](docs/deployment.md): build, check, publish, roll back
- [Sources and licences](docs/sources.md)

## بالعربية

الموقع فيلم واحد يتحرك مع التمرير وحده، وتحته التحميل وبقية ما في التطبيق. النصوص في `content/`، والفيلم في `web/`، و`npm run build` ثم `npm run serve` يفتحانه على جهازك. خطوات النشر في [docs/deployment.md](docs/deployment.md)، ولا يُنشر شيء قبل موافقة صاحب المشروع.

Designed and developed by [Morfi](https://morfi28i.github.io/portfolio/). GPL-3.0, like the app.
