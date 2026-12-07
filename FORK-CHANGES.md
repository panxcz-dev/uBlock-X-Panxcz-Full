# uBlock X Panxcz — Full MV3 Port — Fork changes

This file records changes made in this unofficial fork relative to the
r58Playz/uBlock-mv3 full-engine Manifest V3 port and upstream uBlock Origin.

- Upstream engine: <https://github.com/gorhill/uBlock>
- MV3 port base: <https://github.com/r58Playz/uBlock-mv3>
- Fork: <https://github.com/panxcz-dev/uBlock-X-Panxcz-Full>

## 2026-12-08

### Branding

- Renamed all user-visible branding from `uBlock Origin` / `uBlock₀` / `uBO`
  to `uBlock X Panxcz` across:
  - `platform/chromium/manifest.json`
  - `src/_locales/*/messages.json` (71 locales)
  - `src/*.html` and `src/web_accessible_resources/*.html`
  - the background-page title check in `src/js/i18n.js`
- Added fork attribution to `README.md`, `NOTICE.md`, and this change log.
- Kept `LICENSE.txt` and all original copyright headers unchanged.

### Icons

- Replaced Chromium icon sizes 16, 32, 64 and 128 with the Panxcz shield logo.
- Replaced the disabled-toolbar icon variants.
- Replaced the loading icon variants with the Panxcz logo.
- Replaced `src/img/ublock.svg` with an embedded PNG version of the new logo.

### Default UI

- Default theme changed from `auto` to `dark`.
- Default custom accent changed from the upstream purple `#aca0f7` to the
  Panxcz electric blue `#38bdf8`.
- These are only defaults; users can still change them in the dashboard.

### Build

- `tools/make-chromium-meta.py` now writes `version_name` as
  `uBlock X Panxcz <version>` so the built manifest carries the fork name and
  the real upstream version.

### CI / release pipeline

- Added `.github/workflows/build-crx.yml` (tag `v*` or manual run): pulls
  uAssets, runs `make chromium`, signs a CRX3 package with `npx crx3@1.1.3`
  using the `CRX3_PRIVATE_KEY` secret, writes `update.xml` and an
  `ExtensionInstallForcelist` policy snippet, packs the unpacked ZIP, and
  publishes all of it plus `SHA256SUMS.txt` as a GitHub release.
  - The extension ID is derived from the signing key on the runner, and checked
    against the optional `CRX3_ID` repository variable to avoid silently
    shipping under a new ID.
  - The `update_url` in the packaged manifest defaults to
    `https://github.com/panxcz-dev/uBlock-X-Panxcz-Full/releases/latest/download/update.xml`
    and can be overridden with the `PAGES_URL` repository variable.
  - Without `CRX3_PRIVATE_KEY`, the workflow still publishes the unpacked ZIP.
- Removed the inherited `gh-pages.yml` and `main.yml` workflows, which pointed
  at the upstream Pages deployment and released MV2/Firefox packages. This fork
  publishes everything through `build-crx.yml` instead.
- Added `docs/build-crx-ci.md` describing secrets, variables, ID derivation and
  version bumping.


## What this port is

This is **not** a rewrite of uBlock Origin on top of `declarativeNetRequest`.
It keeps the original uBlock Origin filtering engine and runs it inside an MV3
service worker. Blocking decisions are still made by the extension at runtime
through `webRequest`, which is why the special install requirement exists.

## Install requirement

Chromium only grants `webRequestBlocking` to MV3 extensions that are:

- installed by enterprise policy (`ExtensionInstallForcelist`), or
- loaded while the browser is launched with
  `--allowlisted-extension-id=<extension-id>`.

A normal "Load unpacked" install is not enough for the engine's own network
filtering. Since 1.76.6 the extension detects this and enables a
`declarativeNetRequest` fallback built from the default filter lists, so a
sideloaded CRX still blocks common ads and trackers. Full filtering (dynamic
rules, scriptlets, cosmetic filters) still requires one of the installs above.

The `scripts/install-policy.sh` (Linux/macOS) and
`scripts/install-policy-windows.ps1` (Windows) helpers register the
`ExtensionInstallForcelist` policy for the detected browser, so the browser
installs the CRX as `installType: "admin"` and the full engine runs. Both are
shipped as release assets.

## Known limitations

- Chrome stable does not allow this install method for ordinary consumer
  installs; it is intended for managed devices or users who launch Chrome with
  the allowlist flag.
- Chrome on Android does not support extensions at all.
- This fork tracks the r58Playz port, which is based on uBlock Origin 1.76.4.
  It does not automatically receive later upstream engine changes.
- The MV3 service-worker environment still has platform constraints (worker
  lifetime, offscreen documents, user-scripts opt-in), handled by the base
  port.
