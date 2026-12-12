<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_pageTitle = "404"
' --- legacy URL rescue -------------------------------------------------------
' IIS routes unhandled 404s here with the original URL in QUERY_STRING, shaped
' "404;http://host/path?query" (web.config httpErrors, responseMode=ExecuteURL).
' Pages that used to live at the site root are permanently redirected to their
' /asp/ equivalent, so old bookmarks and inbound links keep working.
' _prewarm.asp is excluded on purpose: it is blocked by hiddenSegments, so
' redirecting it would loop forever.
x_legacyList = "|index.asp|post.asp|blog.asp|archives.asp|category.asp|taglist.asp|tagcloud.asp|search.asp|links.asp|moments.asp|notfound.asp|"
x_legacyQ = Request.ServerVariables("QUERY_STRING")
If Left(x_legacyQ, 4) = "404;" Then
    x_legacyRaw = Mid(x_legacyQ, 5)
    x_legacyPos = InStr(x_legacyRaw, "://")
    If x_legacyPos > 0 Then
        x_legacyPos = InStr(x_legacyPos + 3, x_legacyRaw, "/")
        If x_legacyPos > 0 Then x_legacyRaw = Mid(x_legacyRaw, x_legacyPos) Else x_legacyRaw = "/"
    End If
    x_legacyQs = ""
    x_legacyPos = InStr(x_legacyRaw, "?")
    If x_legacyPos > 0 Then
        x_legacyQs = Mid(x_legacyRaw, x_legacyPos)
        x_legacyRaw = Left(x_legacyRaw, x_legacyPos - 1)
    End If
    x_legacyPath = LCase(x_legacyRaw)
    If x_legacyPath = "/asp" Or x_legacyPath = "/asp/" Then
        Response.Status = "301 Moved Permanently"
        Response.AddHeader "Location", g_SiteBase & "asp/index.asp"
        Response.End
    ElseIf Len(x_legacyPath) - Len(Replace(x_legacyPath, "/", "")) = 1 Then
        x_legacyName = Mid(x_legacyPath, 2)
        If InStr(1, x_legacyList, "|" & x_legacyName & "|", vbTextCompare) > 0 Then
            Response.Status = "301 Moved Permanently"
            Response.AddHeader "Location", g_SiteBase & "asp/" & x_legacyName & x_legacyQs
            Response.End
        End If
    End If
End If
' Anything else really is missing: keep a real 404 status for crawlers.
Response.Status = "404 Not Found"
%>
<!-- #include file="inc/head.asp" -->
<!-- #include file="inc/header.asp" -->
<!-- #include file="inc/leftbar.asp" -->
        <div id="center_bar">
            <div class="guidangbox">
                <h2>404</h2>
                <div id="guidangboxlist">
                    <div class="guidangboxlist">
                        <ul>
                            <li>
                                <p class="gdtitle"><%= uiGet("nfHint") %></p>
                                <p><a href="<%= homeUrl() %>"><%= uiGet("nfHome") %></a></p>
                            </li>
                        </ul>
                    </div>
                </div>
            </div>
        </div>
<!-- #include file="inc/rightbar.asp" -->
<!-- #include file="inc/footer.asp" -->
