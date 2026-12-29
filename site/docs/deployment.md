# Deployment

The site is static files on Cloudflare Pages, in **its own project**, apart from the web app (`awbah.pages.dev`), which stays where it is.

**Nothing is published without the owner's yes for that release.**

## Before the first time

- [ ] The domain (`awbah.app`) bought and added to the Pages project as a custom domain
- [x] Licences of the eight sounds confirmed for use on a public website (by the owner, 2026-12-29)
- [ ] AWBAH v1.2.8.0 released: `AWBAH-Watch.apk` exists from that release on, and the watch button points to it
- [ ] The old address `awbah.surge.sh` redirected to the new one, by its owner's account

## Each time

1. Build it as it will be published. `SITE_URL` is the address in canonical links, the sitemap and link previews:

   ```bash
   cd site && npm ci && npm test && SITE_URL=https://awbah.app npm run release
   ```

2. Look at `dist/`. It must hold only the pages, bundles, images, fonts and eight sounds. No `listen.html`.
3. Serve it (`npm run serve`) and check: a phone width and a wide screen, Arabic and one left-to-right language, sound on, `?plain`, reduced motion, no errors in the console.
4. Run Lighthouse on `/` and `/en/`. All four scores stay above 90.
5. After approval, publish:

   ```bash
   npx wrangler pages deploy dist --project-name <site-project> --branch main
   ```

6. Open the live address and check the language redirect, the four download buttons and `/sitemap.xml`.

## Downloads never need editing

The buttons use GitHub's `releases/latest/download/…` with names that do not carry a version: `AWBAH-Android.apk`, `AWBAH-iPhone.ipa`, `AWBAH-Watch.apk`. A new Stable release changes what they give; the site does not have to be published again. The release workflow uploads these names, and `tool/verify_release.sh` checks them. Beta releases do not touch them.

Short addresses do the same: `/android`, `/iphone`, `/watch`, and `/app` for the web app.

## Roll back

In Cloudflare: the Pages project, Deployments, an earlier one, *Rollback to this deployment*.
