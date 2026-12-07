#!/usr/bin/env bash
#
# Generate the declarativeNetRequest rulesets used as the network-blocking
# fallback when webRequestBlocking is not granted (sideloaded CRX installs).
#
# Output:  dist/dnr-rulesets/rulesets/main/*.json
# Cache:   dist/mv3-data/ (persistent, reused across builds)
#
# This script assumes a linux environment

set -e

BUNDLE=dist/dnr-bundle
OUTPUT=dist/dnr-rulesets

if [ ! -f "$BUNDLE/make-rulesets.js" ]; then
    echo "*** DNR fallback: preparing ruleset generator bundle"
    rm -rf "$BUNDLE"
    mkdir -p "$BUNDLE"
    ./tools/make-nodejs.sh "$BUNDLE"
    cp platform/mv3/*.json "$BUNDLE"/
    cp platform/mv3/*.js "$BUNDLE"/
    cp platform/mv3/*.mjs "$BUNDLE"/
    cp platform/mv3/extension/js/ubo-parser.js "$BUNDLE"/js/
    cp platform/mv3/extension/js/utils.js "$BUNDLE"/js/
    cp src/lib/punycode.js "$BUNDLE"/js/
    cp -R src/lib/regexanalyzer "$BUNDLE"/js/
    cp src/js/publicsuffix.js "$BUNDLE"/js/
    cp -R src/js/resources "$BUNDLE"/js/
    cp src/js/trusted-tokens.js "$BUNDLE"/js/
    cp -R platform/mv3/scriptlets "$BUNDLE"/
    cp -R platform/mv3/extension/js/offscreen "$BUNDLE"/js/
    cp src/js/regex-analyzer.js "$BUNDLE"/js/offscreen/
    cp src/js/make-scriptlets.js "$BUNDLE"/js/offscreen/
    cp src/js/make-utils.js "$BUNDLE"/js/offscreen/
    cp src/js/safe-replace.js "$BUNDLE"/js/offscreen/
    cp src/js/scriptlet.template.js "$BUNDLE"/js/offscreen/
    cp src/js/scriptlet-begin.template.js "$BUNDLE"/js/offscreen/
    cp src/js/scriptlet-end.template.js "$BUNDLE"/js/offscreen/
    mkdir -p "$BUNDLE"/web_accessible_resources
    cp src/web_accessible_resources/* "$BUNDLE"/web_accessible_resources/
    cp -R platform/mv3/chromium "$BUNDLE"/
fi

echo "*** DNR fallback: generating rulesets"
rm -rf "$OUTPUT"
mkdir -p "$OUTPUT"
# make-rulesets.js requires a manifest.json in the output directory (it
# patches it in place); the chromium build script only consumes
# rulesets/main/ and patches its own manifest, so this is throwaway input.
cp platform/chromium/manifest.json "$OUTPUT"/manifest.json

OUTPUT=$(cd "$OUTPUT" && pwd)
( cd "$BUNDLE" && node --no-warnings make-rulesets.js output="$OUTPUT" platform=chromium )

echo "*** DNR fallback: rulesets ready in $OUTPUT/rulesets/main/"
