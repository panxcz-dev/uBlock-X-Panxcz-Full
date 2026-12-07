#!/usr/bin/env bash
#
# install-policy.sh — register uBlock X Panxcz as a force-installed
# (admin/policy) Chromium extension so the full webRequest engine runs.
#
# Run with sudo on Linux/macOS. On Windows use install-policy-windows.ps1.
#
# After running this, fully quit and reopen the browser. Chrome downloads the
# CRX from the GitHub release update URL and installs it as installType "admin".
# Then open the extension's details page and enable "Allow User Scripts".
#
# Usage:
#   sudo bash install-policy.sh            # auto-detect browser
#   sudo bash install-policy.sh chrome     # force Google Chrome
#   sudo bash install-policy.sh chromium   # force Chromium
#   sudo bash install-policy.sh edge       # force Microsoft Edge
#   sudo bash install-policy.sh brave      # force Brave
#
# Uninstall:
#   sudo bash install-policy.sh --remove
#
set -euo pipefail

EXT_ID="nkfhnmjpbkimpjhdkioopjhnpnigopjh"
UPDATE_URL="https://github.com/panxcz-dev/uBlock-X-Panxcz-Full/releases/latest/download/update.xml"

err() { printf '%s\n' "$*" >&2; }

# --- OS detection -----------------------------------------------------------

OS="$(uname -s)"
case "$OS" in
    Linux*)  PLATFORM=linux ;;
    Darwin*) PLATFORM=macos  ;;
    *) err "Unsupported OS: $OS (use install-policy-windows.ps1 on Windows)"; exit 1 ;;
esac

if [ "$(id -u)" -ne 0 ] && [ -z "${UBO_POLICY_PREFIX:-}" ]; then
    err "This script writes system policy; run it with sudo."
    exit 1
fi

# --- Remove -----------------------------------------------------------------

if [ "${1:-}" = "--remove" ]; then
    P="${UBO_POLICY_PREFIX:-}"
    echo "Removing uBlock X Panxcz policy..."
    case "$PLATFORM" in
        linux)
            for d in \
                /etc/opt/chrome/policies/managed \
                /etc/chromium/policies/managed \
                /etc/opt/edge/policies/managed \
                /etc/brave/policies/managed
            do
                f="${P}${d}/ubo-panxcz.json"
                [ -f "$f" ] && rm -f "$f" && echo "  removed $f"
            done
            ;;
        macos)
            for b in com.google.Chrome org.chromium.Chromium com.microsoft.edgemac com.brave.Browser; do
                f="${P}/Library/Managed Preferences/$b.plist"
                [ -f "$f" ] && rm -f "$f" && echo "  removed $f"
            done
            ;;
    esac
    echo "Done. Fully quit and reopen your browser."
    exit 0
fi

# --- Browser detection ------------------------------------------------------

REQUESTED="${1:-auto}"

detect_browser() {
    case "$PLATFORM" in
        linux)
            for b in google-chrome google-chrome-stable chromium chromium-browser microsoft-edge microsoft-edge-stable brave brave-browser; do
                if command -v "$b" >/dev/null 2>&1; then
                    case "$b" in
                        google-chrome|google-chrome-stable) echo chrome ;;
                        chromium|chromium-browser)         echo chromium ;;
                        microsoft-edge|microsoft-edge-stable) echo edge ;;
                        brave|brave-browser)               echo brave ;;
                    esac
                    return 0
                fi
            done
            # check well-known binary paths
            for p in /opt/google/chrome/chrome /usr/bin/google-chrome /usr/bin/chromium /opt/microsoft/msedge/msedge /opt/brave.com/brave/brave-browser; do
                [ -x "$p" ] || continue
                case "$p" in
                    *google/chrome*|*google-chrome*) echo chrome ;;
                    *chromium*)                      echo chromium ;;
                    *msedge*)                        echo edge ;;
                    *brave*)                         echo brave ;;
                esac
                return 0
            done
            ;;
        macos)
            for app in "Google Chrome" "Chromium" "Microsoft Edge" "Brave Browser"; do
                [ -d "/Applications/$app.app" ] || continue
                case "$app" in
                    "Google Chrome")   echo chrome ;;
                    "Chromium")         echo chromium ;;
                    "Microsoft Edge")   echo edge ;;
                    "Brave Browser")    echo brave ;;
                esac
                return 0
            done
            ;;
    esac
    return 1
}

if [ "$REQUESTED" = "auto" ]; then
    BROWSER="$(detect_browser)" || { err "Could not detect a Chromium-based browser. Pass one: chrome|chromium|edge|brave"; exit 1; }
else
    BROWSER="$REQUESTED"
fi
echo "Browser: $BROWSER"

ENTRY="$EXT_ID;$UPDATE_URL"

install_linux() {
    case "$1" in
        chrome)   DIR=/etc/opt/chrome/policies/managed ;;
        chromium) DIR=/etc/chromium/policies/managed ;;
        edge)     DIR=/etc/opt/edge/policies/managed ;;
        brave)    DIR=/etc/brave/policies/managed ;;
        *) err "Unknown browser: $1"; exit 1 ;;
    esac
    # UBO_POLICY_PREFIX is a test hook so the installer can be exercised
    # without root (e.g. UBO_POLICY_PREFIX=/tmp/x).
    DIR="${UBO_POLICY_PREFIX:-}${DIR}"
    mkdir -p "$DIR"
    f="$DIR/ubo-panxcz.json"
    cat > "$f" <<EOF
{
  "ExtensionInstallForcelist": ["$ENTRY"]
}
EOF
    chmod 644 "$f"
    echo "Wrote $f"
    echo ""
    echo "  Extension ID : $EXT_ID"
    echo "  Update URL    : $UPDATE_URL"
    echo ""
    echo "Next: fully quit $1 (Cmd+Q / killall), reopen, visit chrome://policy"
    echo "to verify ExtensionInstallForcelist, then open the extension details"
    echo "and enable 'Allow User Scripts'."
}

install_macos() {
    case "$1" in
        chrome)   BID=com.google.Chrome ;;
        chromium) BID=org.chromium.Chromium ;;
        edge)     BID=com.microsoft.edgemac ;;
        brave)    BID=com.brave.Browser ;;
        *) err "Unknown browser: $1"; exit 1 ;;
    esac
    PLIST="/Library/Managed Preferences/$BID.plist"
    mkdir -p "$(dirname "$PLIST")"
    # Chrome on macOS reads managed preferences as a plist with an array.
    /usr/libexec/PlistBuddy -c "Delete :ExtensionInstallForcelist" "$PLIST" 2>/dev/null || true
    /usr/libexec/PlistBuddy -c "Add :ExtensionInstallForcelist array" "$PLIST"
    /usr/libexec/PlistBuddy -c "Add :ExtensionInstallForcelist:0 string $ENTRY" "$PLIST"
    chown root:wheel "$PLIST"
    chmod 644 "$PLIST"
    echo "Wrote $PLIST"
    echo ""
    echo "  Extension ID : $EXT_ID"
    echo "  Update URL    : $UPDATE_URL"
    echo ""
    echo "Next: fully quit $1 (Cmd+Q), reopen, visit chrome://policy to verify,"
    echo "then open the extension details and enable 'Allow User Scripts'."
}

case "$PLATFORM" in
    linux) install_linux "$BROWSER" ;;
    macos) install_macos "$BROWSER" ;;
esac
