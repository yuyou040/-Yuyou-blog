' =============================================================
' setup-iis.vbs - IIS one-shot deploy for the DYNAMIC ASP site
' (run AS ADMINISTRATOR)
'
'   cscript //nologo setup-iis.vbs
'   cscript //nologo setup-iis.vbs 8080
'   cscript //nologo setup-iis.vbs 8080 YuyouBlog
'
' Creates ONE site:
'   <SiteName> -> <repository root>   (default port 8080, name YuyouBlog)
'
'   The repository root is the live site root: index.asp, post.asp, ...
'   render server-side from the prebuilt inc/site-cache.dat payload. The
'   local build-cache.vbs command parses content/posts + config.ini. .asp
'   runs via the IIS-global handler (web.config does NOT register it);
'   web.config sets the default document, disables directory browsing,
'   and blocks raw access to config.ini / *.html / inc/ / content/ /
'   _prewarm.asp.
'
' Does:
'   1. build the data cache with cscript
'   2. enable classic ASP (IIS 7.5+ registry switch)
'   3. (re)create the site pointing at public/
'   4. recycle the app pool so the registry switch takes effect
'
' The running site is read-only (no request-time disk writes).
' =============================================================
Option Explicit

Dim x_wsh, x_fso, x_script, x_root, x_webRoot
Dim x_port, x_siteName, x_appcmd, x_aspDll, x_cscript, x_builder, x_rc

Set x_wsh = CreateObject("WScript.Shell")
Set x_fso = CreateObject("Scripting.FileSystemObject")

' --- arguments: [port] [siteName], defaults 8080 / YuyouBlog ---
x_port = 8080
x_siteName = "YuyouBlog"
If WScript.Arguments.Count >= 1 Then
    If Not IsNumeric(WScript.Arguments(0)) Then
        WScript.Echo "Invalid port: " & WScript.Arguments(0)
        WScript.Quit 1
    End If
    x_port = CLng(WScript.Arguments(0))
End If
If WScript.Arguments.Count >= 2 Then x_siteName = WScript.Arguments(1)

' --- paths (derived from script location, not the current directory) ---
x_script = WScript.ScriptFullName
x_root = x_fso.GetParentFolderName(x_script)
x_webRoot = x_root
x_appcmd = x_fso.BuildPath(x_wsh.ExpandEnvironmentStrings("%windir%"), "System32\inetsrv\appcmd.exe")
x_aspDll = x_fso.BuildPath(x_wsh.ExpandEnvironmentStrings("%windir%"), "System32\inetsrv\asp.dll")
x_cscript = x_fso.BuildPath(x_wsh.ExpandEnvironmentStrings("%windir%"), "System32\cscript.exe")
x_builder = x_fso.BuildPath(x_fso.GetParentFolderName(x_script), "build-cache.vbs")

' --- pre-flight checks ---
If Not x_fso.FileExists(x_fso.BuildPath(x_webRoot, "asp\index.asp")) Then
    WScript.Echo "Dynamic site root missing: " & x_webRoot & "\asp\index.asp not found."
    WScript.Quit 1
End If
' web.config contains a <rewrite> section: without the URL Rewrite module the
' whole site answers 500.19, so fail loudly here instead of at first request.
If Not x_fso.FileExists(x_fso.BuildPath(x_wsh.ExpandEnvironmentStrings("%windir%"), "System32\inetsrv\rewrite.dll")) Then
    WScript.Echo "IIS URL Rewrite module not installed; web.config needs it (<rewrite> block)."
    WScript.Echo "Install from https://www.iis.net/downloads/microsoft/url-rewrite and re-run."
    WScript.Quit 1
End If
If Not x_fso.FileExists(x_fso.BuildPath(x_webRoot, "web.config")) Then
    WScript.Echo "Site config missing: " & x_webRoot & "\web.config not found."
    WScript.Quit 1
End If
If Not x_fso.FileExists(x_aspDll) Then
    WScript.Echo "IIS ASP role service is not installed. Server Manager -> Add Roles and Features -> Web Server (IIS) -> Development Tools -> ASP, then re-run."
    WScript.Quit 1
End If

' --- administrator check (net session succeeds only for admins) ---
x_rc = x_wsh.Run("cmd /c net session >nul 2>&1", 0, True)
If x_rc <> 0 Then
    WScript.Echo "Please run this script as administrator (right-click -> Run as administrator)."
    WScript.Quit 1
End If

' --- 1) prebuild the data cache before changing the live site ---
WScript.Echo "[1/5] Building data cache..."
x_rc = x_wsh.Run(Q(x_cscript) & " //nologo " & Q(x_builder), 0, True)
If x_rc <> 0 Then
    WScript.Echo "Cache build failed with exit code " & x_rc & "."
    WScript.Quit 1
End If

' --- 2) classic ASP enable switch (IIS 7.5+ defaults to OFF) ---
WScript.Echo "[2/5] Enabling Classic ASP..."
x_wsh.RegWrite "HKLM\SOFTWARE\Microsoft\InetStp\ASP\EnableASP", 1, "REG_DWORD"

' --- 3) comments folder: ASP creates it on demand, but IIS needs write access ---
WScript.Echo "[3/5] Preparing comments folder (flat-file comment store)..."
x_comments = x_fso.BuildPath(x_webRoot, "comments")
If Not x_fso.FolderExists(x_comments) Then x_fso.CreateFolder x_comments
' pending holds comments that are waiting for review; the grant below is
' inherited, so creating it here only makes the first post faster.
If Not x_fso.FolderExists(x_fso.BuildPath(x_comments, "pending")) Then x_fso.CreateFolder x_fso.BuildPath(x_comments, "pending")
x_rc = x_wsh.Run("cmd /c icacls " & Q(x_comments) & " /grant " & Q("*S-1-5-32-568:(OI)(CI)M") & " >nul 2>&1", 0, True)
If x_rc <> 0 Then
    WScript.Echo "  Warning: could not grant IIS_IUSRS write access to comments (exit " & x_rc & ")."
    WScript.Echo "  Posting comments will fail until the folder is writable by the app pool identity."
End If

' --- 4) drop any existing site with the same name, then create ---
WScript.Echo "[4/5] (Re)creating site " & x_siteName & "..."
x_rc = x_wsh.Run(Q(x_appcmd) & " delete site /name:" & Q(x_siteName), 0, True)
If x_rc = 0 Then WScript.Echo "  Removed existing site " & x_siteName
x_rc = x_wsh.Run(Q(x_appcmd) & " add site /name:" & Q(x_siteName) & " /path:" & Q(x_webRoot) & " /port:" & x_port, 0, True)
If x_rc <> 0 Then
    WScript.Echo "Failed to create site (exit code " & x_rc & ")."
    WScript.Quit 1
End If

' --- 4) recycle the app pool so the registry switch takes effect ---
WScript.Echo "[5/5] Recycling DefaultAppPool..."
x_wsh.Run Q(x_appcmd) & " recycle app " & Q("DefaultAppPool"), 0, True

WScript.Echo ""
WScript.Echo "Done:"
WScript.Echo "  Site " & x_siteName & " -> " & x_webRoot
WScript.Echo "        http://localhost:" & x_port & "/"
WScript.Echo ""
WScript.Echo "  Pages:"
WScript.Echo "    http://localhost:" & x_port & "/index.asp       (home + pagination ?page=N; site root is canonical)"
WScript.Echo "    http://localhost:" & x_port & "/post.asp?f=<file> (article)"
WScript.Echo "    http://localhost:" & x_port & "/archives.asp    (?year=YYYY)"
WScript.Echo "    http://localhost:" & x_port & "/tagcloud.asp    (tag cloud)"
WScript.Echo "    http://localhost:" & x_port & "/taglist.asp?name=.. (tag list)"
WScript.Echo "    http://localhost:" & x_port & "/category.asp?name=.. (category list)"
WScript.Echo "    http://localhost:" & x_port & "/search.asp?q=.. (search)"
WScript.Echo "    http://localhost:" & x_port & "/links.asp       (friend links)"
WScript.Echo "    http://localhost:" & x_port & "/moments.asp     (moments feed, ?page=N)"

' --- helper: wrap a value in double quotes for command lines ---
Function Q(s)
    Q = Chr(34) & s & Chr(34)
End Function
