<h1 align="center">
<sub>
<img src="https://github.com/gorhill/uBlock/blob/master/src/img/ublock.svg" height="38" width="38">
</sub>
uBlock X Panxcz — Full MV3 Port
</h1>

***

> **uBlock X Panxcz** is an **unofficial fork** of the full uBlock Origin engine,
> packaged for Manifest V3 using the `webRequestBlocking` policy/allowlist
> approach pioneered by [r58Playz/uBlock-mv3](https://github.com/r58Playz/uBlock-mv3).
> It is not affiliated with, endorsed by, or supported by Raymond Hill, the
> uBlock Origin project, or r58Playz.
>
> Original work Copyright (C) Raymond Hill and contributors, GPLv3.
> MV3 port work Copyright (C) the r58Playz/uBlock-mv3 contributors, GPLv3.
> Fork changes Copyright (C) Panxcz, GPLv3.
>
> See [`NOTICE.md`](NOTICE.md) and [`FORK-CHANGES.md`](FORK-CHANGES.md).
>
> **Installation requirement:** Chrome only grants `webRequestBlocking` to MV3
> extensions installed by enterprise policy, or when Chrome is launched with
> `--allowlisted-extension-id=<extension-id>`. Normal "Load unpacked" installs
> will load the extension but network filtering will not work. See
> [Installation](#installation).

***

uBlock Origin (uBO) is a CPU and memory-efficient [wide-spectrum content blocker][Blocking] for Chromium and Firefox. It blocks ads, trackers, coin miners, popups, annoying anti-blockers, malware sites, etc., by default using [EasyList][EasyList], [EasyPrivacy][EasyPrivacy], [Peter Lowe's Blocklist][Peter Lowe's Blocklist], [Online Malicious URL Blocklist][Malicious Blocklist], and uBO [filter lists][uBO Filters]. There are many other lists available to block even more. Hosts files are also supported. uBO uses the EasyList filter syntax and [extends][Extended Syntax] the syntax to work with custom rules and filters.

You may easily unselect any preselected filter lists if you think uBO blocks too much. For reference, Adblock Plus installs with only EasyList, ABP filters, and Acceptable Ads enabled by default.

It is important to note that using a blocker is **NOT** [theft]. Do not fall for this creepy idea. The _ultimate_ logical consequence of `blocking = theft` is the criminalization of the inalienable right to privacy.

Ads, "unintrusive" or not, are just the visible portion of the privacy-invading means entering your browser when you visit most sites. **uBO's primary goal is to help users neutralize these privacy-invading methods** in a way that welcomes those users who do not wish to use more technical means.

***

* [Documentation](#documentation)
* [Installation](#installation)
* [How it works](#how-it-works)
* [Release History](#release-history)
* [Translations](#translations)
* [About](#about)

## Documentation

<table>
    <thead>
        <tr>
            <th>Basic Mode</th>
            <th>Advanced Mode</th>
        </tr>
    </thead>
    <tbody>
        <tr>
            <td>The <a href="https://github.com/gorhill/uBlock/wiki/Quick-guide:-popup-user-interface">simple popup user interface</a> for an install-it-and-forget-it type of installation that is configured optimally by default.</td>
            <td>The <a href="https://github.com/gorhill/uBlock/wiki/Dynamic-filtering:-quick-guide">advanced popup user interface</a> includes a point-and-click firewall that is configurable on a per-site basis.</td>
        </tr>
        <tr>
            <td align="center" valign="top"><a href="https://github.com/gorhill/uBlock/wiki/Quick-guide:-popup-user-interface"><img src="https://user-images.githubusercontent.com/585534/232531044-c4ac4dd5-0b60-4c1e-aabb-914be04b846c.png"/></a></td>
            <td align="center" valign="top"><a href="https://github.com/gorhill/uBlock/wiki/Dynamic-filtering:-quick-guide"><img src="https://user-images.githubusercontent.com/585534/232531439-a8f81cc3-6622-45c4-8b32-7348cecf6e98.png"/></a></td>
        </tr>
    </tbody>
</table>

## Installation

This fork keeps the full uBlock Origin engine and runs it in a Manifest V3
service worker. Chromium only grants the required `webRequestBlocking`
permission to MV3 extensions that are installed by enterprise policy or loaded
while the browser is launched with `--allowlisted-extension-id=<extension-id>`.

A normal "Load unpacked" install is **not** enough for network blocking.

### Option 1: build and load unpacked with the allowlist flag

```sh
git submodule update --init --recursive
make chromium
```

1. Open `chrome://extensions` and enable **Developer mode**.
2. Click **Load unpacked** and select `dist/build/uBlock0.chromium`.
3. Copy the extension ID shown on the extension card.
4. Quit Chrome completely, then launch it with:

   ```sh
   google-chrome --allowlisted-extension-id=<extension-id>
   ```

   On Chromium use `chromium`; on Brave use `brave-browser`.
   The flag must be present on every launch.
5. Open the extension details page and enable **Allow User Scripts**.

### Option 2: signed CRX release

Every release published by [`.github/workflows/build-crx.yml`](.github/workflows/build-crx.yml)
contains a signed `uBlock-X-Panxcz.crx`, `update.xml`, ready-to-install
policy files, one-command installers, and the unpacked ZIP.

**One command (Linux/macOS), installs as admin so the full engine runs:**

```sh
gh release download --repo panxcz-dev/uBlock-X-Panxcz-Full \
  --pattern install-policy.sh --clobber
sudo bash install-policy.sh
```

**Windows (elevated PowerShell):**

```powershell
gh release download --repo panxcz-dev/uBlock-X-Panxcz-Full `
  --pattern install-policy-windows.ps1 --clobber
.\install-policy-windows.ps1
```

The installer writes `ExtensionInstallForcelist` for the detected browser
(Chrome, Chromium, Edge, Brave). Chrome then downloads the CRX from the
release `update.xml` and installs it as `installType: "admin"`, which is what
grants `webRequestBlocking`. Fully quit and reopen the browser, verify
`chrome://policy`, then enable **Allow User Scripts**.

Manual policy install instead:

```sh
gh release download --repo panxcz-dev/uBlock-X-Panxcz-Full \
  --pattern ExtensionInstallForcelist.json
sudo install -Dm644 ExtensionInstallForcelist.json \
  /etc/chromium/policies/managed/ubo-panxcz.json
```

On Google Chrome use `/etc/opt/chrome/policies/managed/`.

The CRX gets its stable extension ID from the repository secret
`CRX3_PRIVATE_KEY`. See [`docs/build-crx-ci.md`](docs/build-crx-ci.md) for how
to generate the key, configure the workflow and derive the ID.

> **Drag-and-dropped CRX installs are supported with reduced filtering.** Chrome
> does not grant `webRequestBlocking` outside a policy install, so the
> extension automatically enables a `declarativeNetRequest` fallback built from
> the default filter lists (see [`docs/build-crx-ci.md`](docs/build-crx-ci.md)).
> Network ads and trackers are blocked, but dynamic rules, scriptlets and
> cosmetic filtering need the policy install. Use `install-policy.sh` /
> `install-policy-windows.ps1` for the full engine.

### Option 3: local policy install (Linux)

The repository includes a local policy packer that builds the extension,
generates a signing key, signs a CRX, and writes an `ExtensionInstallForcelist`
policy:

```sh
python3 tools/pack-local-policy.py
sudo install -Dm644 dist/local-policy/policy.json /etc/chromium/policies/managed/ubo-local.json
```

Then restart Chromium and enable **Allow User Scripts**. See
[`docs/local-policy-test.md`](docs/local-policy-test.md) for details.

### Windows and macOS

Chrome refuses to force-install an extension from a non-Web-Store update URL
unless the device has a management authority it considers trustworthy. Use the
launch-flag method above, or deploy the policy through an MDM / Chrome
Enterprise. On branded Google Chrome the extension ID may also need to be added
to the machine-level `ExtensionInstallAllowlist` policy.

### Android

Chrome for Android does not support extensions. Use a browser that supports full
Manifest V2 extensions (for example Kiwi Browser, Lemur Browser, or Mises
Browser), or use the pure-MV3 Lite-based `uBlock-X-Panxcz` fork instead.

## How It Works

- This port does not convert uBO's filtering engine to `declarativeNetRequest`. The existing engine runs in an MV3
  service worker and returns blocking decisions through `webRequest`.
- Chromium normally grants `webRequestBlocking` to MV3 extensions only when they are installed by policy. The
  `--allowlisted-extension-id` flag bypasses that permission check, but does not turn a manual install into a policy
  install.
    - Only a real policy install may return promises from blocking handlers. This port uses them to hold requests while
      the filtering engine starts.
    - A manual install instead temporarily cancels subresource requests during startup and reloads affected tabs after
      the engine is ready, like Chrome on MV2. Normal filtering decisions are synchronous after startup.
- `chrome.tabs.executeScript`, `chrome.tabs.insertCSS`, and `chrome.tabs.removeCSS` are implemented with
  `chrome.scripting` and `chrome.userScripts`.
- Small DOM and `XMLHttpRequest` shims provide the background-page APIs uBO uses, and a periodic extension API call
  keeps the service worker active.
- Web Workers run in a lazily created offscreen document and communicate with the service worker through message ports.

## Release History

[Releases Page][Releases]

## Translations

Help translate uBO via [Crowdin][Crowdin].

## About

[Manifesto][Manifesto]

[Privacy Policy][Privacy Policy]

[GPLv3 License][License]

Free. Open-source. For users by users. No donations sought.

If you ever want to contribute something, think about the people working hard to maintain the filter lists you are using, which are available to use by all for free.


<!----------------------------------------------------------------------------->

[Peter Lowe's Blocklist]: https://pgl.yoyo.org/adservers/
[Malicious Blocklist]: https://gitlab.com/malware-filter/urlhaus-filter#malicious-url-blocklist
[Performance]: https://www.debugbear.com/blog/chrome-extensions-website-performance#the-impact-of-ad-blocking-on-website-performance
[EasyPrivacy]: https://easylist.to/#easyprivacy
[Thunderbird]: https://addons.thunderbird.net/thunderbird/addon/ublock-origin/
[EasyList]: https://easylist.to/#easylist
[Mozilla]: https://addons.mozilla.org/addon/ublock-origin/
[Crowdin]: https://crowdin.com/project/ublock
[Reddit]: https://www.reddit.com/r/uBlockOrigin/
[Theft]: https://x.com/LeaVerou/status/518154828166725632
[Opera]: https://addons.opera.com/extensions/details/ublock/
[Edge]: https://microsoftedge.microsoft.com/addons/detail/ublock-origin/odfafepnkmbhccpbejgmiehpchacaeak
[NPM]: https://www.npmjs.com/package/@gorhill/ubo-core

[Manifesto]: MANIFESTO.md
[License]: LICENSE.txt

[Nicole Rolls]: https://github.com/nicole-ashley

<!---------------------------------[ Internal ]-------------------------------->

[Manual Installation]: https://github.com/gorhill/uBlock/tree/master/dist#install
[Extended Syntax]: https://github.com/gorhill/uBlock/wiki/Static-filter-syntax#extended-syntax
[Privacy Policy]: https://github.com/gorhill/uBlock/wiki/Privacy-policy
[uBO Filters]: https://github.com/uBlockOrigin/uAssets/tree/master/filters
[Permissions]: https://github.com/gorhill/uBlock/wiki/Permissions
[Commit Rate]: https://github.com/gorhill/uBlock/commits/master
[Works Best]: https://github.com/gorhill/uBlock/wiki/uBlock-Origin-works-best-on-Firefox
[Deployment]: https://github.com/gorhill/uBlock/wiki/Deploying-uBlock-Origin
[Blocking]: https://github.com/gorhill/uBlock/wiki/Blocking-mode
[Releases]: https://github.com/gorhill/uBlock/releases
[Issues]: https://github.com/uBlockOrigin/uBlock-issues/issues
[Beta]: https://github.com/gorhill/uBlock/blob/master/dist/README.md#for-beta-version
[Wiki]: https://github.com/gorhill/uBlock/wiki

<!----------------------------------[ Badges ]--------------------------------->

[Badge Localization]: https://d322cqt584bo4o.cloudfront.net/ublock/localized.svg
[Badge Commits]: https://img.shields.io/github/commit-activity/m/gorhill/ublock?label=Commits
[Badge Mozilla]: https://img.shields.io/amo/rating/ublock-origin?label=Firefox
[Badge License]: https://img.shields.io/badge/License-GPLv3-blue.svg
[Badge Chrome]: https://img.shields.io/chrome-web-store/rating/cjpalhdlnbpafiamejdnhcphjbkeiagm?label=Chrome
[Badge Edge]: https://img.shields.io/badge/dynamic/json?label=Edge&color=brightgreen&query=%24.averageRating&suffix=%2F%35&url=https%3A%2F%2Fmicrosoftedge.microsoft.com%2Faddons%2Fgetproductdetailsbycrxid%2Fodfafepnkmbhccpbejgmiehpchacaeak
[Badge Issues]: https://img.shields.io/github/issues/uBlockOrigin/uBlock-issues
[Badge NPM]: https://img.shields.io/npm/v/@gorhill/ubo-core
