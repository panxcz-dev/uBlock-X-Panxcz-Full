# Building a signed CRX in CI

The workflow at `.github/workflows/build-crx.yml` builds the full uBlock Origin
engine for Manifest V3, signs a CRX3 package, and publishes the CRX together
with `update.xml`, the unpacked ZIP, checksums and a policy snippet as a GitHub
release.

## Triggers

- **Push a tag** matching `v*`. Example:

  ```sh
  git tag v1.76.4-panxcz.2
  git push panxcz v1.76.4-panxcz.2
  ```

- **Manual run** from the Actions tab (`workflow_dispatch`). You can supply the
  release tag, whether the release is a draft, and whether it is a pre-release.

## Required configuration

Set these in **Settings → Secrets and variables → Actions**.

### Secret: `CRX3_PRIVATE_KEY`

A PEM-encoded RSA private key. Generate it once and keep it offline:

```sh
openssl genrsa -out panxcz-crx-key.pem 2048
openssl pkey -in panxcz-crx-key.pem -pubout -outform DER \
  | openssl dgst -sha256 -binary | head -c 16 | xxd -p \
  | tr '0-9a-f' 'a-p'
```

The last command prints the permanent **extension ID**. The same ID is derived
again inside the workflow and checked against the `CRX3_ID` variable.

Paste the full PEM text (including the `-----BEGIN/END-----` lines) as the
secret value.

### Variable: `CRX3_ID` (optional)

The extension ID printed above. If unset, the workflow derives it from the key
and uses that. If set and it does not match the key, the build fails early
instead of silently shipping an extension under a new ID.

### Variable: `PAGES_URL` (optional)

If you host the CRX and `update.xml` on GitHub Pages or another HTTPS host, set
`PAGES_URL` to the bare host or host plus path, for example
`panxcz-dev.github.io/uBlock-X-Panxcz-Full`. The workflow then uses:

- `https://<PAGES_URL>/uBlock-X-Panxcz.crx`
- `https://<PAGES_URL>/update.xml`

If `PAGES_URL` is unset, the workflow uses the stable release asset URLs:

- `https://github.com/<owner>/<repo>/releases/latest/download/uBlock-X-Panxcz.crx`
- `https://github.com/<owner>/<repo>/releases/latest/download/update.xml`

The `latest` URLs require the release to be **not** a pre-release. A normal tag
push produces a stable release, so this works out of the box.

## Outputs

Each release gets:

| Asset | Purpose |
|---|---|
| `uBlock-X-Panxcz.crx` | Signed CRX3 package for policy install |
| `uBlock-X-Panxcz.zip` | Unpacked extension for `--allowlisted-extension-id` install |
| `update.xml` | Chrome update manifest (`update_url`) |
| `ExtensionInstallForcelist.json` | Ready-to-install policy snippet |
| `SHA256SUMS.txt` | Checksums of the above |

Installing through the policy snippet:

```sh
sudo install -Dm644 ExtensionInstallForcelist.json \
  /etc/chromium/policies/managed/ubo-panxcz.json
```

On Google Chrome use `/etc/opt/chrome/policies/managed/`.

## Version bumping

Chrome only updates an extension when `manifest.json` reports a higher version.
The workflow reads `dist/version`, so bump that file before tagging a new
release, otherwise installed copies stay on the old build even though a new
release exists.

## Without the signing key

If `CRX3_PRIVATE_KEY` is not set, the workflow still builds and publishes the
unpacked ZIP and checksums, but skips the CRX, `update.xml` and the policy
snippet. This keeps pull-request-style manual runs usable before you configure
signing.

## Security notes

- The private key is only written to a temporary file inside the runner and is
  never uploaded as an artifact.
- The key is passed to `crx3` through a file path, not the command line.
- Rotating the key changes the extension ID. Users must then reinstall.

## Troubleshooting: the CRX was drag-and-dropped

Dragging a CRX onto `chrome://extensions` is **not** a policy install. Chrome
treats it as a sideloaded extension, so `webRequestBlocking` is not granted and
the classic `webRequest`-based blocking path is unavailable.

Since 1.76.6 this fork ships a **declarativeNetRequest fallback** for that case:
the default filter lists are compiled into static DNR rulesets at build time
(`tools/make-dnr-rulesets.sh`), declared disabled in the manifest, and enabled
at runtime by `platform/chromium/patches.js` when `webRequestBlocking` is
missing. The popup then shows a yellow
"Network blocking is active via declarativeNetRequest fallback" banner.

What the fallback gives you:

- Network-level blocking of ads/trackers from the six default lists
  (~19,000 rules), enforced by the browser itself without the service worker.

What it cannot do (that needs `webRequestBlocking`):

- dynamic per-site filtering rules and firewall toggles from the popup,
- scriptlets and cosmetic filtering driven by the engine,
- header-based filters, redirects and logger details.

For full filtering install through policy. A ready-to-use file is provided at
[`docs/policy/ExtensionInstallForcelist.json`](policy/ExtensionInstallForcelist.json):

```sh
sudo install -Dm644 docs/policy/ExtensionInstallForcelist.json \
  /etc/chromium/policies/managed/ubo-panxcz.json
# Google Chrome:
# sudo install -Dm644 docs/policy/ExtensionInstallForcelist.json \
#   /etc/opt/chrome/policies/managed/ubo-panxcz.json
```

Then fully restart the browser and check `chrome://policy` for
`ExtensionInstallForcelist`. After the extension appears, open its details page
and enable **Allow User Scripts**. Blocking starts immediately after that.

Diagnostics, from the extension's service worker console:

```js
chrome.management.getSelf().then(i => console.log('installType:', i.installType));
chrome.permissions.contains({ permissions: ['webRequestBlocking'] })
  .then(b => console.log('webRequestBlocking:', b));
```

`installType` must be `admin` and `webRequestBlocking` must be `true`.