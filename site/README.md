# Rayman Origins Online Co-Op — website

Static marketing and documentation site for the mod. No build step, no framework, no tracking.
Everything needed to serve it lives in this folder.

**Live URL:** <https://erfanbagheri404.github.io/Rayman-Origins-Co-Op-Online/>

## Files

```
index.html            single-page site (semantic HTML, SEO/OpenGraph/Twitter meta, JSON-LD)
styles.css            design system in CSS variables, responsive 360px–1920px, reduced-motion support
main.js               header, mobile nav, IntersectionObserver reveals, GSAP pinned dive, install tabs, copy buttons, public-IP lookup
vendor/gsap.min.js    vendored GSAP 3.13 (no CDN dependency for motion)
vendor/ScrollTrigger.min.js
assets/banner.png     copied from the repository assets
assets/screenshot-menu.png
assets/social-preview.png
assets/icon.png       source game icon (1024px)
assets/icon-192.png / icon-256.png / icon-512.png   resized game icon
assets/icon-256.webp / icon-512.webp / icon-1024.webp  optimized display versions
assets/favicon.ico / favicon-32.png / apple-touch-icon.png  generated from icon.png
assets/favicon.svg    legacy inline pixel "R" mark (unused)
```

## Local preview

From the repository root:

```sh
cd site
python3 -m http.server 8000
```

Then open <http://localhost:8000/>. Any static file server works; there is no build step.
To check a phone-sized viewport, use your browser's responsive mode (360px wide is a good minimum).

## Deploying (GitHub Pages)

Pages is already configured for this repository with **Source: GitHub Actions**
(`build_type=workflow`). Deployment runs automatically on every push to `main` that touches
`site/**` or `.github/workflows/pages.yml`, and can also be run by hand from the
**Actions → Deploy GitHub Pages → Run workflow** button.

If you ever need to enable it from scratch:

1. Open the repository on GitHub → **Settings** → **Pages**.
2. Under **Build and deployment**, set **Source** to **GitHub Actions**.
3. Push to `main` (or run the **Deploy GitHub Pages** workflow manually).
4. The site appears at <https://erfanbagheri404.github.io/Rayman-Origins-Co-Op-Online/>.

The workflow is `.github/workflows/pages.yml`: it checks out the repo, configures Pages,
uploads the `site/` folder with `actions/upload-pages-artifact`, and deploys with
`actions/deploy-pages`. It requests `contents: read`, `pages: write`, `id-token: write`
and uses a `pages` concurrency group with `cancel-in-progress: true`.

## Updating the site

- **Release link:** the Download buttons point at
  `https://github.com/ErfanBagheri404/Rayman-Origins-Co-Op-Online/releases/latest`, so they follow
  whatever release is newest. The version string `v0.3.0` / `softwareVersion` in `index.html`
  is the only hard-coded version and should be bumped with new releases.
- **Social preview:** `og:image` and `twitter:image` are absolute URLs pointing at
  `assets/social-preview.png` under the Pages URL.
- **Screenshot:** `assets/screenshot-menu.png` is used in the hero card and the pinned dive. Replace the file (keep it
  960×540, or update the `width`/`height` attributes) and the alt text if the menu changes.
- **Icon:** `assets/icon.png` is the source for the favicon and resized PNG/WebP files. Replace it and regenerate
  `favicon.ico`, `favicon-32.png`, `apple-touch-icon.png`, `icon-192.png`, `icon-256.png`, `icon-512.png`,
  `icon-256.webp`, `icon-512.webp` and `icon-1024.webp`.
- **Dates / status:** the "Windows portable: ready" section says the release ZIP includes
  `Rayman Origins Co-op.exe`; a source checkout can use `private\build-win\Rayman Origins Co-op.exe` or
  `RAYMAN_NATIVE_EXE`, and falls back to WSL2 + WSLg when no native exe is present. Keep the wording in sync with
  `docs/INSTALL.md`, `docs/PLAYING.md` and the wizard.
- **Fonts:** Archivo Black (display), Inter Tight (body) and JetBrains Mono (labels) load from Google Fonts with
  system fallbacks; the page works offline on the fallback stacks.
- **Motion:** GSAP + ScrollTrigger are vendored under `vendor/`. The pinned dive and scroll-scrubbed copy are
  disabled under `prefers-reduced-motion: reduce`; all content stays visible without JavaScript.
- **Public IP tool:** the "Find your public IP" button calls `https://api.ipify.org?format=json`
  only when clicked, then copies the result with the Clipboard API. If you would rather not
  make that request, remove the `.rule-card` block in the Connection section and the IP block
  in `main.js`.

## Content sources

Copy and commands come from the repository docs, kept here so the site is self-contained:

- `docs/INSTALL.md` — upstream build, tested commit, installer commands and flags
- `docs/PLAYING.md` — menu flow, controls, ports, saves and status messages
- `docs/PORT_FORWARDING.md` — router/firewall rules, CGNAT, WSL2 networking, mesh VPNs
- `docs/WINDOWS_WIZARD.md` — `Rayman-Co-Op.bat` first run, menu, command line and troubleshooting
- `CHANGELOG.md` — 0.3.0 release notes
