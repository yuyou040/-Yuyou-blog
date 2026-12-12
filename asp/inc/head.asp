<%
' --- theme: explicit cookie > host-clock default ------------------------------
' IIS runs on this machine, so Hour(Now) IS the local computer time:
' dark 18:00-05:59, light 06:00-17:59. A saved cookie always wins.
' ?theme=dark|light on ANY page sets a 1-year cookie, then redirects to the
' same URL with the theme param stripped, so links stay clean.
' This is the no-JS fallback; footer.asp overrides the click to swap instantly.
x_autoMode = "light"
If Hour(Now) >= 18 Or Hour(Now) < 6 Then x_autoMode = "dark"
' Request.Cookies("x") returns an OBJECT here (D_Str would flatten it to ""),
' so coerce with & "" -- the default property yields the value when present.
x_colorMode = LCase(Request.Cookies("cmode") & "")
If x_colorMode <> "dark" And x_colorMode <> "light" Then x_colorMode = x_autoMode
x_qs = ""
For Each x_k In Request.QueryString
    If LCase(x_k) <> "theme" Then
        If Len(x_qs) > 0 Then x_qs = x_qs & "&"
        x_qs = x_qs & Server.URLEncode(x_k) & "=" & Server.URLEncode(Request.QueryString(x_k))
    End If
Next
' Pages are served from asp/ but published at the site root (see the rewrite
' rule in web.config), so map SCRIPT_NAME back to its public URL: the theme
' toggle and the post-cookie redirect then stay free of the internal folder.
x_self = Request.ServerVariables("SCRIPT_NAME")
If Len(g_Base) > 0 And Len(x_self) > Len(g_Base) Then
    If LCase(Left(x_self, Len(g_Base))) = LCase(g_Base) Then
        x_self = g_Pub & Mid(x_self, Len(g_Base) + 1)
    End If
End If
If LCase(x_self) = LCase(g_Pub & "index.asp") Then x_self = g_Pub
' NOTE: Request.QueryString("x") is an IStringList OBJECT, so D_Str() would
' flatten it to "" -- compare directly, VBScript coerces via the default prop.
x_reqTheme = LCase(Request.QueryString("theme"))
If x_reqTheme = "dark" Or x_reqTheme = "light" Then
    x_colorMode = x_reqTheme
    Response.Cookies("cmode") = x_reqTheme
    Response.Cookies("cmode").Path = "/"
    Response.Cookies("cmode").Expires = Date + 365
    x_cleanUrl = x_self
    If Len(x_qs) > 0 Then x_cleanUrl = x_cleanUrl & "?" & x_qs
    Response.Redirect x_cleanUrl
End If
' toggle href used by inc/header.asp: same URL + theme=<opposite>
x_themeUrl = x_self & "?"
If Len(x_qs) > 0 Then x_themeUrl = x_themeUrl & x_qs & "&"
If x_colorMode = "dark" Then
    x_themeUrl = x_themeUrl & "theme=light"
Else
    x_themeUrl = x_themeUrl & "theme=dark"
End If
%>
<!DOCTYPE html>
<html color-mode="<%= x_colorMode %>">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title><%= hEsc(x_pageTitle) %>&nbsp;|&nbsp;<%= hEsc(D_Str(g_Site.Item("title"))) %></title>
    <link rel="icon" href="<%= g_SiteBase %>img/favicon.ico">
    <%
    ' Cache-busting: version = last-modified minute of the newer CSS file,
    ' so any CSS edit forces browsers to fetch fresh styles (no stale layout).
    ' Reuses x_fso from common.asp; Server.MapPath fails (0171) on this
    ' Chinese/spaced site root, so the path is built from g_Root.
    x_cssM = x_fso.GetFile(g_Root & "css\index.css").DateLastModified
    x_cssM2 = x_fso.GetFile(g_Root & "css\static.css").DateLastModified
    If x_cssM2 > x_cssM Then x_cssM = x_cssM2
    x_cssM3 = x_fso.GetFile(g_Root & "css\home.css").DateLastModified
    If x_cssM3 > x_cssM Then x_cssM = x_cssM3
    x_cssVer = Year(x_cssM) & "-" & Month(x_cssM) & "-" & Day(x_cssM) & "-" & Hour(x_cssM) & "-" & Minute(x_cssM) & "-" & Second(x_cssM)
    %>
    <link rel="stylesheet" href="<%= g_SiteBase %>css/index.css?v=<%= x_cssVer %>">
    <link rel="stylesheet" href="<%= g_SiteBase %>css/static.css?v=<%= x_cssVer %>">
    <link rel="stylesheet" href="<%= g_SiteBase %>css/home.css?v=<%= x_cssVer %>">
    <!-- 全站没有依赖 JS 的功能：窄屏自适应由 css/index.css 末尾的媒体查询重排
         （原先用 fitViewport 把 1200px 设计稿整体 zoom 缩小，已移除）；
         唯一的脚本在 footer.asp，只做主题即时切换的渐进增强，禁用后按钮回落为链接 -->
</head>
