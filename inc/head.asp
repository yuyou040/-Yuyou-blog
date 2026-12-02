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
    <script>
    /* Site script (vanilla JS, inlined; no external library needed).
       Theme / viewport fit / search entry / back-to-top only.
       Date + nav highlight are server-rendered in inc/header.asp;
       images use the native loading="lazy" attribute. */
    (function () {
        function ready(fn) {
            if (document.readyState !== 'loading') fn();
            else document.addEventListener('DOMContentLoaded', fn);
        }
        ready(function () {
            var basePath = '';

            // Narrow screens: zoom the fixed 1200px layout (zoom affects layout,
            // transform:scale does not, so scrollbars stay correct).
            function fitViewport() {
                var w = document.documentElement.clientWidth;
                document.body.style.zoom = w < 1101 ? String(w / 1200) : '';
            }
            fitViewport();
            window.addEventListener('resize', fitViewport);

            // Theme: color-mode on <html> + page background image
            function applyTheme(mode) {
                document.documentElement.setAttribute('color-mode', mode);
                try { localStorage.setItem('color-mode', mode); } catch (e) { }
                document.body.style.background = 'url(' + basePath + 'img/' + (mode === 'dark' ? 'bg2.jpg' : 'bg.jpg') + ')';
                document.body.style.transition = '0.4s';
            }
            var saved = null;
            try { saved = localStorage.getItem('color-mode'); } catch (e) { }
            applyTheme(saved || 'light');
            var toggles = document.querySelectorAll('.theme-toggle'), t;
            for (t = 0; t < toggles.length; t++) {
                toggles[t].addEventListener('click', function () {
                    var cur = document.documentElement.getAttribute('color-mode') || 'light';
                    applyTheme(cur === 'dark' ? 'light' : 'dark');
                });
            }

            // Search entry
            var searches = document.querySelectorAll('.nav-search'), s;
            for (s = 0; s < searches.length; s++) {
                searches[s].addEventListener('click', function () {
                    window.location.href = basePath + 'search.asp';
                });
            }

            // Back to top: show after 500px, scroll smoothly when supported
            var backtop = document.querySelector('.backtop');
            if (backtop) {
                function toggleBacktop() {
                    backtop.style.display = window.pageYOffset >= 500 ? '' : 'none';
                }
                toggleBacktop();
                window.addEventListener('scroll', toggleBacktop);
                backtop.addEventListener('click', function () {
                    if ('scrollBehavior' in document.documentElement.style) {
                        window.scrollTo({ top: 0, behavior: 'smooth' });
                    } else {
                        window.scrollTo(0, 0);
                    }
                });
            }
        });
    })();
    </script>
</head>
