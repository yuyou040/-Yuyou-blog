<%
' ============================================================================
' comments.asp - flat-file comment store (no database)
' Included by asp/post.asp (render) and asp/comment.asp (submit).
'
' Storage : /comments/<post-slug>.txt          - approved, rendered on the post
'           /comments/pending/<post-slug>.txt  - waiting for review
'           UTF-16LE, one file per post in each folder.
' Record  : ts [US] nick [US] site [US] body [US] mail [RS]
'   US = Chr(31) unit separator, RS = Chr(30) record separator.
'   Chosen because a comment body may carry any printable character
'   (commas, pipes, quotes, even line breaks) without breaking the parse.
'   mail sits last so a record written before the field existed still parses
'   (UBound(fields) >= 3 is enough to render; >= 4 gives the address).
' Security: slug is validated against path characters, body is HTML-escaped
'   on output, site URL must start with http:// or https://.
'   The mail column is never rendered on a post page - only review.asp sees it.
' ============================================================================

Dim C_US, C_RS
Dim C_NICK_MAX, C_SITE_MAX, C_BODY_MIN, C_BODY_MAX, C_GAP_SEC, C_MAIL_MAX, C_REPLY_MAX
Dim C_PENDING_MAX, C_PENDING_BYTES

C_US = Chr(31)
C_RS = Chr(30)
C_NICK_MAX = 24
C_SITE_MAX = 120
C_BODY_MIN = 2
C_BODY_MAX = 2000
C_GAP_SEC = 20
C_MAIL_MAX = 100
C_REPLY_MAX = 1000
' Hard stop on the review queue: a poster cannot fill the disk with pending
' entries (per post, and for the folder as a whole).
C_PENDING_MAX = 100
C_PENDING_BYTES = 1048576

Function C_Dir()
    C_Dir = g_Root & "comments\"
End Function

Function C_PendingDir()
    C_PendingDir = C_Dir() & "pending\"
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

Function C_PendingPath(slug)
    C_PendingPath = C_PendingDir() & slug & ".txt"
End Function

' Empty is fine (the field is optional). Otherwise: one @, something before and
' after it, a dot in the domain, no blanks, nothing that could break the record.
' review.asp builds the reply link as "mailto:" & address & "?subject=...", so
' an address carrying ? & = # or % would open its own query string and rewrite
' the subject or body of the draft. Those characters are never valid in a real
' address, so they are rejected outright.
Function C_MailOk(m)
    Dim s, at, i, bad
    C_MailOk = False
    s = Trim(D_Str(m))
    If Len(s) = 0 Then
        C_MailOk = True
        Exit Function
    End If
    If Len(s) > C_MAIL_MAX Then Exit Function
    If InStr(s, " ") > 0 Then Exit Function
    If InStr(s, vbTab) > 0 Then Exit Function
    bad = "?&=#%" & "/\" & Chr(34) & Chr(39) & "<>(),;:|"
    For i = 1 To Len(s)
        If InStr(bad, Mid(s, i, 1)) > 0 Then Exit Function
    Next
    at = InStr(s, "@")
    If at < 2 Then Exit Function
    If InStr(at + 1, s, "@") > 0 Then Exit Function
    If at >= Len(s) Then Exit Function
    If InStr(at, s, ".") = 0 Then Exit Function
    C_MailOk = True
End Function

' UTF-8 percent-encoding. Server.URLEncode uses the response code page, which
' mangles Chinese inside a mailto: subject; this walks the UTF-8 bytes instead.
Function C_UrlEncUtf8(s)
    Dim stm, bytes, i, b, out, startByte
    out = ""
    s = D_Str(s)
    If Len(s) = 0 Then
        C_UrlEncUtf8 = ""
        Exit Function
    End If
    On Error Resume Next
    Set stm = Server.CreateObject("ADODB.Stream")
    stm.Type = 2
    stm.Charset = "utf-8"
    stm.Open
    stm.WriteText s
    stm.Position = 0
    stm.Type = 1
    bytes = stm.Read
    stm.Close
    Set stm = Nothing
    If Err.Number <> 0 Then
        Err.Clear
        On Error GoTo 0
        C_UrlEncUtf8 = ""
        Exit Function
    End If
    On Error GoTo 0
    ' ADODB.Stream writes a UTF-8 BOM; drop it or it lands in the mailto subject.
    startByte = 1
    If LenB(bytes) >= 3 Then
        If AscB(MidB(bytes, 1, 1)) = 239 And AscB(MidB(bytes, 2, 1)) = 187 And AscB(MidB(bytes, 3, 1)) = 191 Then startByte = 4
    End If
    For i = startByte To LenB(bytes)
        b = AscB(MidB(bytes, i, 1))
        If (b >= 48 And b <= 57) Or (b >= 65 And b <= 90) Or (b >= 97 And b <= 122) Or b = 45 Or b = 46 Or b = 95 Or b = 126 Then
            out = out & Chr(b)
        Else
            out = out & "%" & Right("0" & Hex(b), 2)
        End If
    Next
    C_UrlEncUtf8 = out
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

' Append one record to the pending queue. Returns False when it cannot be written.
Function C_Add(slug, nick, site, body, mail)
    Dim fso, dirPath, f, rec, ok
    C_Add = False
    Set fso = CreateObject("Scripting.FileSystemObject")
    dirPath = C_PendingDir()
    On Error Resume Next
    If Not fso.FolderExists(C_Dir()) Then fso.CreateFolder C_Dir()
    If Not fso.FolderExists(dirPath) Then fso.CreateFolder dirPath
    If Err.Number <> 0 Then Err.Clear
    rec = C_Stamp() & C_US & C_Clean(nick) & C_US & C_Clean(site) & C_US & C_Clean(body) & C_US & C_Clean(mail) & C_RS
    ok = False
    Application.Lock
    Set f = fso.OpenTextFile(C_PendingPath(slug), 8, True, -1)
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
    Dim fso, p, f, raw, recs, fields, i, n, html, bodyHtml, siteHtml, siteUrl, replyHtml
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
                ' A reply written from the review page is two extra fields:
                ' index 5 is its timestamp, index 6 its text.
                replyHtml = ""
                If UBound(fields) >= 6 Then
                    If Len(Trim(fields(6))) > 0 Then
                        replyHtml = "<div class=""c-reply""><p class=""c-reply-meta""><span class=""c-reply-name"">" & hEsc(uiGet("cReplyBy")) & "</span> <span class=""c-time"">" & hEsc(fields(5)) & "</span></p><p class=""c-reply-body"">" & Replace(Replace(hEsc(fields(6)), vbCrLf, "<br />"), vbLf, "<br />") & "</p></div>"
                    End If
                End If
                siteUrl = C_SafeUrl(fields(2))
                If Len(siteUrl) > 0 Then
                    siteHtml = " <a class=""c-site"" href=""" & hEsc(siteUrl) & """ rel=""nofollow noopener"" target=""_blank"">" & hEsc(Mid(siteUrl, InStr(4, siteUrl, "//") + 2)) & "</a>"
                Else
                    siteHtml = ""
                End If
                html = "<li class=""c-item""><p class=""c-meta""><span class=""c-name"">" & hEsc(fields(1)) & "</span>" & siteHtml & " <span class=""c-time"">" & hEsc(fields(0)) & "</span></p><p class=""c-body"">" & bodyHtml & "</p>" & replyHtml & "</li>" & html
            End If
        End If
    Next
    outCount = n
    C_ListHtml = html
End Function

' --- review queue -----------------------------------------------------------

' Read one comment file into an array of raw records. Missing or empty file -> Array().
Function C_ReadRecs(path)
    Dim fso, f, raw, recs, out, i, n
    C_ReadRecs = Array()
    Set fso = CreateObject("Scripting.FileSystemObject")
    If Not fso.FileExists(path) Then Exit Function
    On Error Resume Next
    Set f = fso.OpenTextFile(path, 1, False, -1)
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
    n = -1
    For i = 0 To UBound(recs) - 1
        If Len(Trim(recs(i))) > 0 Then
            n = n + 1
            If n = 0 Then
                ReDim out(0)
            Else
                ReDim Preserve out(n)
            End If
            out(n) = recs(i)
        End If
    Next
    If n >= 0 Then C_ReadRecs = out
End Function

' Rewrite a comment file from an array of records. Empty array -> delete the file.
Function C_WriteRecs(path, arr)
    Dim fso, f, i, ok
    C_WriteRecs = False
    Set fso = CreateObject("Scripting.FileSystemObject")
    On Error Resume Next
    If UBound(arr) < 0 Then
        If fso.FileExists(path) Then fso.DeleteFile path, True
        If Err.Number <> 0 Then Err.Clear
        On Error GoTo 0
        C_WriteRecs = True
        Exit Function
    End If
    ok = False
    Application.Lock
    Set f = fso.CreateTextFile(path, True, True)
    If Err.Number = 0 Then
        For i = 0 To UBound(arr)
            f.Write arr(i) & C_RS
        Next
        f.Close
        If Err.Number = 0 Then ok = True
    End If
    Application.Unlock
    On Error GoTo 0
    C_WriteRecs = ok
End Function

' Move record idx of a pending file into the live file, or drop it.
' Approve and delete both rewrite the pending file, so one call handles each.
Function C_PendingMove(slug, idx, doApprove)
    Dim recs, one, rest, fso, f, i, k, ok
    C_PendingMove = False
    If C_BadSlug(slug) Then Exit Function
    If Not IsNumeric(idx) Then Exit Function
    idx = CLng(idx)
    recs = C_ReadRecs(C_PendingPath(slug))
    If Not IsArray(recs) Then Exit Function
    If idx < 0 Or idx > UBound(recs) Then Exit Function
    one = recs(idx)
    Set fso = CreateObject("Scripting.FileSystemObject")

    If doApprove Then
        ok = False
        On Error Resume Next
        Application.Lock
        Set f = fso.OpenTextFile(C_Path(slug), 8, True, -1)
        If Err.Number = 0 Then
            f.Write one & C_RS
            f.Close
            If Err.Number = 0 Then ok = True
        End If
        Application.Unlock
        On Error GoTo 0
        If Not ok Then Exit Function
    End If

    If UBound(recs) = 0 Then
        On Error Resume Next
        If fso.FileExists(C_PendingPath(slug)) Then fso.DeleteFile C_PendingPath(slug), True
        If Err.Number <> 0 Then Err.Clear
        On Error GoTo 0
        C_PendingMove = True
        Exit Function
    End If

    ReDim rest(UBound(recs) - 1)
    k = 0
    For i = 0 To UBound(recs)
        If i <> idx Then
            rest(k) = recs(i)
            k = k + 1
        End If
    Next
    C_PendingMove = C_WriteRecs(C_PendingPath(slug), rest)
End Function

' Build one review section. folderPath is comments\ or comments\pending\;
' isPending adds the approve button, and the return value is inserted as-is.
Function C_ReviewListHtml(folderPath, isPending, outTotal)
    Dim fso, folder, fileObj, slug, recs, i, fields, title, nick, mail, body, ts
    Dim groupHtml, itemHtml, html, total, mailHref, bodyHtml, siteUrl, post
    Dim rTs, rBody, rHtml, replyBox, pendingFlag
    outTotal = 0
    C_ReviewListHtml = ""
    If isPending Then pendingFlag = "1" Else pendingFlag = "0"
    Set fso = CreateObject("Scripting.FileSystemObject")
    If Not fso.FolderExists(folderPath) Then Exit Function
    Set folder = fso.GetFolder(folderPath)
    html = ""
    total = 0
    For Each fileObj In folder.Files
        If LCase(Right(fileObj.Name, 4)) = ".txt" And Left(fileObj.Name, 1) <> "_" Then
            slug = Left(fileObj.Name, Len(fileObj.Name) - 4)
            If Not C_BadSlug(slug) Then
                recs = C_ReadRecs(fileObj.Path)
                If IsArray(recs) Then
                    If UBound(recs) >= 0 Then
                        Set post = FindPostByFile(slug)
                        If post Is Nothing Then
                            title = slug
                        Else
                            title = D_Str(post.Item("title"))
                        End If
                        groupHtml = ""
                        For i = UBound(recs) To 0 Step -1
                            fields = Split(recs(i), C_US)
                            If UBound(fields) >= 3 Then
                                ts = fields(0)
                                nick = fields(1)
                                siteUrl = C_SafeUrl(fields(2))
                                body = fields(3)
                                mail = ""
                                If UBound(fields) >= 4 Then mail = Trim(fields(4))
                                bodyHtml = hEsc(body)
                                bodyHtml = Replace(bodyHtml, vbCrLf, "<br />")
                                bodyHtml = Replace(bodyHtml, vbLf, "<br />")
                                mailHref = ""
                                If Len(mail) > 0 Then
                                    mailHref = "mailto:" & hEsc(mail) & "?subject=" & C_UrlEncUtf8("Re: " & title) & _
                                               "&body=" & C_UrlEncUtf8("> " & Replace(Left(body, 600), vbCrLf, vbCrLf & "> "))
                                End If
                                itemHtml = "<li class=""rv-item"">"
                                itemHtml = itemHtml & "<p class=""rv-meta""><span class=""rv-name"">" & hEsc(nick) & "</span>"
                                If Len(siteUrl) > 0 Then
                                    itemHtml = itemHtml & " <a class=""rv-site"" href=""" & hEsc(siteUrl) & """ rel=""nofollow noopener"" target=""_blank"">" & hEsc(uiGet("rvSite")) & "</a>"
                                End If
                                itemHtml = itemHtml & " <span class=""rv-time"">" & hEsc(ts) & "</span> "
                                If Len(mail) > 0 Then
                                    itemHtml = itemHtml & "<a class=""rv-mail"" href=""" & mailHref & """>" & hEsc(mail) & "</a>"
                                Else
                                    itemHtml = itemHtml & "<span class=""rv-mail rv-mail-none"">" & hEsc(uiGet("rvMailNone")) & "</span>"
                                End If
                                itemHtml = itemHtml & "</p>"
                                itemHtml = itemHtml & "<p class=""rv-text"">" & bodyHtml & "</p>"

                                ' existing public reply, if any
                                rTs = ""
                                rBody = ""
                                If UBound(fields) >= 6 Then
                                    rTs = hEsc(fields(5))
                                    rBody = fields(6)
                                End If
                                rHtml = ""
                                If Len(Trim(rBody)) > 0 Then
                                    rHtml = "<div class=""rv-replied""><p class=""rv-replied-meta"">" & hEsc(uiGet("cReplyBy")) & " <span class=""rv-time"">" & rTs & "</span></p><p class=""rv-replied-text"">" & Replace(Replace(hEsc(rBody), vbCrLf, "<br />"), vbLf, "<br />") & "</p></div>"
                                End If
                                itemHtml = itemHtml & rHtml

                                ' approve only makes sense while the record is pending
                                approveBtn = ""
                                If isPending Then
                                    approveBtn = "<form method=""post"" action=""review.asp""><input type=""hidden"" name=""a"" value=""ok"" /><input type=""hidden"" name=""f"" value=""" & hEsc(slug) & """ /><input type=""hidden"" name=""i"" value=""" & i & """ /><button type=""submit"" class=""rv-btn rv-ok"">" & hEsc(uiGet("rvApprove")) & "</button></form>"
                                End If
                                itemHtml = itemHtml & "<div class=""rv-ops"">"
                                itemHtml = itemHtml & approveBtn
                                itemHtml = itemHtml & "<form method=""post"" action=""review.asp""><input type=""hidden"" name=""a"" value=""del"" /><input type=""hidden"" name=""f"" value=""" & hEsc(slug) & """ /><input type=""hidden"" name=""i"" value=""" & i & """ /><button type=""submit"" class=""rv-btn rv-del"">" & hEsc(uiGet("rvDelete")) & "</button></form>"
                                If Len(mailHref) > 0 Then
                                    itemHtml = itemHtml & "<a class=""rv-btn rv-reply"" href=""" & mailHref & """>" & hEsc(uiGet("rvReply")) & "</a>"
                                End If
                                itemHtml = itemHtml & "</div>"

                                ' public reply form, folded away by default
                                replyBox = "<details class=""rv-replybox""><summary>" & hEsc(uiGet("rvReplyPublic")) & "</summary>"
                                replyBox = replyBox & "<form method=""post"" action=""review.asp""><input type=""hidden"" name=""a"" value=""reply"" /><input type=""hidden"" name=""f"" value=""" & hEsc(slug) & """ /><input type=""hidden"" name=""i"" value=""" & i & """ /><input type=""hidden"" name=""p"" value=""" & pendingFlag & """ />"
                                replyBox = replyBox & "<textarea class=""rv-textarea"" name=""t"" rows=""3"" placeholder=""" & hEsc(uiGet("rvReplyPh")) & """>" & hEsc(rBody) & "</textarea>"
                                replyBox = replyBox & "<p class=""rv-reply-save""><button type=""submit"" class=""rv-btn rv-ok"">" & hEsc(uiGet("rvReplySave")) & "</button></p></form></details>"
                                itemHtml = itemHtml & replyBox & "</li>"
                                groupHtml = groupHtml & itemHtml
                                total = total + 1
                            End If
                        Next
                        If Len(groupHtml) > 0 Then
                            html = html & "<section class=""rv-group""><h2 class=""rv-group-head""><a href=""" & hEsc(g_Pub & "post.asp?f=" & slug) & """>" & hEsc(title) & "</a></h2><ul class=""rv-list"">" & groupHtml & "</ul></section>"
                        End If
                    End If
                End If
            End If
        End If
    Next
    outTotal = total
    C_ReviewListHtml = html
End Function

' Write (or clear) the public reply of record idx. Empty text removes it.
Function C_SetReply(slug, idx, text, isPending)
    Dim recs, fields, f2, i, path, stamp, fso
    C_SetReply = False
    If C_BadSlug(slug) Then Exit Function
    If Not IsNumeric(idx) Then Exit Function
    idx = CLng(idx)
    If isPending Then
        path = C_PendingPath(slug)
    Else
        path = C_Path(slug)
    End If
    If idx < 0 Then Exit Function
    recs = C_ReadRecs(path)
    If Not IsArray(recs) Then Exit Function
    If UBound(recs) < 0 Then Exit Function
    If idx > UBound(recs) Then Exit Function

    text = Trim(C_Clean(text))
    If Len(text) > C_REPLY_MAX Then text = Left(text, C_REPLY_MAX)
    stamp = ""
    If Len(text) > 0 Then stamp = C_Stamp()

    fields = Split(recs(idx), C_US)
    ReDim f2(6)
    For i = 0 To 6
        f2(i) = ""
        If i <= UBound(fields) Then f2(i) = fields(i)
    Next
    f2(5) = stamp
    f2(6) = text
    recs(idx) = Join(f2, C_US)
    C_SetReply = C_WriteRecs(path, recs)
End Function

' Remove record idx from the published file. Deleting the last one removes the
' file itself, which is the same state a never-commented post is in.
Function C_DropRecord(slug, idx)
    Dim recs, rest, i, k
    C_DropRecord = False
    If C_BadSlug(slug) Then Exit Function
    If Not IsNumeric(idx) Then Exit Function
    idx = CLng(idx)
    recs = C_ReadRecs(C_Path(slug))
    If Not IsArray(recs) Then Exit Function
    If UBound(recs) < 0 Then Exit Function
    If idx < 0 Or idx > UBound(recs) Then Exit Function
    If UBound(recs) = 0 Then
        C_DropRecord = C_WriteRecs(C_Path(slug), Array())
        Exit Function
    End If
    ReDim rest(UBound(recs) - 1)
    k = 0
    For i = 0 To UBound(recs)
        If i <> idx Then
            rest(k) = recs(i)
            k = k + 1
        End If
    Next
    C_DropRecord = C_WriteRecs(C_Path(slug), rest)
End Function

' Total size of the pending folder, in bytes. Cheap enough to run per submit
' and it is the only real guard against someone filling the disk.
Function C_PendingBytes()
    Dim fso, folder, fileObj, total
    total = 0
    C_PendingBytes = 0
    Set fso = CreateObject("Scripting.FileSystemObject")
    If Not fso.FolderExists(C_PendingDir()) Then Exit Function
    On Error Resume Next
    Set folder = fso.GetFolder(C_PendingDir())
    If Err.Number = 0 Then
        For Each fileObj In folder.Files
            total = total + fileObj.Size
        Next
    End If
    If Err.Number <> 0 Then Err.Clear
    On Error GoTo 0
    C_PendingBytes = total
End Function

' True when this post (or the queue as a whole) has taken as much as it may.
Function C_PendingFull(slug)
    Dim recs, cnt
    C_PendingFull = False
    recs = C_ReadRecs(C_PendingPath(slug))
    cnt = 0
    If IsArray(recs) Then cnt = UBound(recs) + 1
    If cnt >= C_PENDING_MAX Then
        C_PendingFull = True
        Exit Function
    End If
    If C_PendingBytes() >= C_PENDING_BYTES Then C_PendingFull = True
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