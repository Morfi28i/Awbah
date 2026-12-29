# Deployment

The site is static files on Cloudflare Pages, in **its own project** `awbah-site`, set up in [`site/wrangler.jsonc`](../wrangler.jsonc). The web app is another Pages project (`awbah.pages.dev`).

**Live since 2026-12-29: <https://awbah-site.pages.dev>.** It is on Cloudflare and not on GitHub Pages because the sounds must not go to GitHub, and because the security headers and short addresses come from `_headers` and `_redirects`. The first address, `awbah-site.wbah.workers.dev`, was live for under an hour and redirects here.

**Nothing is published without the owner's yes for that release.**

> Be careful with `wrangler pages project create`: run by an agent, wrangler 4.177 uploads the folder it is run from instead of making an empty project, unless it is given `--force`. Deploying to a project that already exists is not affected.

## Set up once

- [x] Licences of the eight sounds confirmed for use on a public website (by the owner, 2026-12-29)
- [x] AWBAH v1.2.8.0 released: `AWBAH-Watch.apk` exists from that release on, and the watch button points to it
- [ ] Put off by the owner (2026-12-29): buying `awbah.app` and adding it to the project as a custom domain, and redirecting the old `awbah.surge.sh`

## Each time

1. Build it as it will be published. `SITE_URL` is the address in canonical links, the sitemap and link previews (the live address unless it is set):

   ```bash
   cd site && npm ci && npm test && npm run release
   ```

2. Look at `dist/`. It must hold only the pages, bundles, images, fonts and eight sounds. No `listen.html`.
3. Serve it (`npm run serve`) and check: a phone width and a wide screen, Arabic and one left-to-right language, sound on, `?plain`, reduced motion, no errors in the console.
4. Run Lighthouse on `/` and `/en/`. All four scores stay above 90.
5. After approval, publish:

   ```bash
   cd site && npx wrangler pages deploy --branch main
   ```

6. Wait a minute or two (old and new answers mix while it spreads), then open the live address and check the language redirect, the four download buttons and `/sitemap.xml`.

## Downloads never need editing

The buttons use GitHub's `releases/latest/download/…` with names that do not carry a version: `AWBAH-Android.apk`, `AWBAH-iPhone.ipa`, `AWBAH-Watch.apk`. A new Stable release changes what they give; the site does not have to be published again. The release workflow uploads these names, and `tool/verify_release.sh` checks them. Beta releases do not touch them.

Short addresses do the same: `/android`, `/iphone`, `/watch`, and `/app` for the web app.

## Roll back

In Cloudflare: the Pages project `awbah-site`, Deployments, an earlier one, *Rollback to this deployment*.
