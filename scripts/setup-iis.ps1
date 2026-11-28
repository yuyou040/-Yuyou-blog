# =============================================================
# setup-iis.ps1 - IIS one-shot deploy for the DYNAMIC ASP site
# (run AS ADMINISTRATOR)
#
#   powershell -ExecutionPolicy Bypass -File scripts\setup-iis.ps1
#   powershell -ExecutionPolicy Bypass -File scripts\setup-iis.ps1 -Port 8080
#
# Creates ONE site:
#   YuyouBlog -> <project>\public   (default port 8080)
#
#   public/ is the live site root: index.asp, post.asp, ... run
#   server-side and read content/posts/*.html + config.ini at
#   request time (no build step). .asp runs via the IIS-global handler
#   (web.config does NOT register it); web.config sets the default
#   document, disables directory browsing, and blocks raw access to
#   config.ini / *.html / inc/ / content/ / _prewarm.asp.
#
# Does:
#   1. enable classic ASP (IIS 7.5+ registry switch)
#   2. (re)create the site pointing at public/
#   3. recycle the app pool so the registry switch takes effect
#
# The site is read-only (no disk writes); safe to expose.
# =============================================================
param(
    [int]$Port = 8080,
    [string]$SiteName = "YuyouBlog"
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$webRoot = Join-Path $root "public"
if (-not (Test-Path (Join-Path $webRoot "index.asp"))) {
    throw "Dynamic site root missing: $webRoot\index.asp not found."
}
if (-not (Test-Path (Join-Path $webRoot "web.config"))) {
    throw "Site config missing: $webRoot\web.config not found."
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw "Please run this script as administrator (right-click -> Run as administrator)."
}

$appcmd = Join-Path $env:windir "System32\inetsrv\appcmd.exe"
$aspDll = Join-Path $env:windir "System32\inetsrv\asp.dll"
if (-not (Test-Path $aspDll)) {
    throw "IIS ASP role service is not installed. Server Manager -> Add Roles and Features -> Web Server (IIS) -> Development Tools -> ASP, then re-run."
}

# 1) classic ASP enable switch (IIS 7.5+ defaults to OFF)
$reg = "HKLM:\SOFTWARE\Microsoft\InetStp\ASP"
if (-not (Test-Path $reg)) { New-Item -Path $reg -Force | Out-Null }
Set-ItemProperty -Path $reg -Name "EnableASP" -Value 1 -Type DWord

# 2) drop any existing site with the same name (exact match)
& $appcmd delete site /name:$SiteName 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) { Write-Host "Removed existing site $SiteName" }

# 3) dynamic site -> public (live .asp pages)
& $appcmd add site /name:$SiteName /path:"$webRoot" /port:$Port | Out-Null

# 4) refresh app pool so the registry switch takes effect
& $appcmd recycle app "DefaultAppPool" 2>$null | Out-Null

Write-Host ""
Write-Host "Done:"
Write-Host ("  Site {0} -> {1}" -f $SiteName, $webRoot)
Write-Host ("        http://localhost:{0}/" -f $Port)
Write-Host ""
Write-Host "  Pages:"
Write-Host ("    http://localhost:{0}/index.asp           (home + pagination ?page=N)" -f $Port)
Write-Host ("    http://localhost:{0}/post.asp?f=<file>  (article)" -f $Port)
Write-Host ("    http://localhost:{0}/archives.asp       (?year=YYYY)" -f $Port)
Write-Host ("    http://localhost:{0}/tags.asp           (tag cloud)" -f $Port)
Write-Host ("    http://localhost:{0}/tag.asp?name=..    (tag list)" -f $Port)
Write-Host ("    http://localhost:{0}/category.asp?name=.. (category list)" -f $Port)
Write-Host ("    http://localhost:{0}/search.asp?q=..    (search)" -f $Port)
Write-Host ("    http://localhost:{0}/links.asp          (friend links)" -f $Port)
Write-Host ("    http://localhost:{0}/moments.asp        (moments feed, ?page=N)" -f $Port)
