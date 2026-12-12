<%
' ============================================================================
' comments.asp - flat-file comment store (no database)
' Included by asp/post.asp (render) and asp/comment.asp (submit).
'
' Storage : /comments/<post-slug>.txt, UTF-16LE, one file per post
' Record  : ts [US] nick [US] site [US] body [RS]
'   US = Chr(31) unit separator, RS = Chr(30) record separator.
'   Chosen because a comment body may carry any printable character
'   (commas, pipes, quotes, even line breaks) without breaking the parse.
' Security: slug is validated against path characters, body is HTML-escaped
'   on output, site URL must start with http:// or https://.
' ============================================================================

Dim C_US, C_RS
Dim C_NICK_MAX, C_SITE_MAX, C_BODY_MIN, C_BODY_MAX, C_GAP_SEC

C_US = Chr(31)
C_RS = Chr(30)
C_NICK_MAX = 24
C_SITE_MAX = 120
C_BODY_MIN = 2
C_BODY_MAX = 2000
C_GAP_SEC = 20

Function C_Dir()
    C_Dir = g_Root & "comments\"
End Function

' True when the slug cannot be used safely as a file name.
Function C_BadSlug(s)
    Dim i, c, bad
    C_BadSlug = True
    s = D_Str(s)
    If Len(s) = 0 Or Len(s) > 150 Then Exit Function
    If InStr(s, "..") > 0 Then Exit Function
    bad = "\/:*?""<>|" & Chr(0) & Chr(9) & Chr(10) & Chr(13)
    For i = 1 To Len(s)
        c = Mid(s, i, 1)
        If InStr(bad, c) > 0 Then Exit Function
    Next
    C_BadSlug = False
End Function

Function C_Path(slug)
    C_Path = C_Dir() & slug & ".txt"
End Function

Function C_Stamp()
    Dim d
    d = Now()
    C_Stamp = Year(d) & "-" & Right("0" & Month(d), 2) & "-" & Right("0" & Day(d), 2) & _
              " " & Right("0" & Hour(d), 2) & ":" & Right("0" & Minute(d), 2)
End Function

Function C_Unix()
    C_Unix = CLng((DateDiff("s", #1/1/1970#, Now())))
End Function

' Drop the record separators so a crafted body cannot forge extra records.
Function C_Clean(s)
    s = D_Str(s)
    s = Replace(s, Chr(0), "")
    s = Replace(s, C_US, "")
    s = Replace(s, C_RS, "")
    Do While InStr(s, vbCrLf & vbCrLf & vbCrLf) > 0
        s = Replace(s, vbCrLf & vbCrLf & vbCrLf, vbCrLf & vbCrLf)
    Loop
    C_Clean = s
End Function

Function C_SafeUrl(u)
    Dim l
    l = LCase(Trim(D_Str(u)))
    C_SafeUrl = ""
    If Left(l, 7) = "http://" Then C_SafeUrl = Trim(u)
    If Left(l, 8) = "https://" Then C_SafeUrl = Trim(u)
    If Len(C_SafeUrl) > C_SITE_MAX Then C_SafeUrl = ""
End Function

' Append one record. Returns False when the file cannot be written.
Function C_Add(slug, nick, site, body)
    Dim fso, dirPath, f, rec, ok
    C_Add = False
    Set fso = CreateObject("Scripting.FileSystemObject")
    dirPath = C_Dir()
    On Error Resume Next
    If Not fso.FolderExists(dirPath) Then fso.CreateFolder dirPath
    If Err.Number <> 0 Then Err.Clear
    rec = C_Stamp() & C_US & C_Clean(nick) & C_US & C_Clean(site) & C_US & C_Clean(body) & C_RS
    ok = False
    Application.Lock
    Set f = fso.OpenTextFile(C_Path(slug), 8, True, -1)
    If Err.Number = 0 Then
        f.Write rec
        f.Close
        If Err.Number = 0 Then ok = True
    End If
    Application.Unlock
    On Error GoTo 0
    C_Add = ok
End Function

' Render every comment of one post, newest first. outCount receives the total.
Function C_ListHtml(slug, outCount)
    Dim fso, p, f, raw, recs, fields, i, n, html, bodyHtml, siteHtml, siteUrl
    outCount = 0
    C_ListHtml = ""
    If C_BadSlug(slug) Then Exit Function
    Set fso = CreateObject("Scripting.FileSystemObject")
    p = C_Path(slug)
    If Not fso.FileExists(p) Then Exit Function
    On Error Resume Next
    Set f = fso.OpenTextFile(p, 1, False, -1)
    If Err.Number <> 0 Then
        Err.Clear
        On Error GoTo 0
        Exit Function
    End If
    raw = f.ReadAll
    f.Close
    On Error GoTo 0
    If InStr(raw, C_RS) = 0 Then Exit Function

    recs = Split(raw, C_RS)
    n = 0
    html = ""
    For i = 0 To UBound(recs) - 1
        If Len(Trim(recs(i))) > 0 Then
            fields = Split(recs(i), C_US)
            If UBound(fields) >= 3 Then
                n = n + 1
                bodyHtml = hEsc(fields(3))
                bodyHtml = Replace(bodyHtml, vbCrLf, "<br />")
                bodyHtml = Replace(bodyHtml, vbLf, "<br />")
                siteUrl = C_SafeUrl(fields(2))
                If Len(siteUrl) > 0 Then
                    siteHtml = " <a class=""c-site"" href=""" & hEsc(siteUrl) & """ rel=""nofollow noopener"" target=""_blank"">" & hEsc(Mid(siteUrl, InStr(4, siteUrl, "//") + 2)) & "</a>"
                Else
                    siteHtml = ""
                End If
                html = "<li class=""c-item""><p class=""c-meta""><span class=""c-name"">" & hEsc(fields(1)) & "</span>" & siteHtml & " <span class=""c-time"">" & hEsc(fields(0)) & "</span></p><p class=""c-body"">" & bodyHtml & "</p></li>" & html
            End If
        End If
    Next
    outCount = n
    C_ListHtml = html
End Function

' Per-IP throttle: comments/_rate.txt keeps the last submission only.
Function C_RateBlocked(ip)
    Dim fso, p, f, s, parts
    C_RateBlocked = False
    ip = Trim(D_Str(ip))
    If Len(ip) = 0 Then Exit Function
    Set fso = CreateObject("Scripting.FileSystemObject")
    p = C_Dir() & "_rate.txt"
    If Not fso.FileExists(p) Then Exit Function
    On Error Resume Next
    Set f = fso.OpenTextFile(p, 1, False, -1)
    If Err.Number = 0 Then
        s = f.ReadAll
        f.Close
    End If
    On Error GoTo 0
    parts = Split(D_Str(s), "|")
    If UBound(parts) >= 1 Then
        If Trim(parts(0)) = ip And IsNumeric(parts(1)) Then
            If C_Unix() - CLng(parts(1)) < C_GAP_SEC Then C_RateBlocked = True
        End If
    End If
End Function

Sub C_RateTouch(ip)
    Dim fso, dirPath, f
    ip = Trim(D_Str(ip))
    If Len(ip) = 0 Then Exit Sub
    Set fso = CreateObject("Scripting.FileSystemObject")
    dirPath = C_Dir()
    On Error Resume Next
    If Not fso.FolderExists(dirPath) Then fso.CreateFolder dirPath
    Set f = fso.CreateTextFile(dirPath & "_rate.txt", True, True)
    If Err.Number = 0 Then
        f.Write ip & "|" & C_Unix()
        f.Close
    End If
    On Error GoTo 0
End Sub

' --- POST body parsing ------------------------------------------------------
' Request.Form cannot be used: the response is UTF-8 but Request.CodePage is
' not settable, so Chinese arrives mangled. Read the raw bytes, let ADODB.Stream
' decode them as UTF-8, then percent-decode the values with Utf8UrlDecode.
Function C_PostRaw()
    Dim total, bin, stm
    C_PostRaw = ""
    total = Request.TotalBytes
    If total <= 0 Then Exit Function
    If total > 200000 Then Exit Function
    On Error Resume Next
    bin = Request.BinaryRead(total)
    If Err.Number <> 0 Then
        Err.Clear
        On Error GoTo 0
        Exit Function
    End If
    Set stm = Server.CreateObject("ADODB.Stream")
    stm.Type = 1
    stm.Open
    stm.Write bin
    stm.Position = 0
    stm.Type = 2
    stm.Charset = "utf-8"
    If Err.Number = 0 Then C_PostRaw = stm.ReadText()
    stm.Close
    Set stm = Nothing
    On Error GoTo 0
End Function

Function C_PostVal(raw, name)
    Dim pairs, i, eqPos
    C_PostVal = ""
    If Len(raw) = 0 Then Exit Function
    pairs = Split(raw, "&")
    For i = 0 To UBound(pairs)
        eqPos = InStr(pairs(i), "=")
        If eqPos > 0 Then
            If Left(pairs(i), eqPos - 1) = name Then C_PostVal = Utf8UrlDecode(Mid(pairs(i), eqPos + 1))
        End If
    Next
End Function
%>