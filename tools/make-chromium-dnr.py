#!/usr/bin/env python3
"""Patch the built chromium manifest with the DNR fallback rulesets.

Adds the declarativeNetRequest permission and declares the default
rulesets (all disabled at manifest level). They are enabled at runtime
by platform/chromium/patches.js only when webRequestBlocking is not
granted, i.e. for sideloaded (drag-dropped CRX) installs.
"""

import json
import sys

RULESET_IDS = [
    "ublock-filters",
    "easylist",
    "easyprivacy",
    "pgl",
    "ublock-badware",
    "urlhaus-full",
]


def main() -> None:
    path = sys.argv[1]
    with open(path, encoding="utf-8") as f:
        manifest = json.load(f)

    permissions = manifest.setdefault("permissions", [])
    if "declarativeNetRequest" not in permissions:
        permissions.append("declarativeNetRequest")

    manifest["declarative_net_request"] = {
        "rule_resources": [
            {"id": rid, "enabled": False, "path": f"rulesets/main/{rid}.json"}
            for rid in RULESET_IDS
        ]
    }

    with open(path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=2)
        f.write("\n")


if __name__ == "__main__":
    main()
