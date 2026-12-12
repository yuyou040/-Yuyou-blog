<% ' ============================================================================
' inc/common.asp - Site initialization + shared helpers (Classic ASP / VBScript).
'
'   Includes inc/data.asp and, once per request:
'     - computes the site base path from SCRIPT_NAME
'     - loads the prebuilt inc/site-cache.dat payload into g_* globals,
'       cached in Application and refreshed only when its file stamp changes
'   Full content builds are performed locally by scripts/build-cache.vbs.
'   Then defines the shared helper functions used by the layout includes and
'   the pages (uiGet/uiFmt, URL builders, UTF-8 URL encoding, asset fixing).
'
'   This file must stay PURE ASCII: Chinese copy is read from config.ini [ui]
'   (UTF-8) via uiGet()/uiFmt(), never written as a literal here.
'
'   NOTE on VBScript scoping: the top-level init block below carries the only
'   top-level Dim statements (placed before any top-level executable statement).
'   Everything spliced after this block (pages + layout includes) uses implicit
'   (undeclared) variables with unique x_ prefixes, because Option Explicit is
'   intentionally OFF and no Dim may follow top-level executable code.
' ============================================================================ %>
<!-- #include file="data.asp" -->
<%
' --- one-time site initialization (top level) --------------------------------
' x_pageTitle / x_extraTail are per-request globals (declared here, at the very
' top of the spliced script unit, so they are available to every include and
' page that is spliced after this block).
Dim x_fso, x_sn, x_si, x_catOrderArr, x_pageTitle, x_extraTail, x_stamp, x_payload, x_ds, x_needLoad, x_tocHtml, x_md, x_mdPos, x_mdRest, g_Pub
' NOTE: Request.CodePage is NOT settable in this ASP build (get and set both
' raise 800a01b6), so input query params are UTF-8-decoded manually in qGet
' below (which reads the raw query string from ServerVariables("QUERY_STRING")).
Response.CodePage = 65001
Response.Charset = "utf-8"
Set x_fso = CreateObject("Scripting.FileSystemObject")
' NOTE: Server.MapPath("") fails on this path (Chinese + spaces -> ASP 0171),
' so the site root is read from the APPL_PHYSICAL_PATH server variable instead.
g_Root = Request.ServerVariables("APPL_PHYSICAL_PATH")
If Right(g_Root, 1) <> "\" Then g_Root = g_Root & "\"
x_sn = Request.ServerVariables("SCRIPT_NAME")
x_si = InStrRev(x_sn, "/")
If x_si <= 1 Then g_Base = "" Else g_Base = Mid(x_sn, 1, x_si)
' NOTE: pages now live in /asp/, so g_Base resolves to "/asp/" and every
' xxxUrl() below automatically points at the right folder. Static assets
' (css/img, cover images, body assets) still sit at the site root, hence g_SiteBase.
' g_SiteBase is derived from APPL_MD_PATH (/LM/W3SVC/<n>/ROOT[/subdir]) so the
' site keeps working when it is deployed under a virtual directory.
x_md = D_Str(Request.ServerVariables("APPL_MD_PATH"))
x_mdPos = InStr(1, x_md, "/ROOT", vbTextCompare)
If x_mdPos > 0 Then
    x_mdRest = Mid(x_md, x_mdPos + 5)
    If Len(x_mdRest) = 0 Then g_SiteBase = "/" Else g_SiteBase = x_mdRest & "/"
Else
    g_SiteBase = "/"
End If
' g_Pub: base for every generated page link. The URL Rewrite rule serves
' /post.asp from asp/post.asp in-process, so links stay at the site root and
' the browser never shows the internal folder.
g_Pub = g_SiteBase
' --- prebuilt data cache ----------------------------------------------------
' scripts/build-cache.vbs performs the full content build. Each request checks
' only the generated file stamp and loads it when Application is empty/stale.
' Source edits intentionally do not take effect until the builder is run.
x_stamp = D_CacheFileStamp(g_Root)
x_payload = D_Str(Application("B_Payload"))
x_needLoad = (Len(x_payload) = 0)
If (Not x_needLoad) Then
    If D_Str(Application("B_CacheStamp")) <> x_stamp Then x_needLoad = True
End If
If x_needLoad Then
    x_payload = D_ReadFile(D_CacheFilePath(g_Root))
End If
Set x_ds = D_CacheDeSer(x_payload)
If x_needLoad Then
    Application("B_Payload") = x_payload
    Application("B_CacheStamp") = x_stamp
End If
Set g_Cfg = x_ds.Item("cfg")
Set g_Site = g_Cfg.Item("site")
Set g_Footer = g_Cfg.Item("footer")
Set g_Ui = g_Cfg.Item("ui")
g_Links = g_Cfg.Item("links")
g_Posts = x_ds.Item("posts")
g_Moments = x_ds.Item("moments")
Set g_Data = x_ds.Item("data")
g_PerPage = CLng(CDbl(D_Str(g_Site.Item("perPage"))))
If g_PerPage < 1 Then g_PerPage = 6
g_RecentCount = CLng(CDbl(D_Str(g_Site.Item("recentCount"))))
If g_RecentCount < 0 Then g_RecentCount = 0
x_mpp = D_Str(g_Site.Item("momentsPerPage"))
If IsNumeric(x_mpp) Then g_MomentsPerPage = CLng(CDbl(x_mpp)) Else g_MomentsPerPage = 10
If g_MomentsPerPage < 1 Then g_MomentsPerPage = 10
x_catOrderArr = Split(D_Str(g_Site.Item("categoryOrder")), "|")
g_PageTitle = D_Str(g_Ui.Item("homeTitle"))
x_pageTitle = g_PageTitle
x_extraTail = ""

' --- query-string helpers (UTF-8 safe, with defaults) ------------------------
' qGet reads the RAW query string (Request.QueryString mis-decodes UTF-8 params
' because Request.CodePage cannot be set) and UTF-8-decodes the matching value.
' Keys are always ASCII, so raw key comparison is safe.
Function qGet(name, def)
    Dim raw, pairs, i, eqPos, keyRaw, v
    v = ""
    raw = Request.ServerVariables("QUERY_STRING")
    If Len(D_Str(raw)) > 0 Then
        pairs = Split(D_Str(raw), "&")
        For i = 0 To UBound(pairs)
            eqPos = InStr(pairs(i), "=")
            If eqPos > 0 Then
                keyRaw = Left(pairs(i), eqPos - 1)
                If D_Str(keyRaw) = D_Str(name) Then
                    v = Utf8UrlDecode(Mid(pairs(i), eqPos + 1))
                End If
            End If
        Next
    End If
    If Len(Trim(v)) = 0 Then qGet = def Else qGet = v
End Function

Function qGetInt(name, def)
    Dim v
    v = qGet(name, "")
    If Len(v) = 0 Then qGetInt = def : Exit Function
    If Not IsNumeric(v) Then qGetInt = def : Exit Function
    qGetInt = CLng(CDbl(v))
End Function

' --- UTF-8 percent-decode (inverse of Utf8UrlEncode) ------------------------
' Reconstructs the raw UTF-8 byte sequence (%XX -> byte, literals -> their byte)
' and lets ADODB.Stream convert UTF-8 bytes to a BSTR (same idiom as data.asp).
Function Utf8UrlDecode(s)
    Dim out, i, n, c, hexv, seq, j
    s = D_Str(s)
    s = Replace(s, "+", "%20")
    out = ""
    i = 1
    n = Len(s)
    Do While i <= n
        c = Mid(s, i, 1)
        If c = "%" And i + 2 <= n Then
            hexv = Mid(s, i + 1, 2)
            If IsHexByte2(hexv) Then
                seq = hexv
                j = i + 3
                Do While j + 2 <= n And Mid(s, j, 1) = "%" And IsContByte(Mid(s, j + 1, 2))
                    seq = seq & Mid(s, j + 1, 2)
                    j = j + 3
                Loop
                out = out & Utf8HexToStr(seq)
                i = j
            Else
                out = out & c
                i = i + 1
            End If
        Else
            out = out & c
            i = i + 1
        End If
    Loop
    Utf8UrlDecode = out
End Function

' Convert a raw UTF-8 hex byte sequence (e.g. "E68A80") to its BSTR char.
' NOTE: 2- vs 3-byte lead bytes must be told apart with &HE0, NOT &HC0:
' a 3-byte lead (111xxxxx) also satisfies (b1 And &HC0) = &HC0, so a
' &HC0 test sends every 3-byte char into the 2-byte branch and truncates it.
Function Utf8HexToStr(hx)
    Dim b1, b2, b3, cp
    b1 = CLng("&H" & Mid(hx, 1, 2))
    If b1 < 128 Then
        Utf8HexToStr = Chr(b1)
    ElseIf (b1 And &HE0) = &HC0 Then
        b2 = CLng("&H" & Mid(hx, 3, 2))
        cp = ((b1 And &H1F) * 64) + (b2 And &H3F)
        Utf8HexToStr = ChrW(cp)
    ElseIf (b1 And &HF0) = &HE0 Then
        b2 = CLng("&H" & Mid(hx, 3, 2))
        b3 = CLng("&H" & Mid(hx, 5, 2))
        cp = ((b1 And &H0F) * 4096) + ((b2 And &H3F) * 64) + (b3 And &H3F)
        Utf8HexToStr = ChrW(cp)
    Else
        ' unexpected byte (stray continuation / invalid): pass through as-is
        Utf8HexToStr = ChrW(b1)
    End If
End Function

' True when the %XX byte is a UTF-8 continuation byte (10xxxxxx).
Function IsContByte(h2)
    Dim b
    IsContByte = False
    If Not IsHexByte2(h2) Then Exit Function
    b = CLng("&H" & h2)
    IsContByte = ((b And &HC0) = &H80)
End Function

Function IsHexByte2(h2)
    Dim h
    h = LCase(D_Str(h2))
    IsHexByte2 = (Len(h) = 2 And InStr("0123456789abcdef", Mid(h, 1, 1)) > 0 And InStr("0123456789abcdef", Mid(h, 2, 1)) > 0)
End Function

' --- shared helpers ----------------------------------------------------------
Function hEsc(s)
    hEsc = D_Esc(s)
End Function

Function uiGet(key)
    If g_Ui.Exists(key) Then uiGet = D_Str(g_Ui.Item(key)) Else uiGet = ""
End Function

' uiFmt(key, Array("{p1}", v1, "{p2}", v2, ...)) -> [ui] value with placeholders substituted
Function uiFmt(key, pairs)
    Dim s, i
    s = uiGet(key)
    For i = 0 To UBound(pairs) Step 2
        s = Replace(s, pairs(i), D_Str(pairs(i + 1)))
    Next
    uiFmt = s
End Function

' --- top-bar date (server-rendered, replaces the old main.js clock) ----------
' Chinese copy lives in config.ini [ui]: topDateFormat holds the template and
' weekdayNames is a "|"-separated list starting at Sunday.
Function topDateText()
    Dim names, i, dt
    names = Split(D_Str(uiGet("weekdayNames")), "|")
    dt = Now
    i = Weekday(dt) - 1
    If i < 0 Or i > UBound(names) Then i = 0
    topDateText = uiFmt("topDateFormat", Array("{y}", CStr(Year(dt)), "{m}", Pad2(Month(dt)), "{d}", Pad2(Day(dt)), "{w}", D_Str(names(i))))
End Function

Function Pad2(n)
    If n < 10 Then Pad2 = "0" & CStr(n) Else Pad2 = CStr(n)
End Function

' --- top nav highlight (server-rendered, replaces the old main.js logic) -----
' Same rules as before: archives / tags(+tag) / links / moments match their own
' pages; every other page except post.asp and search.asp counts as "home".
Function navActive(navKey)
    Dim sn, p, active
    ' NOTE: on this IIS build ServerVariables() returns an IStringList object,
    ' so D_Str() would see an object and yield "". A plain assignment coerces
    ' it to the expected string (same idiom as x_sn above).
    sn = Request.ServerVariables("SCRIPT_NAME")
    p = LCase(sn)
    active = ""
    If InStr(p, "/archives.asp") > 0 Then
        active = "archives"
    ElseIf InStr(p, "/tagcloud.asp") > 0 Or InStr(p, "/taglist.asp") > 0 Then
        active = "tags"
    ElseIf InStr(p, "/links.asp") > 0 Then
        active = "links"
    ElseIf InStr(p, "/moments.asp") > 0 Then
        active = "moments"
    ElseIf InStr(p, "/blog.asp") > 0 Then
        active = "blog"
    ElseIf InStr(p, "/post.asp") = 0 And InStr(p, "/search.asp") = 0 Then
        active = "home"
    End If
    If active = navKey Then navActive = "active" Else navActive = ""
End Function

' Full value for the <li class="..."> attribute: optional extra class + active.
Function navClass(extra, navKey)
    Dim s
    s = D_Str(extra)
    If navActive(navKey) = "active" Then
        If Len(s) > 0 Then s = s & " "
        s = s & "active"
    End If
    navClass = s
End Function

Function homeUrl()
    ' Site root: IIS default document maps "/" to asp/index.asp server-side, so
    ' the address bar stays clean instead of showing /asp/index.asp.
    homeUrl = g_SiteBase
End Function

Function tagsUrl()
    tagsUrl = g_Pub & "tagcloud.asp"
End Function

Function linksUrl()
    linksUrl = g_Pub & "links.asp"
End Function

Function momentsUrl()
    momentsUrl = g_Pub & "moments.asp"
End Function

Function momentsPageUrl(page)
    If page <= 1 Then momentsPageUrl = g_Pub & "moments.asp" Else momentsPageUrl = g_Pub & "moments.asp?page=" & D_Str(page)
End Function

Function archivesUrl()
    archivesUrl = g_Pub & "archives.asp"
End Function

Function archivePageUrl(year, page)
    Dim u
    u = g_Pub & "archives.asp"
    If Len(D_Str(year)) > 0 Then u = u & "?year=" & Utf8UrlEncode(D_Str(year))
    If page > 1 Then
        If Len(D_Str(year)) > 0 Then u = u & "&page=" & D_Str(page) Else u = u & "?page=" & D_Str(page)
    End If
    archivePageUrl = u
End Function

Function PaginationPageUrl(baseUrl, page)
    Dim u
    u = D_Str(baseUrl)
    If page <= 1 Then PaginationPageUrl = u : Exit Function
    If InStr(u, "?") > 0 Then u = u & "&page=" & D_Str(page) Else u = u & "?page=" & D_Str(page)
    PaginationPageUrl = u
End Function

Function indexUrl(page)
    ' Page 1 is the bare site root ("/" or "/?page=1" collapses to "/"), page 2+
    ' uses a query string on the root, both handled by the default document.
    If page <= 1 Then indexUrl = g_SiteBase Else indexUrl = g_SiteBase & "?page=" & D_Str(page)
End Function

' Article list (moved off the new landing page; nav item #2).
Function blogUrl()
    blogUrl = g_Pub & "blog.asp"
End Function

Function blogPageUrl(page)
    If page <= 1 Then blogPageUrl = g_Pub & "blog.asp" Else blogPageUrl = g_Pub & "blog.asp?page=" & D_Str(page)
End Function

Function postUrl(p)
    postUrl = g_Pub & D_Str(p.Item("url"))
End Function

Function catUrl(name)
    catUrl = g_Pub & "category.asp?name=" & Utf8UrlEncode(D_Str(name))
End Function

Function categoryPageUrl(name)
    categoryPageUrl = g_Pub & "category.asp?name=" & Utf8UrlEncode(D_Str(name))
End Function

Function tagUrl(name)
    tagUrl = g_Pub & "taglist.asp?name=" & Utf8UrlEncode(D_Str(name))
End Function

Function tagPageUrl(name)
    tagPageUrl = g_Pub & "taglist.asp?name=" & Utf8UrlEncode(D_Str(name))
End Function

Function archiveUrl(year)
    archiveUrl = g_Pub & "archives.asp?year=" & D_Str(year)
End Function

Function searchUrl(q)
    searchUrl = g_Pub & "search.asp?q=" & Utf8UrlEncode(D_Str(q))
End Function

Function searchPageUrl(q)
    searchPageUrl = g_Pub & "search.asp?q=" & Utf8UrlEncode(D_Str(q))
End Function

' asset / body helpers (base = site base path; assets live at the site root,
' not under /asp/, so they use g_SiteBase)
Function coverUrl(cover)
    coverUrl = D_FixUrl(D_Str(cover), g_SiteBase)
End Function

Function bodyAssets(body)
    bodyAssets = D_FixBodyAssets(D_Str(body), g_SiteBase)
End Function

' UTF-8 percent-encoding (manual UTF-16->UTF-8; avoids Server.URLEncode's ANSI behavior)
Function Utf8UrlEncode(s)
    Dim i, code, out
    s = D_Str(s)
    out = ""
    For i = 1 To Len(s)
        code = AscW(Mid(s, i, 1))
        If code < 0 Then code = code + 65536
        If code < 128 Then
            out = out & PctByte(code)
        ElseIf code < 2048 Then
            out = out & PctByte(192 + (code \ 64)) & PctByte(128 + (code Mod 64))
        Else
            out = out & PctByte(224 + (code \ 4096)) & PctByte(128 + ((code \ 64) Mod 64)) & PctByte(128 + (code Mod 64))
        End If
    Next
    Utf8UrlEncode = out
End Function

Function PctByte(b)
    If (b >= 48 And b <= 57) Or (b >= 65 And b <= 90) Or (b >= 97 And b <= 122) _
       Or b = 45 Or b = 46 Or b = 95 Or b = 33 Then
        PctByte = Chr(b)
    Else
        PctByte = "%" & UCase(Hex(b))
    End If
End Function

' Find a post by exact file name (whitelist guard for post.asp).
' Always returns via Set: the post dict when found, Nothing otherwise, so the
' caller can consistently use  Set p = FindPostByFile(name)  and IsObject(p).
Function FindPostByFile(fileName)
    Dim i
    For i = 0 To UBound(g_Posts)
        If D_Str(g_Posts(i).Item("file")) = D_Str(fileName) Then
            Set FindPostByFile = g_Posts(i)
            Exit Function
        End If
    Next
    Set FindPostByFile = Nothing
End Function
%>
