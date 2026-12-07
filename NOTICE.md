# uBlock X Panxcz — Full MV3 Port — Notice and attribution

**uBlock X Panxcz** is an **unofficial fork** that packages the full uBlock Origin
filtering engine as a Manifest V3 extension.

It is built on two upstream works:

1. **uBlock Origin** — the original full content blocker.
   - Author and copyright holder: **Raymond Hill** and contributors.
   - Upstream: <https://github.com/gorhill/uBlock>
   - License: GNU General Public License v3.0 or later.

2. **r58Playz/uBlock-mv3** — the full-engine Manifest V3 port used as the base.
   - Upstream: <https://github.com/r58Playz/uBlock-mv3>
   - License: GNU General Public License v3.0 or later.
   - The port keeps uBO's existing filtering engine and runs it in an MV3
     service worker, using `webRequestBlocking` granted through enterprise
     policy or the `--allowlisted-extension-id` Chrome flag.

Fork maintainer: **Panxcz** (<https://github.com/panxcz-dev>).

This fork is **not affiliated with, endorsed by, or supported by** Raymond Hill,
the uBlock Origin project, or the r58Playz/uBlock-mv3 project. Please do not
report issues caused by this fork to the upstream trackers.

## License

This project is distributed under the **GNU General Public License v3.0 or
later**. The original `LICENSE.txt` is kept unchanged. All original copyright
notices in source files are preserved.

Because this is a GPLv3 project, the complete corresponding source code for any
distributed build is available in this repository.

## Installation requirement

Chromium grants `webRequestBlocking` to Manifest V3 extensions only when the
extension is installed by enterprise policy, or when the browser is launched
with `--allowlisted-extension-id=<extension-id>`.

- A normal "Load unpacked" install will load the extension UI, but the blocking
  network filter will not be granted the permission it needs.
- On Chrome/Chromium, launch the browser with the flag every time, or deploy an
  enterprise policy.
- On Android, Chrome does not support extensions. Use a browser that supports
  full MV2 extensions instead (for example Kiwi Browser, Lemur Browser, or
  Mises Browser) or use the pure-MV3 Lite-based fork.

## Privacy

- No telemetry.
- No analytics.
- No remote code execution beyond the normal uBlock Origin filter-list update
  mechanism.
- The extension requests the permissions required by the full uBlock Origin
  engine, including `webRequest` and `webRequestBlocking`.
