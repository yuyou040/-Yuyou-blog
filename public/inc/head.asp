<!DOCTYPE html>
<html color-mode="light">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title><%= hEsc(x_pageTitle) %>&nbsp;|&nbsp;<%= hEsc(D_Str(g_Site.Item("title"))) %></title>
    <link rel="icon" href="<%= g_Base %>img/favicon.ico">
    <script>
    /* Set the saved theme BEFORE the stylesheet loads so the first paint
       already uses the right mode (no light->dark flash/animation on refresh) */
    document.documentElement.setAttribute('color-mode', localStorage.getItem('color-mode') || 'light');
    </script>
    <%
    ' Cache-busting: version = last-modified minute of the newer CSS file,
    ' so any CSS edit forces browsers to fetch fresh styles (no stale layout).
    ' Reuses x_fso from common.asp; Server.MapPath fails (0171) on this
    ' Chinese/spaced site root, so the path is built from g_Root.
    x_cssM = x_fso.GetFile(g_Root & "css\index.css").DateLastModified
    x_cssM2 = x_fso.GetFile(g_Root & "css\static.css").DateLastModified
    If x_cssM2 > x_cssM Then x_cssM = x_cssM2
    x_cssVer = Year(x_cssM) & "-" & Month(x_cssM) & "-" & Day(x_cssM) & "-" & Hour(x_cssM) & "-" & Minute(x_cssM)
    %>
    <link rel="stylesheet" href="<%= g_Base %>css/index.css?v=<%= x_cssVer %>">
    <link rel="stylesheet" href="<%= g_Base %>css/static.css?v=<%= x_cssVer %>">
    <script type="text/javascript" src="<%= g_Base %>js/jquery-3.6.0.min.js"></script>
    <script type="text/javascript" src="<%= g_Base %>js/jquery.lazyload.min.js"></script>
    <script type="text/javascript" src="<%= g_Base %>js/main.js?v=<%= x_cssVer %>"></script>
</head>
