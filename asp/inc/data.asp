<% ' ============================================================================
' inc/data.asp - Data layer shared by IIS and the local cache builder.
'
'   - Included by ASP pages and loaded by scripts/build-cache.vbs (cscript).
'   - Every function is parameterized by absolute paths (no hardcoded root),
'     so it runs identically under IIS and under cscript.
'   - Full content builds run only in build-cache.vbs; ASP requests load the
'     generated asp/inc/site-cache.dat payload through D_CacheFilePath().
'   - This file must stay PURE ASCII: all Chinese text is read from
'     config.ini / content/posts/*.html (UTF-8) at build time, never literal.
'   - All file IO goes through ADODB.Stream (UTF-8) to bypass the ANSI
'     codepage and match the Node/static build byte behavior.
'   - NOTE: the functions below and the header comment share a single
'     scriptlet (one opening tag above, one closing tag at the end),
'     so that splicing this file into an ASP page defines every D_ function.
' ============================================================================

' --- basic object/dict helpers ---------------------------------------------
Function D_NewDict()
    Set D_NewDict = CreateObject("Scripting.Dictionary")
End Function

Sub D_DictSet(d, k, v)
    If d.Exists(k) Then d.Remove k
    d.Add k, v
End Sub

Sub D_DictAddAll(dst, src)
    Dim k
    For Each k In src.Keys
        D_DictSet dst, k, src.Item(k)
    Next
End Sub

' --- string utilities -------------------------------------------------------
Function D_Str(v)
    Dim n
    If IsNull(v) Then D_Str = "" : Exit Function
    If IsEmpty(v) Then D_Str = "" : Exit Function
    If IsArray(v) Then D_Str = "" : Exit Function
    If IsObject(v) Then D_Str = "" : Exit Function
    If VarType(v) = vbBoolean Then D_Str = CStr(v) : Exit Function
    If IsNumeric(v) Then
        n = CDbl(v)
        If n = Int(n) Then D_Str = CStr(CLng(n)) Else D_Str = CStr(n)
        Exit Function
    End If
    D_Str = CStr(v)
End Function

Function D_Esc(s)
    Dim v
    v = D_Str(s)
    v = Replace(v, "&", "&amp;")
    v = Replace(v, "<", "&lt;")
    v = Replace(v, ">", "&gt;")
    v = Replace(v, Chr(34), "&quot;")
    D_Esc = v
End Function

Function D_Slugify(text)
    Dim re, s
    s = LCase(D_Str(text))
    Set re = CreateObject("VBScript.RegExp")
    re.Pattern = "[^a-z0-9]+"
    re.Global = True
    s = re.Replace(s, "-")
    re.Global = False
    re.Pattern = "^-+|-+$"
    s = re.Replace(s, "")
    Set re = Nothing
    D_Slugify = s
End Function

Function D_FmtDate(iso)
    Dim p
    p = Split(D_Str(iso), "-")
    D_FmtDate = p(0) & "/" & p(1) & "/" & p(2)
End Function

Function D_CmpStrU(a, b)
    Dim la, lb, n, i, ca, cb
    la = Len(a) : lb = Len(b) : n = la
    If lb < la Then n = lb
    For i = 1 To n
        ca = AscW(Mid(a, i, 1)) : cb = AscW(Mid(b, i, 1))
        If ca < 0 Then ca = ca + 65536
        If cb < 0 Then cb = cb + 65536
        If ca <> cb Then
            If ca < cb Then D_CmpStrU = -1 Else D_CmpStrU = 1
            Exit Function
        End If
    Next
    If la = lb Then
        D_CmpStrU = 0
    ElseIf la < lb Then
        D_CmpStrU = -1
    Else
        D_CmpStrU = 1
    End If
End Function

Function D_CmpCollation(a, b)
    Dim c
    c = D_CmpStrU(LCase(a), LCase(b))
    If c = 0 Then c = D_CmpStrU(a, b)
    D_CmpCollation = c
End Function

Sub D_SortStrings(arr)
    Dim i, j, tmp
    If IsEmpty(arr) Then Exit Sub
    For i = 0 To UBound(arr)
        For j = i + 1 To UBound(arr)
            If D_CmpStrU(arr(j), arr(i)) < 0 Then
                tmp = arr(i) : arr(i) = arr(j) : arr(j) = tmp
            End If
        Next
    Next
End Sub

' --- resource URL rewriting (matches build.js fixUrl / fixBodyAssets) -------
Function D_FixUrl(u, base)
    Dim re, ms
    If Len(u) = 0 Then D_FixUrl = u : Exit Function
    Set re = CreateObject("VBScript.RegExp")
    re.Pattern = "^https?://101\.43\.93\.193/(.*)$"
    re.IgnoreCase = True
    Set ms = re.Execute(u)
    If ms.Count > 0 Then
        D_FixUrl = base & ms.Item(0).SubMatches(0)
        Exit Function
    End If
    If Left(u, 5) = "/img/" Then D_FixUrl = base & u : Exit Function
    If Left(u, 9) = "/ueditor/" Then D_FixUrl = base & u : Exit Function
    If Left(u, 5) = "/css/" Then D_FixUrl = base & u : Exit Function
    If Left(u, 8) = "ueditor/" Then D_FixUrl = base & u : Exit Function
    If Left(u, 4) = "img/" Then D_FixUrl = base & u : Exit Function
    D_FixUrl = u
End Function

Function D_ReUrlMap(text, pattern, base, keepTail)
    Dim re, ms, m, out, prevEnd, repl
    If Len(text) = 0 Then D_ReUrlMap = text : Exit Function
    Set re = CreateObject("VBScript.RegExp")
    re.Pattern = pattern
    re.IgnoreCase = True
    re.Global = True
    Set ms = re.Execute(text)
    If ms.Count = 0 Then D_ReUrlMap = text : Exit Function
    out = "" : prevEnd = 0
    For Each m In ms
        out = out & Mid(text, prevEnd + 1, m.FirstIndex - prevEnd)
        repl = m.SubMatches(0) & D_FixUrl(m.SubMatches(1), base)
        If keepTail Then repl = repl & m.SubMatches(2)
        out = out & repl
        prevEnd = m.FirstIndex + m.Length
    Next
    out = out & Mid(text, prevEnd + 1)
    D_ReUrlMap = out
End Function

Function D_FixBodyAssets(body, base)
    Dim out
    If Len(body) = 0 Then D_FixBodyAssets = "" : Exit Function
    out = body
    out = D_ReUrlMap(out, "(src\s*=\s*[""']?)([^""'\s>]+)", base, False)
    out = D_ReUrlMap(out, "(data-original\s*=\s*[""']?)([^""'\s>]+)", base, False)
    out = D_ReUrlMap(out, "(url\(\s*[""']?)([^)""']+)([""']?\s*\))", base, True)
    D_FixBodyAssets = out
End Function

Function D_StripHtml(html)
    Dim re, s
    s = D_Str(html)
    Set re = CreateObject("VBScript.RegExp")
    re.Global = True
    re.IgnoreCase = True
    re.Pattern = "<script[\s\S]*?<\/script>"
    s = re.Replace(s, " ")
    re.Pattern = "<style[\s\S]*?<\/style>"
    s = re.Replace(s, " ")
    re.IgnoreCase = False
    re.Pattern = "<[^>]+>"
    s = re.Replace(s, " ")
    s = Replace(s, "&nbsp;", " ")
    s = Replace(s, "&amp;", "&")
    re.Pattern = "\s+"
    s = re.Replace(s, " ")
    Set re = Nothing
    D_StripHtml = Trim(s)
End Function

' --- file IO (UTF-8 via ADODB.Stream) --------------------------------------
Function D_ReadFile(path)
    Dim stm
    Set stm = CreateObject("ADODB.Stream")
    stm.Type = 2
    stm.Charset = "utf-8"
    stm.Open
    stm.LoadFromFile path
    D_ReadFile = stm.ReadText
    stm.Close
    Set stm = Nothing
End Function

' --- prebuilt application-cache file ---------------------------------------
Function D_CacheFilePath(rootDir)
    Dim fso
    Set fso = CreateObject("Scripting.FileSystemObject")
    D_CacheFilePath = fso.BuildPath(rootDir, "asp\inc\site-cache.dat")
    Set fso = Nothing
End Function

Function D_CacheFileStamp(rootDir)
    Dim fso, path, f
    Set fso = CreateObject("Scripting.FileSystemObject")
    path = D_CacheFilePath(rootDir)
    If Not fso.FileExists(path) Then
        Err.Raise vbObjectError + 770, "D_CacheFileStamp", "Prebuilt cache missing. Run: cscript //nologo scripts\build-cache.vbs"
    End If
    Set f = fso.GetFile(path)
    If f.Size = 0 Then
        Err.Raise vbObjectError + 771, "D_CacheFileStamp", "Prebuilt cache is empty. Run: cscript //nologo scripts\build-cache.vbs"
    End If
    D_CacheFileStamp = CStr(f.DateLastModified) & "|" & CStr(f.Size)
    Set f = Nothing
    Set fso = Nothing
End Function

' --- INI parsing ([section] + key=value ; ; and # are comments) -------------
Function D_IniParse(text)
    Dim lines, i, line, sec, p, k, v, d
    Set D_IniParse = D_NewDict
    lines = Split(Replace(Replace(text, vbCrLf, vbLf), vbCr, vbLf), vbLf)
    sec = "default"
    For i = 0 To UBound(lines)
        line = Trim(lines(i))
        If Len(line) > 0 And (Left(line, 1) = ";" Or Left(line, 1) = "#") Then
        ElseIf Len(line) >= 2 And Left(line, 1) = "[" And Right(line, 1) = "]" Then
            sec = Trim(Mid(line, 2, Len(line) - 2))
            If Len(sec) = 0 Then Err.Raise vbObjectError + 710, "D_IniParse", "empty section"
            If Not D_IniParse.Exists(sec) Then
                Set d = D_NewDict
                D_IniParse.Add sec, d
            End If
        ElseIf InStr(line, "=") > 0 Then
            p = InStr(line, "=")
            k = Trim(Left(line, p - 1))
            v = Trim(Mid(line, p + 1))
            If Len(k) = 0 Then Err.Raise vbObjectError + 711, "D_IniParse", "empty key: " & line
            If Not D_IniParse.Exists(sec) Then
                Set d = D_NewDict
                D_IniParse.Add sec, d
            End If
            Set d = D_IniParse.Item(sec)
            If d.Exists(k) Then d.Remove k
            d.Add k, v
        End If
    Next
End Function

Function D_GetSection(ini, name)
    Dim d
    If ini.Exists(name) Then
        Set D_GetSection = ini.Item(name)
    Else
        Set D_GetSection = D_NewDict
    End If
End Function

' Parse [links.N] sections (N = 1,2,3,...) into an array of dicts (name/url/avatar),
' sorted by N ascending. Matches the classic dynamic-version config.ini layout.
Function D_ParseLinks(ini)
    Dim k, n, numN, i, j, tv, nums, linkArr, item, section, dMap
    Set dMap = CreateObject("Scripting.Dictionary")
    For Each k In ini.Keys
        If LCase(Left(k, 6)) = "links." Then
            n = Mid(k, 7)
            If IsNumeric(n) Then dMap.Add CDbl(n), k
        End If
    Next
    numN = dMap.Count
    If numN = 0 Then D_ParseLinks = Array() : Exit Function
    ReDim nums(numN - 1)
    i = 0
    For Each k In dMap.Keys
        nums(i) = CDbl(k)
        i = i + 1
    Next
    For i = 1 To numN - 1
        tv = nums(i) : j = i - 1
        Do While j >= 0 And nums(j) > tv
            nums(j + 1) = nums(j) : j = j - 1
        Loop
        nums(j + 1) = tv
    Next
    ReDim linkArr(numN - 1)
    For i = 0 To numN - 1
        Set section = ini.Item(dMap.Item(nums(i)))
        Set item = D_NewDict
        D_DictAddAll item, section
        Set linkArr(i) = item
    Next
    D_ParseLinks = linkArr
End Function

Function D_LoadConfig(rootDir)
    Dim fso, cfgPath, ini, cfg
    Set fso = CreateObject("Scripting.FileSystemObject")
    cfgPath = fso.BuildPath(rootDir, "config.ini")
    If Not fso.FileExists(cfgPath) Then
        Err.Raise vbObjectError + 720, "D_LoadConfig", "config.ini not found: " & cfgPath
    End If
    Set ini = D_IniParse(D_ReadFile(cfgPath))
    If Not ini.Exists("site") Then
        Err.Raise vbObjectError + 721, "D_LoadConfig", "config.ini missing [site]"
    End If
    Set cfg = D_NewDict
    D_DictSet cfg, "site", D_GetSection(ini, "site")
    D_DictSet cfg, "footer", D_GetSection(ini, "footer")
    D_DictSet cfg, "ui", D_GetSection(ini, "ui")
    D_DictSet cfg, "links", D_ParseLinks(ini)
    Set D_LoadConfig = cfg
End Function

' --- content signature (embedded in the prebuilt cache payload) --------------
' Concatenates file name + DateLastModified (metadata only, never file
' contents) of config.ini and of every file in content\posts /
' content\moments (names sorted first, so adds/deletes/renames/edits all
' change the signature). Runs only in scripts/build-cache.vbs, not per request.
Function D_ContentSignature(rootDir)
    Dim fso, cfgPath, f, d, dirs, dir, i, j, n, names, sig
    Set fso = CreateObject("Scripting.FileSystemObject")
    sig = ""
    cfgPath = fso.BuildPath(rootDir, "config.ini")
    If fso.FileExists(cfgPath) Then
        Set f = fso.GetFile(cfgPath)
        sig = sig & "config.ini@" & f.DateLastModified & ";"
    End If
    dirs = Array("content\posts", "content\moments")
    For i = 0 To UBound(dirs)
        dir = fso.BuildPath(rootDir, dirs(i))
        sig = sig & dirs(i) & ":"
        If fso.FolderExists(dir) Then
            Set d = fso.GetFolder(dir)
            n = d.Files.Count
            If n > 0 Then
                ReDim names(n - 1)
                j = 0
                For Each f In d.Files
                    names(j) = f.Name
                    j = j + 1
                Next
                D_SortStrings names
                For j = 0 To n - 1
                    Set f = fso.GetFile(fso.BuildPath(dir, names(j)))
                    sig = sig & names(j) & "@" & f.DateLastModified & ","
                Next
            End If
        End If
        sig = sig & ";"
    Next
    D_ContentSignature = sig
End Function

' --- front matter -----------------------------------------------------------
Sub D_ParseFrontMatter(raw, ByRef fm, ByRef body)
    Dim re, m, mm, lines, i, line, k, v
    Set fm = D_NewDict
    Set re = CreateObject("VBScript.RegExp")
    re.Pattern = "^---\r?\n([\s\S]*?)\r?\n---\r?\n?"
    Set m = re.Execute(raw)
    If m.Count = 0 Then
        Err.Raise vbObjectError + 730, "D_ParseFrontMatter", "missing front matter"
    End If
    ' The key:value line pattern is compiled ONCE for the whole loop: a
    ' per-line pattern re-assignment re-compiles (~0.7ms each) and the old
    ' re.Test + re.Execute ran the regex twice per line. re.Execute alone
    ' keeps the exact semantics (pattern is ^-anchored, non-global).
    re.Pattern = "^([a-zA-Z0-9_]+):\s*(.*)$"
    lines = Split(Replace(m.Item(0).SubMatches(0), vbCr, ""), vbLf)
    For i = 0 To UBound(lines)
        line = lines(i)
        Set mm = re.Execute(line)
        If mm.Count > 0 Then
            k = mm.Item(0).SubMatches(0)
            v = Trim(mm.Item(0).SubMatches(1))
            If Len(v) >= 2 And Left(v, 1) = Chr(34) And Right(v, 1) = Chr(34) Then
                v = Mid(v, 2, Len(v) - 2)
            End If
            If fm.Exists(k) Then fm.Remove k
            fm.Add k, v
        End If
    Next
    body = Mid(raw, Len(m.Item(0).Value) + 1)
End Sub

' --- posts ------------------------------------------------------------------
Function D_PostBefore(a, b)
    Dim ad, bd, ai, bi
    ad = a.Item("date") : bd = b.Item("date")
    If ad <> bd Then
        D_PostBefore = (D_CmpStrU(ad, bd) > 0)
    Else
        ai = a.Item("id") : bi = b.Item("id")
        If IsNull(ai) Then ai = 0
        If IsNull(bi) Then bi = 0
        If Not IsNumeric(ai) Then ai = 0
        If Not IsNumeric(bi) Then bi = 0
        D_PostBefore = (CDbl(ai) > CDbl(bi))
    End If
End Function

Sub D_SortPosts(posts)
    Dim i, j, tmp
    For i = 0 To UBound(posts)
        For j = i + 1 To UBound(posts)
            If D_PostBefore(posts(j), posts(i)) Then
                Set tmp = posts(i) : Set posts(i) = posts(j) : Set posts(j) = tmp
            End If
        Next
    Next
End Sub

Function D_LoadPosts(rootDir, contentDir, uncategorized)
    Dim fso, dir, d, i, j, n, cnt, allNames, matched, f
    Dim raw, fm, body, post, posts, slug, category, tags, tagParts, t, tagsN
    Dim brief, reB, cover, cvArr, reT
    Set fso = CreateObject("Scripting.FileSystemObject")
    dir = fso.BuildPath(rootDir, contentDir)
    If Not fso.FolderExists(dir) Then
        Err.Raise vbObjectError + 740, "D_LoadPosts", "content dir missing: " & dir
    End If
    Set d = fso.GetFolder(dir)
    n = d.Files.Count
    ReDim allNames(n - 1)
    i = 0
    For Each f In d.Files
        allNames(i) = f.Name
        i = i + 1
    Next
    If n > 0 Then D_SortStrings allNames
    cnt = 0
    ReDim matched(n - 1)
    For i = 0 To n - 1
        If LCase(Right(allNames(i), 5)) = ".html" Or LCase(Right(allNames(i), 3)) = ".md" Then
            matched(cnt) = allNames(i)
            cnt = cnt + 1
        End If
    Next
    ReDim posts(cnt - 1)
    For i = 0 To cnt - 1
        raw = D_ReadFile(fso.BuildPath(dir, matched(i)))
        D_ParseFrontMatter raw, fm, body
        If Not fm.Exists("date") Or Len(D_Str(fm.Item("date"))) = 0 Then
            Err.Raise vbObjectError + 741, "D_LoadPosts", matched(i) & ": needs date"
        End If
        If Not fm.Exists("title") Or Len(D_Str(fm.Item("title"))) = 0 Then
            Err.Raise vbObjectError + 742, "D_LoadPosts", matched(i) & ": needs title"
        End If
        Set post = D_NewDict
        If fm.Exists("id") And Len(Trim(D_Str(fm.Item("id")))) > 0 Then
            post.Add "id", CLng(CDbl(fm.Item("id")))
        Else
            post.Add "id", Null
        End If
        post.Add "title", fm.Item("title")
        slug = ""
        If fm.Exists("slug") Then slug = fm.Item("slug")
        If Len(D_Str(slug)) = 0 Then slug = D_Slugify(fm.Item("title"))
        If Len(D_Str(slug)) = 0 Then slug = "post-" & D_Str(post.Item("id"))
        post.Add "slug", slug
        post.Add "date", fm.Item("date")
        post.Add "dateText", D_FmtDate(fm.Item("date"))
        post.Add "year", Left(fm.Item("date"), 4)
        If fm.Exists("category") And Len(D_Str(fm.Item("category"))) > 0 Then
            category = fm.Item("category")
        Else
            category = uncategorized
        End If
        post.Add "category", category
        tags = Array() : tagsN = 0
        If fm.Exists("tags") Then
            tagParts = Split(D_Str(fm.Item("tags")), ",")
            For j = 0 To UBound(tagParts)
                t = Trim(tagParts(j))
                If Len(t) > 0 Then
                    If tagsN = 0 Then ReDim tags(0) Else ReDim Preserve tags(tagsN)
                    tags(tagsN) = t
                    tagsN = tagsN + 1
                End If
            Next
        End If
        post.Add "tags", tags
        If tagsN > 0 Then post.Add "tag", tags(0) Else post.Add "tag", ""
        If fm.Exists("brief") Then
            brief = fm.Item("brief")
            Set reB = CreateObject("VBScript.RegExp")
            reB.Pattern = "\s*\r?\n+\s*"
            reB.Global = True
            brief = reB.Replace(brief, " ")
            Set reB = Nothing
            brief = Trim(brief)
        Else
            brief = ""
        End If
        post.Add "brief", brief
        If fm.Exists("cover") Then
            cvArr = Split(D_Str(fm.Item("cover")), "#")
            cover = Trim(cvArr(0))
        Else
            cover = ""
        End If
        post.Add "cover", cover
        Set reT = CreateObject("VBScript.RegExp")
        reT.Pattern = "\s+$"
        body = reT.Replace(body, "")
        Set reT = Nothing
        post.Add "body", body
        post.Add "file", matched(i)
        post.Add "url", "post.asp?f=" & matched(i)
        Set posts(i) = post
    Next
    D_SortPosts posts
    D_LoadPosts = posts
End Function

' --- moments (short feed items, content/moments/*.html|md) -------------------
' Each file carries front matter (date required, image optional - a
' comma-separated list, WeChat-style multi-image feed) and the moment text
' in its body. Files whose name starts with "_" or "." are ignored
' (templates / notes). Missing content dir yields an empty array.
Function D_LoadMoments(rootDir, contentDir)
    Dim fso, dir, d, i, j, n, cnt, allNames, matched, f
    Dim raw, fm, body, item, moments, mdate, parts, dp, tval, imageRaw, reT, tmp
    Dim imgParts, timg, imgArr, imgN
    Set fso = CreateObject("Scripting.FileSystemObject")
    dir = fso.BuildPath(rootDir, contentDir)
    If Not fso.FolderExists(dir) Then
        D_LoadMoments = Array()
        Exit Function
    End If
    Set d = fso.GetFolder(dir)
    n = d.Files.Count
    If n = 0 Then
        D_LoadMoments = Array()
        Exit Function
    End If
    ReDim allNames(n - 1)
    i = 0
    For Each f In d.Files
        allNames(i) = f.Name
        i = i + 1
    Next
    D_SortStrings allNames
    cnt = 0
    ReDim matched(n - 1)
    For i = 0 To n - 1
        If Left(allNames(i), 1) = "_" Or Left(allNames(i), 1) = "." Then
        ElseIf LCase(Right(allNames(i), 5)) = ".html" Or LCase(Right(allNames(i), 3)) = ".md" Then
            matched(cnt) = allNames(i)
            cnt = cnt + 1
        End If
    Next
    If cnt = 0 Then
        D_LoadMoments = Array()
        Exit Function
    End If
    ReDim moments(cnt - 1)
    For i = 0 To cnt - 1
        raw = D_ReadFile(fso.BuildPath(dir, matched(i)))
        D_ParseFrontMatter raw, fm, body
        If Not fm.Exists("date") Or Len(D_Str(fm.Item("date"))) = 0 Then
            Err.Raise vbObjectError + 750, "D_LoadMoments", matched(i) & ": needs date"
        End If
        mdate = Trim(D_Str(fm.Item("date")))
        parts = Split(mdate, " ")
        dp = Split(parts(0), "-")
        Set item = D_NewDict
        item.Add "date", mdate
        If UBound(dp) >= 2 Then
            item.Add "dateText", dp(0) & "/" & dp(1) & "/" & dp(2)
        Else
            item.Add "dateText", Trim(parts(0))
        End If
        tval = ""
        If UBound(parts) >= 1 Then tval = Trim(parts(1))
        item.Add "time", tval
        If fm.Exists("image") Then
            imageRaw = Trim(D_Str(fm.Item("image")))
        Else
            imageRaw = ""
        End If
        imgArr = Array() : imgN = 0
        If Len(imageRaw) > 0 Then
            imgParts = Split(imageRaw, ",")
            For j = 0 To UBound(imgParts)
                timg = Trim(imgParts(j))
                If Len(timg) > 0 Then
                    If imgN = 0 Then ReDim imgArr(0) Else ReDim Preserve imgArr(imgN)
                    imgArr(imgN) = timg
                    imgN = imgN + 1
                End If
            Next
            If imgN > 0 Then ReDim Preserve imgArr(imgN - 1)
        End If
        item.Add "images", imgArr
        item.Add "imageCount", imgN
        Set reT = CreateObject("VBScript.RegExp")
        reT.Pattern = "\s+$"
        body = reT.Replace(body, "")
        Set reT = Nothing
        item.Add "text", body
        item.Add "file", matched(i)
        Set moments(i) = item
    Next
    ' newest first (ISO dates sort lexicographically; file name breaks ties)
    For i = 0 To cnt - 1
        For j = i + 1 To cnt - 1
            If D_CmpStrU(moments(j).Item("date"), moments(i).Item("date")) > 0 _
               Or (D_CmpStrU(moments(j).Item("date"), moments(i).Item("date")) = 0 And D_CmpStrU(moments(j).Item("file"), moments(i).Item("file")) > 0) Then
                Set tmp = moments(i) : Set moments(i) = moments(j) : Set moments(j) = tmp
            End If
        Next
    Next
    D_LoadMoments = moments
End Function

' --- site data (categories / tags / years / stats / recent) ----------------
Function D_TagBefore(a, b)
    Dim ac, bc
    ac = CDbl(a.Item("count")) : bc = CDbl(b.Item("count"))
    If ac <> bc Then
        D_TagBefore = (ac > bc)
    Else
        D_TagBefore = (D_CmpCollation(a.Item("name"), b.Item("name")) < 0)
    End If
End Function

Function D_BuildSiteData(posts, catOrderArr, recentCount)
    Dim catMap, tagMap, yearMap, wordTotal, i, j, p, c, t, y
    Dim res, stats, cats, catCount, k, item, found
    Dim tagsAll, tagsN, tmp, yearsAll, yearsN, ii, rc, recent, wc, tags2
    Set catMap = D_NewDict
    Set tagMap = D_NewDict
    Set yearMap = D_NewDict
    wordTotal = 0
    For i = 0 To UBound(posts)
        Set p = posts(i)
        c = p.Item("category")
        If catMap.Exists(c) Then catMap.Item(c) = catMap.Item(c) + 1 Else catMap.Add c, 1
        tags2 = p.Item("tags")
        For j = 0 To UBound(tags2)
            t = tags2(j)
            If tagMap.Exists(t) Then tagMap.Item(t) = tagMap.Item(t) + 1 Else tagMap.Add t, 1
        Next
        y = p.Item("year")
        If yearMap.Exists(y) Then yearMap.Item(y) = yearMap.Item(y) + 1 Else yearMap.Add y, 1
        wordTotal = wordTotal + Len(p.Item("body"))
    Next

    Set res = D_NewDict

    ' categories: fixed order first, then first-appearance order
    cats = Array() : catCount = 0
    For i = 0 To UBound(catOrderArr)
        c = Trim(catOrderArr(i))
        If Len(c) > 0 And catMap.Exists(c) Then
            If catCount = 0 Then ReDim cats(0) Else ReDim Preserve cats(catCount)
            Set item = D_NewDict
            item.Add "name", c
            item.Add "count", catMap.Item(c)
            Set cats(catCount) = item
            catCount = catCount + 1
        End If
    Next
    For Each k In catMap.Keys
        found = False
        For i = 0 To catCount - 1
            If cats(i).Item("name") = k Then found = True : Exit For
        Next
        If Not found Then
            If catCount = 0 Then ReDim cats(0) Else ReDim Preserve cats(catCount)
            Set item = D_NewDict
            item.Add "name", k
            item.Add "count", catMap.Item(k)
            Set cats(catCount) = item
            catCount = catCount + 1
        End If
    Next

    ' tags: count desc, then name (approx localeCompare)
    tagsN = tagMap.Count
    ReDim tagsAll(tagsN - 1)
    ii = 0
    For Each k In tagMap.Keys
        Set item = D_NewDict
        item.Add "name", k
        item.Add "count", tagMap.Item(k)
        item.Add "slug", ""
        Set tagsAll(ii) = item
        ii = ii + 1
    Next
    For i = 0 To UBound(tagsAll)
        For j = i + 1 To UBound(tagsAll)
            If D_TagBefore(tagsAll(j), tagsAll(i)) Then
                Set tmp = tagsAll(i) : Set tagsAll(i) = tagsAll(j) : Set tagsAll(j) = tmp
            End If
        Next
    Next
    For i = 0 To UBound(tagsAll)
        If D_Slugify(tagsAll(i).Item("name")) <> "" Then
            tagsAll(i).Item("slug") = D_Slugify(tagsAll(i).Item("name"))
        Else
            tagsAll(i).Item("slug") = tagsAll(i).Item("name")
        End If
    Next

    ' years: desc
    yearsN = yearMap.Count
    ReDim yearsAll(yearsN - 1)
    ii = 0
    For Each k In yearMap.Keys
        Set item = D_NewDict
        item.Add "year", k
        item.Add "count", yearMap.Item(k)
        Set yearsAll(ii) = item
        ii = ii + 1
    Next
    For i = 0 To UBound(yearsAll)
        For j = i + 1 To UBound(yearsAll)
            If D_CmpStrU(yearsAll(j).Item("year"), yearsAll(i).Item("year")) > 0 Then
                Set tmp = yearsAll(i) : Set yearsAll(i) = yearsAll(j) : Set yearsAll(j) = tmp
            End If
        Next
    Next

    ' stats
    Set stats = D_NewDict
    stats.Add "articleCount", UBound(posts) + 1
    stats.Add "categoryCount", catCount
    stats.Add "tagCount", tagsN
    wc = wordTotal / 10000
    stats.Add "wordCountWan", FormatNumber(wc, 2, True, False, False)

    ' recent
    rc = recentCount
    If rc < 0 Then rc = 0
    If rc > UBound(posts) + 1 Then rc = UBound(posts) + 1
    ReDim recent(rc - 1)
    For i = 0 To rc - 1
        Set recent(i) = posts(i)
    Next

    res.Add "stats", stats
    res.Add "categories", cats
    res.Add "tags", tagsAll
    res.Add "years", yearsAll
    res.Add "recent", recent
    Set D_BuildSiteData = res
End Function

' --- application-cache payload (string-only serialization) ------------------
' This IIS build cannot store non-string values in the Application collection
' (object store -> type mismatch) and Application.Exists/Count/Lock/Unlock
' raise error 438, so the whole cached data layer is serialized into ONE
' plain string (B_Payload, written with a single atomic Application store).
' Every value is length-prefixed ("len:value") so arbitrary content
' (including ":", newlines, commas) round-trips safely. All functions here
' are pure VBScript (no ASP intrinsics) and testable under cscript.

' Element count of a dynamic array (0 for empty / non-arrays). UBound of a
' zero-element array raises error 9, so it is probed under On Error Resume
' Next and detected via the Err object (IsError does not exist in VBScript).
' The caller's error state is restored to the default (On Error GoTo 0)
' before returning, which is safe for the normal request init path.
Function D_ArrCount(a)
    Dim x
    D_ArrCount = 0
    If IsArray(a) Then
        On Error Resume Next
        Err.Clear
        x = UBound(a)
        If Err.Number = 0 Then D_ArrCount = x + 1
        Err.Clear
        On Error GoTo 0
    End If
End Function

' Serialize one value as "len:value" (len = BSTR char count).
' Faithful: keeps the value's own string form. Do NOT use D_Str here - its
' numeric normalization (CDbl -> CStr) would reformat strings like "16.70"
' to "16.7" and change the rendered output after the cache round-trip.
Function D_SerField(v)
    Dim s
    If IsObject(v) Then
        s = ""
    ElseIf IsArray(v) Then
        s = ""
    ElseIf IsNull(v) Then
        s = ""
    ElseIf IsEmpty(v) Then
        s = ""
    Else
        s = CStr(v)
    End If
    D_SerField = Len(s) & ":" & s
End Function

' Read one "len:value" field from buf starting at pos (1-based). On return
' pos points just past the field.
Function D_ReadField(buf, ByRef pos)
    Dim c, n
    c = InStr(pos, buf, ":")
    If c < pos Then Err.Raise vbObjectError + 760, "D_ReadField", "bad field"
    n = CLng(Mid(buf, pos, c - pos))
    D_ReadField = Mid(buf, c + 1, n)
    pos = c + 1 + n
End Function

' Serialize a string->string dict as concatenated key/value fields.
Function D_SerDict(d)
    Dim k, s
    s = ""
    For Each k In d.Keys
        s = s & D_SerField(k) & D_SerField(d.Item(k))
    Next
    D_SerDict = s
End Function

' Inverse of D_SerDict for a whole part (reads to the end of part).
Function D_DeSerDict(part)
    Dim d, pos, k
    Set d = D_NewDict
    pos = 1
    Do While pos <= Len(part)
        k = D_ReadField(part, pos)
        D_DictSet d, k, D_ReadField(part, pos)
    Loop
    Set D_DeSerDict = d
End Function

' Serialize an array of strings: count field then one field per element.
Function D_SerArr(a)
    Dim i, s, n
    n = D_ArrCount(a)
    s = D_SerField(n)
    If n > 0 Then
        For i = 0 To n - 1
            s = s & D_SerField(a(i))
        Next
    End If
    D_SerArr = s
End Function

' Inverse of D_SerArr, reading at pos in buf.
Function D_ReadArr(buf, ByRef pos)
    Dim n, i
    n = CLng(D_ReadField(buf, pos))
    If n = 0 Then
        D_ReadArr = Array()
        Exit Function
    End If
    ReDim out(n - 1)
    For i = 0 To n - 1
        out(i) = D_ReadField(buf, pos)
    Next
    D_ReadArr = out
End Function

' Serialize the [links.N] array (array of string dicts).
Function D_SerLinks(links)
    Dim i, s
    s = D_SerField(D_ArrCount(links))
    For i = 0 To D_ArrCount(links) - 1
        s = s & D_SerField(D_SerDict(links(i)))
    Next
    D_SerLinks = s
End Function

' Inverse of D_SerLinks, reading at pos in buf.
Function D_ReadLinks(buf, ByRef pos)
    Dim n, i
    n = CLng(D_ReadField(buf, pos))
    If n = 0 Then
        D_ReadLinks = Array()
        Exit Function
    End If
    ReDim out(n - 1)
    For i = 0 To n - 1
        Set out(i) = D_DeSerDict(D_ReadField(buf, pos))
    Next
    D_ReadLinks = out
End Function

' Serialize one post dict (field order must match D_DeSerPost).
Function D_SerPost(p)
    Dim s
    s = D_SerField(p.Item("id"))
    s = s & D_SerField(p.Item("title"))
    s = s & D_SerField(p.Item("slug"))
    s = s & D_SerField(p.Item("date"))
    s = s & D_SerField(p.Item("dateText"))
    s = s & D_SerField(p.Item("year"))
    s = s & D_SerField(p.Item("category"))
    s = s & D_SerField(p.Item("brief"))
    s = s & D_SerField(p.Item("cover"))
    s = s & D_SerArr(p.Item("tags"))
    s = s & D_SerField(p.Item("tag"))
    s = s & D_SerField(p.Item("body"))
    s = s & D_SerField(p.Item("file"))
    D_SerPost = s
End Function

' Inverse of D_SerPost, reading at pos in buf.
Function D_DeSerPost(buf, ByRef pos)
    Dim d, id
    Set d = D_NewDict
    id = D_ReadField(buf, pos)
    If Len(id) > 0 Then
        d.Add "id", CLng(CDbl(id))
    Else
        d.Add "id", Null
    End If
    d.Add "title", D_ReadField(buf, pos)
    d.Add "slug", D_ReadField(buf, pos)
    d.Add "date", D_ReadField(buf, pos)
    d.Add "dateText", D_ReadField(buf, pos)
    d.Add "year", D_ReadField(buf, pos)
    d.Add "category", D_ReadField(buf, pos)
    d.Add "brief", D_ReadField(buf, pos)
    d.Add "cover", D_ReadField(buf, pos)
    d.Add "tags", D_ReadArr(buf, pos)
    d.Add "tag", D_ReadField(buf, pos)
    d.Add "body", D_ReadField(buf, pos)
    d.Add "file", D_ReadField(buf, pos)
    d.Add "url", "post.asp?f=" & d.Item("file")
    Set D_DeSerPost = d
End Function

' Build the full cache payload: sig, cfg, posts, moments, site data.
Function D_CacheSerialize(sig, cfg, posts, moments, data)
    Dim i, s, cats, tags, years, recent
    s = D_SerField(sig)
    s = s & D_SerField(D_SerDict(cfg.Item("site")))
    s = s & D_SerField(D_SerDict(cfg.Item("footer")))
    s = s & D_SerField(D_SerDict(cfg.Item("ui")))
    s = s & D_SerLinks(cfg.Item("links"))  ' in-place (NOT field-wrapped): D_ReadLinks reads count+links at pos
    s = s & D_SerField(UBound(posts) + 1)
    For i = 0 To UBound(posts)
        s = s & D_SerPost(posts(i))
    Next
    s = s & D_SerField(D_ArrCount(moments))
    For i = 0 To D_ArrCount(moments) - 1
        s = s & D_SerField(moments(i).Item("date"))
        s = s & D_SerField(moments(i).Item("dateText"))
        s = s & D_SerField(moments(i).Item("time"))
        s = s & D_SerArr(moments(i).Item("images"))
        s = s & D_SerField(moments(i).Item("text"))
        s = s & D_SerField(moments(i).Item("file"))
    Next
    s = s & D_SerField(data.Item("stats").Item("articleCount"))
    s = s & D_SerField(data.Item("stats").Item("categoryCount"))
    s = s & D_SerField(data.Item("stats").Item("tagCount"))
    s = s & D_SerField(data.Item("stats").Item("wordCountWan"))
    cats = data.Item("categories")
    s = s & D_SerField(D_ArrCount(cats))
    For i = 0 To D_ArrCount(cats) - 1
        s = s & D_SerField(cats(i).Item("name"))
        s = s & D_SerField(cats(i).Item("count"))
    Next
    tags = data.Item("tags")
    s = s & D_SerField(D_ArrCount(tags))
    For i = 0 To D_ArrCount(tags) - 1
        s = s & D_SerField(tags(i).Item("name"))
        s = s & D_SerField(tags(i).Item("count"))
        s = s & D_SerField(tags(i).Item("slug"))
    Next
    years = data.Item("years")
    s = s & D_SerField(D_ArrCount(years))
    For i = 0 To D_ArrCount(years) - 1
        s = s & D_SerField(years(i).Item("year"))
        s = s & D_SerField(years(i).Item("count"))
    Next
    recent = data.Item("recent")
    s = s & D_SerField(D_ArrCount(recent))
    D_CacheSerialize = s
End Function

' Extract the signature field from a payload (cheap mismatch check).
Function D_CachePayloadSig(payload)
    Dim pos
    pos = 1
    D_CachePayloadSig = D_ReadField(payload, pos)
End Function

' Inverse of D_CacheSerialize: returns a dict holding cfg / posts / moments
' / data rebuilt as plain objects with the exact shapes the loaders produce.
Function D_CacheDeSer(payload)
    Dim pos, res, cfg, data, stats, n, i, x_sigchk
    Dim posts, moments, cats, tags, years, recent
    pos = 1
    ' NOTE: must be an assignment - a bare parenthesized call statement
    ' ("D_ReadField(payload, pos)") is a compile error in this VBScript build.
    x_sigchk = D_ReadField(payload, pos)  ' embedded build-time signature
    Set res = D_NewDict
    Set cfg = D_NewDict
    cfg.Add "site", D_DeSerDict(D_ReadField(payload, pos))
    cfg.Add "footer", D_DeSerDict(D_ReadField(payload, pos))
    cfg.Add "ui", D_DeSerDict(D_ReadField(payload, pos))
    cfg.Add "links", D_ReadLinks(payload, pos)
    n = CLng(D_ReadField(payload, pos))
    If n = 0 Then
        posts = Array()
    Else
        ReDim posts(n - 1)
        For i = 0 To n - 1
            Set posts(i) = D_DeSerPost(payload, pos)
        Next
    End If
    n = CLng(D_ReadField(payload, pos))
    If n = 0 Then
        moments = Array()
    Else
        ReDim moments(n - 1)
        For i = 0 To n - 1
            Set moments(i) = D_NewDict
            moments(i).Add "date", D_ReadField(payload, pos)
            moments(i).Add "dateText", D_ReadField(payload, pos)
            moments(i).Add "time", D_ReadField(payload, pos)
            moments(i).Add "images", D_ReadArr(payload, pos)
            moments(i).Add "imageCount", D_ArrCount(moments(i).Item("images"))
            moments(i).Add "text", D_ReadField(payload, pos)
            moments(i).Add "file", D_ReadField(payload, pos)
        Next
    End If
    Set stats = D_NewDict
    stats.Add "articleCount", CLng(CDbl(D_ReadField(payload, pos)))
    stats.Add "categoryCount", CLng(CDbl(D_ReadField(payload, pos)))
    stats.Add "tagCount", CLng(CDbl(D_ReadField(payload, pos)))
    stats.Add "wordCountWan", D_ReadField(payload, pos)
    n = CLng(D_ReadField(payload, pos))
    If n = 0 Then cats = Array() Else ReDim cats(n - 1)
    For i = 0 To n - 1
        Set cats(i) = D_NewDict
        cats(i).Add "name", D_ReadField(payload, pos)
        cats(i).Add "count", CLng(CDbl(D_ReadField(payload, pos)))
    Next
    n = CLng(D_ReadField(payload, pos))
    If n = 0 Then tags = Array() Else ReDim tags(n - 1)
    For i = 0 To n - 1
        Set tags(i) = D_NewDict
        tags(i).Add "name", D_ReadField(payload, pos)
        tags(i).Add "count", CLng(CDbl(D_ReadField(payload, pos)))
        tags(i).Add "slug", D_ReadField(payload, pos)
    Next
    n = CLng(D_ReadField(payload, pos))
    If n = 0 Then years = Array() Else ReDim years(n - 1)
    For i = 0 To n - 1
        Set years(i) = D_NewDict
        years(i).Add "year", D_ReadField(payload, pos)
        years(i).Add "count", CLng(CDbl(D_ReadField(payload, pos)))
    Next
    n = CLng(D_ReadField(payload, pos))
    If n = 0 Then recent = Array() Else ReDim recent(n - 1)
    For i = 0 To n - 1
        Set recent(i) = posts(i)
    Next
    Set data = D_NewDict
    data.Add "stats", stats
    data.Add "categories", cats
    data.Add "tags", tags
    data.Add "years", years
    data.Add "recent", recent
    res.Add "cfg", cfg
    res.Add "posts", posts
    res.Add "moments", moments
    res.Add "data", data
    Set D_CacheDeSer = res
End Function
%>
