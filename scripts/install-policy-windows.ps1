# install-policy-windows.ps1
# Register uBlock X Panxcz as a force-installed (admin/policy) Chromium
# extension so the full webRequest engine runs.
#
# Run this in an elevated PowerShell (Run as Administrator).
#
# After running, fully quit and reopen the browser. Chrome downloads the CRX
# from the GitHub release update URL and installs it as installType "admin".
# Then open the extension details page and enable "Allow User Scripts".
#
# Usage:
#   .\install-policy-windows.ps1                 # auto-detect browser
#   .\install-policy-windows.ps1 -Browser chrome # force Google Chrome
#   .\install-policy-windows.ps1 -Browser edge    # force Microsoft Edge
#   .\install-policy-windows.ps1 -Browser brave   # force Brave
#   .\install-policy-windows.ps1 -Remove          # uninstall the policy

[CmdletBinding()]
param(
    [ValidateSet('auto','chrome','edge','brave')]
    [string]$Browser = 'auto',

    [switch]$Remove
)

$ExtId     = 'nkfhnmjpbkimpjhdkioopjhnpnigopjh'
$UpdateUrl = 'https://github.com/panxcz-dev/uBlock-X-Panxcz-Full/releases/latest/download/update.xml'
$Entry     = "$ExtId;$UpdateUrl"

$PolicyPaths = @{
    chrome = 'HKLM:\SOFTWARE\Policies\Google\Chrome\ExtensionInstallForcelist'
    edge   = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge\ExtensionInstallForcelist'
    brave  = 'HKLM:\SOFTWARE\Policies\BraveSoftware\Brave\ExtensionInstallForcelist'
}

# --- Remove -----------------------------------------------------------------

if ($Remove) {
    Write-Host "Removing uBlock X Panxcz policy..."
    foreach ($name in $PolicyPaths.Values) {
        if (Test-Path $name) {
            $vals = Get-ItemProperty $name
            foreach ($p in $vals.PSObject.Properties) {
                if ($p.Value -like "*$ExtId*") {
                    Remove-ItemProperty -Path $name -Name $p.Name -ErrorAction SilentlyContinue
                    Write-Host "  removed $($p.Name) from $name"
                }
            }
            # delete key if empty
            $remaining = (Get-Item $name).Property
            if (-not $remaining) { Remove-Item $name -ErrorAction SilentlyContinue }
        }
    }
    Write-Host "Done. Fully quit and reopen your browser."
    return
}

# --- Elevation check --------------------------------------------------------

$principal = New-Object Security.Principal.WindowsPrincipal(
    [Security.Principal.WindowsIdentity]::GetCurrent()
)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error "Run this in an elevated PowerShell (Run as Administrator)."
    exit 1
}

# --- Browser detection ------------------------------------------------------

$Target = $Browser
if ($Target -eq 'auto') {
    $paths = @{
        chrome = @(
            "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
            "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe"
        )
        edge   = @(
            "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
            "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
        )
        brave  = @(
            "$env:ProgramFiles\BraveSoftware\Brave-Browser\Application\brave.exe",
            "${env:ProgramFiles(x86)}\BraveSoftware\Brave-Browser\Application\brave.exe"
        )
    }
    foreach ($k in 'chrome','edge','brave') {
        foreach ($p in $paths[$k]) {
            if (Test-Path $p) { $Target = $k; break }
        }
        if ($Target -ne 'auto') { break }
    }
    if ($Target -eq 'auto') {
        Write-Error "Could not detect a Chromium-based browser. Pass -Browser chrome|edge|brave."
        exit 1
    }
}
Write-Host "Browser: $Target"

# --- Write registry ---------------------------------------------------------

$key = $PolicyPaths[$Target]
if (-not (Test-Path $key)) { New-Item $key -Force | Out-Null }

# find next free index
$existing = @(Get-Item $key).Property | Where-Object { $_ -match '^\d+$' }
$idx = 1
if ($existing.Count -gt 0) { $idx = ([int]($existing | Sort-Object {[int]$_} | Select-Object -Last 1)) + 1 }

Set-ItemProperty -Path $key -Name $idx -Value $Entry -Type String
Write-Host "Wrote $key\$idx = $Entry"
Write-Host ""
Write-Host "  Extension ID : $ExtId"
Write-Host "  Update URL    : $UpdateUrl"
Write-Host ""
Write-Host "Next: fully quit $Target, reopen, visit chrome://policy to verify"
Write-Host "ExtensionInstallForcelist, then open the extension details and enable"
Write-Host "'Allow User Scripts'."
