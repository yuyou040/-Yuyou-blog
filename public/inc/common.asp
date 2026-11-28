<% ' ============================================================================
' inc/common.asp - Site initialization + shared helpers (Classic ASP / VBScript).
'
'   Includes inc/data.asp (the pure-VBScript data layer) and, once per request:
'     - computes the site base path from SCRIPT_NAME
'     - loads config.ini + content/posts + site data into g_* globals,
'       cached in the Application object and refreshed only when the source
'       files change (cheap mtime/name signature, see below)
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
Dim x_fso, x_sn, x_si, x_catOrderArr, x_pageTitle, x_extraTail, x_sig, x_payload, x_ds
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
' --- cached data layer ------------------------------------------------------
' The full data load (config.ini + content\posts + content\moments + site
' data) is expensive in this environment (~0.5-1s: per-file ADODB.Stream
' reads + per-file front-matter parsing + ~300 RegExp objects), so it runs
' once and is kept in the Application object as ONE serialized string
' (B_Payload). Everything is a string because this IIS build cannot store
' non-string values in Application (object store -> type mismatch) and
' Application.Exists/Count/Lock/Unlock raise error 438; a single key means
' a single atomic write, so no lock is needed. The payload starts with the
' D_ContentSignature() (file names + DateLastModified, metadata only, ~50
' quick FSO reads, never file contents) so the cache is rebuilt on the very
' next request after any watched file changes: "save and it takes effect"
' is preserved.
x_sig = D_ContentSignature(g_Root)
x_payload = D_Str(Application("B_Payload"))
' NOTE: VBScript "Or"/"And" do NOT short-circuit, so D_CachePayloadSig must
' only run on a non-empty payload (it would raise on an empty one).
x_needBuild = (Len(x_payload) = 0)
If (Not x_needBuild) Then
    If D_CachePayloadSig(x_payload) <> x_sig Then x_needBuild = True
End If
If x_needBuild Then
    Set g_Cfg = D_LoadConfig(g_Root)
    g_Posts = D_LoadPosts(g_Root, "content\posts", D_Str(g_Cfg.Item("site").Item("uncategorized")))
    g_Moments = D_LoadMoments(g_Root, "content\moments")
    Set g_Data = D_BuildSiteData(g_Posts, Split(D_Str(g_Cfg.Item("site").Item("categoryOrder")), "|"), CLng(CDbl(D_Str(g_Cfg.Item("site").Item("recentCount")))))
    x_payload = D_CacheSerialize(x_sig, g_Cfg, g_Posts, g_Moments, g_Data)
    Application("B_Payload") = x_payload
End If
Set x_ds = D_CacheDeSer(x_payload)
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

Function homeUrl()
    homeUrl = g_Base & "index.asp"
End Function

Function tagsUrl()
    tagsUrl = g_Base & "tags.asp"
End Function

Function linksUrl()
    linksUrl = g_Base & "links.asp"
End Function

Function momentsUrl()
    momentsUrl = g_Base & "moments.asp"
End Function

Function momentsPageUrl(page)
    If page <= 1 Then momentsPageUrl = g_Base & "moments.asp" Else momentsPageUrl = g_Base & "moments.asp?page=" & D_Str(page)
End Function

Function archivesUrl()
    archivesUrl = g_Base & "archives.asp"
End Function

Function indexUrl(page)
    If page <= 1 Then indexUrl = g_Base & "index.asp" Else indexUrl = g_Base & "index.asp?page=" & D_Str(page)
End Function

Function postUrl(p)
    postUrl = g_Base & D_Str(p.Item("url"))
End Function

Function catUrl(name)
    catUrl = g_Base & "category.asp?name=" & Utf8UrlEncode(D_Str(name))
End Function

Function tagUrl(name)
    tagUrl = g_Base & "tag.asp?name=" & Utf8UrlEncode(D_Str(name))
End Function

Function archiveUrl(year)
    archiveUrl = g_Base & "archives.asp?year=" & D_Str(year)
End Function

Function searchUrl(q)
    searchUrl = g_Base & "search.asp?q=" & Utf8UrlEncode(D_Str(q))
End Function

' asset / body helpers (base = site base path)
Function coverUrl(cover)
    coverUrl = D_FixUrl(D_Str(cover), g_Base)
End Function

Function bodyAssets(body)
    bodyAssets = D_FixBodyAssets(D_Str(body), g_Base)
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
