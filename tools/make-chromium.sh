#!/usr/bin/env bash
#
# This script assumes a linux environment

set -e

echo "*** uBlock0.chromium: Creating web store package"

DES=dist/build/uBlock0.chromium
rm -rf $DES
mkdir -p $DES

echo "*** uBlock0.chromium: Copying common files"
bash ./tools/copy-common-files.sh $DES

# Chromium-specific
echo "*** uBlock0.chromium: Copying chromium-specific files"
cp platform/chromium/*.js   $DES/js/
cp platform/chromium/*.html $DES/
cp platform/chromium/*.json $DES/

# Chrome store-specific
cp -R $DES/_locales/nb $DES/_locales/no

echo "*** uBlock0.chromium: Generating meta..."
python3 tools/make-chromium-meta.py $DES/

# declarativeNetRequest fallback rulesets. Chrome only grants
# webRequestBlocking to policy-installed extensions, so a drag-dropped
# CRX needs DNR to block anything at all.
if [ "$UBO_SKIP_DNR" != "1" ]; then
    echo "*** uBlock0.chromium: Generating DNR fallback rulesets"
    bash ./tools/make-dnr-rulesets.sh
fi
if [ -f dist/dnr-rulesets/rulesets/main/ublock-filters.json ]; then
    echo "*** uBlock0.chromium: Embedding DNR fallback rulesets"
    mkdir -p $DES/rulesets/main
    for ruleset in ublock-filters easylist easyprivacy pgl ublock-badware urlhaus-full; do
        cp dist/dnr-rulesets/rulesets/main/"$ruleset".json $DES/rulesets/main/
    done
    python3 tools/make-chromium-dnr.py $DES/manifest.json
else
    echo "*** uBlock0.chromium: No DNR rulesets available, fallback disabled"
fi

if [ "$1" = all ]; then
    echo "*** uBlock0.chromium: Creating plain package..."
    pushd $(dirname $DES/) > /dev/null
    zip uBlock0.chromium.zip -qr $(basename $DES/)/*
    popd > /dev/null
elif [ -n "$1" ]; then
    echo "*** uBlock0.chromium: Creating versioned package..."
    pushd $(dirname $DES/) > /dev/null
    zip uBlock0_"$1".chromium.zip -qr $(basename $DES/)/*
    popd > /dev/null
fi

echo "*** uBlock0.chromium: Package done."
