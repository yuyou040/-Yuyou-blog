<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/comments.asp" -->
<%
' ============================================================================
' review.asp - comment moderation. Comments are written to comments/pending/
' and only appear on a post page after they are approved here.
'
' The passphrase lives in config.ini [admin] reviewKey. That section is NOT
' part of site-cache.dat (D_CacheSerialize only carries site/footer/ui/links),
' so it is read straight from config.ini on each request.
'
' Auth: a POST of the passphrase mints a random session id kept in
' comments/_rev.txt; the cookie only carries that id (7 days, HttpOnly,
' SameSite=Strict, Secure over HTTPS). Five wrong attempts from one address
' trigger a 10-minute cool-down. Approve/delete/reply are POST too, so a
' prefetched or bookmarked link cannot change anything.
' ============================================================================
Dim x_key, x_tok, x_authed, x_act, x_f, x_i, x_t, x_p, x_given, x_err
Dim x_list, x_total, x_pub, x_pubTotal, x_cmode, x_done, x_method, x_raw

' --- config.ini [section] key -----------------------------------------------
Function R_Cfg(sect, key)
    Dim stm, text, lines, i, v, cur, eq, k
    R_Cfg = ""
    On Error Resume Next
    Set stm = Server.CreateObject("ADODB.Stream")
    stm.Type = 2
    stm.Charset = "utf-8"
    stm.Open
    stm.LoadFromFile g_Root & "config.ini"
    If Err.Number = 0 Then text = stm.ReadText
    stm.Close
    Set stm = Nothing
    On Error GoTo 0
    If Len(D_Str(text)) = 0 Then Exit Function
    ' config.ini is UTF-8 with LF endings; VBScript Trim only strips spaces,
    ' so normalise the line breaks first or every value keeps a stray vbLf.
    text = Replace(text, vbCrLf, vbLf)
    text = Replace(text, vbCr, vbLf)
    lines = Split(text, vbLf)
    cur = ""
    For i = 0 To UBound(lines)
        v = Trim(Replace(lines(i), vbCr, ""))
        If Len(v) > 0 Then
            If Left(v, 1) = "[" Then
                eq = InStr(v, "]")
                If eq > 2 Then cur = LCase(Mid(v, 2, eq - 2))
            ElseIf Left(v, 1) <> ";" And Left(v, 1) <> "#" Then
                eq = InStr(v, "=")
                If eq > 1 Then
                    k = Trim(Left(v, eq - 1))
                    If cur = LCase(sect) And LCase(k) = LCase(key) Then
                        R_Cfg = Trim(Mid(v, eq + 1))
                        Exit Function
                    End If
                End If
            End If
        End If
    Next
End Function

' --- review session ---------------------------------------------------------
' The cookie used to hold R_Token(passphrase), a short polynomial hash whose
' whole space is roughly 10^6 x length: it could be found by iterating the
' cookie instead of guessing the passphrase. A login now mints a random GUID,
' stored server-side with an expiry, and the cookie carries only that GUID.
' Logout and expiry revoke it.
Const R_SESS_TTL = 604800   ' 7 days, in seconds
Const R_FAIL_MAX = 5        ' wrong passphrase attempts before a cool-down
Const R_FAIL_WIN = 600      ' cool-down length, in seconds

Function R_SessPath()
    R_SessPath = g_Root & "comments\_rev.txt"
End Function

Function R_FailPath()
    R_FailPath = g_Root & "comments\_revfail.txt"
End Function

' Small ASCII files, so a plain text read/write is enough. Missing file -> "".
Function R_ReadText(path)
    Dim fso, f, s
    R_ReadText = ""
    Set fso = CreateObject("Scripting.FileSystemObject")
    If Not fso.FileExists(path) Then Exit Function
    On Error Resume Next
    Set f = fso.OpenTextFile(path, 1, False, 0)
    If Err.Number = 0 Then
        s = f.ReadAll
        f.Close
    End If
    If Err.Number <> 0 Then Err.Clear
    On Error GoTo 0
    R_ReadText = D_Str(s)
End Function

Function R_WriteText(path, text)
    Dim fso, f
    R_WriteText = False
    Set fso = CreateObject("Scripting.FileSystemObject")
    On Error Resume Next
    Set f = fso.CreateTextFile(path, True, False)
    If Err.Number = 0 Then
        f.Write text
        f.Close
        If Err.Number = 0 Then R_WriteText = True
    End If
    If Err.Number <> 0 Then Err.Clear
    On Error GoTo 0
End Function

' A random session id. Scriptlet.TypeLib hands out a real GUID; when the
' component is unavailable the fallback still mixes 40 pseudo-random picks with
' the clock, which is far above the old ~10^6 space.
' Note: Guid comes back as "{....}" with a trailing NUL, so only [a-z0-9] is
' kept - that also makes the value safe to drop into a cookie verbatim.
Function R_NewToken()
    Dim tl, raw, s, i, c, pool
    raw = ""
    On Error Resume Next
    Set tl = Server.CreateObject("Scriptlet.TypeLib")
    raw = LCase("" & tl.Guid)
    Set tl = Nothing
    If Err.Number <> 0 Then
        Err.Clear
        raw = ""
    End If
    On Error GoTo 0
    s = ""
    For i = 1 To Len(raw)
        c = Mid(raw, i, 1)
        If (c >= "a" And c <= "z") Or (c >= "0" And c <= "9") Then s = s & c
    Next
    ' Guid is 32 hex digits wrapped in "{...}"; everything past the closing brace
    ' is NUL padding plus stray bytes, so keep the first 32 alphanumerics only.
    If Len(s) > 32 Then s = Left(s, 32)
    If Len(s) < 20 Then
        Randomize
        pool = "abcdefghijklmnopqrstuvwxyz0123456789"
        s = ""
        For i = 1 To 40
            s = s & Mid(pool, Int(Rnd() * 36) + 1, 1)
        Next
        s = s & CStr(CLng(Timer * 1000))
    End If
    R_NewToken = s
End Function

' Rewrite the session file: keep unexpired rows, drop dropTok, append tok when
' tok is not empty. Expired rows disappear here, so the file stays small.
Sub R_SessWrite(tok, expUnix, dropTok)
    Dim raw, lines, i, parts, out
    Application.Lock
    out = ""
    raw = R_ReadText(R_SessPath())
    If Len(raw) > 0 Then
        lines = Split(Replace(raw, vbCrLf, vbLf), vbLf)
        For i = 0 To UBound(lines)
            parts = Split(Trim(lines(i)), "|")
            If UBound(parts) >= 1 Then
                If IsNumeric(parts(1)) Then
                    If CLng(parts(1)) > C_Unix() Then
                        If Len(dropTok) = 0 Then
                            out = out & parts(0) & "|" & parts(1) & vbLf
                        ElseIf parts(0) <> dropTok Then
                            out = out & parts(0) & "|" & parts(1) & vbLf
                        End If
                    End If
                End If
            End If
        Next
    End If
    If Len(tok) > 0 Then out = out & tok & "|" & expUnix & vbLf
    R_WriteText R_SessPath(), out
    Application.Unlock
End Sub

Function R_SessionValid(tok)
    Dim raw, lines, i, parts
    R_SessionValid = False
    If Len(tok) < 16 Then Exit Function
    raw = R_ReadText(R_SessPath())
    If Len(raw) = 0 Then Exit Function
    lines = Split(Replace(raw, vbCrLf, vbLf), vbLf)
    For i = 0 To UBound(lines)
        parts = Split(Trim(lines(i)), "|")
        If UBound(parts) >= 1 Then
            If parts(0) = tok And IsNumeric(parts(1)) Then
                If CLng(parts(1)) > C_Unix() Then
                    R_SessionValid = True
                    Exit Function
                End If
            End If
        End If
    Next
End Function

' Wrong-passphrase counter for one IP: "ip|count|firstUnix".
Function R_FailBlocked(ip)
    Dim parts
    R_FailBlocked = False
    If Len(ip) = 0 Then Exit Function
    parts = Split(R_ReadText(R_FailPath()), "|")
    If UBound(parts) < 2 Then Exit Function
    If parts(0) <> ip Then Exit Function
    If Not IsNumeric(parts(1)) Or Not IsNumeric(parts(2)) Then Exit Function
    If C_Unix() - CLng(parts(2)) > R_FAIL_WIN Then Exit Function
    If CLng(parts(1)) >= R_FAIL_MAX Then R_FailBlocked = True
End Function

Sub R_FailTouch(ip, reset)
    Dim parts, cnt, first, nowU
    If Len(ip) = 0 Then Exit Sub
    nowU = C_Unix()
    Application.Lock
    If reset Then
        R_WriteText R_FailPath(), ""
        Application.Unlock
        Exit Sub
    End If
    cnt = 1
    first = nowU
    parts = Split(R_ReadText(R_FailPath()), "|")
    If UBound(parts) >= 2 Then
        If parts(0) = ip And IsNumeric(parts(1)) And IsNumeric(parts(2)) Then
            If nowU - CLng(parts(2)) <= R_FAIL_WIN Then
                cnt = CLng(parts(1)) + 1
                first = CLng(parts(2))
            End If
        End If
    End If
    R_WriteText R_FailPath(), ip & "|" & cnt & "|" & first
    Application.Unlock
End Sub

' Secure is added only over HTTPS: a Secure cookie is dropped by the browser on
' plain http, which would break the local http://localhost:8080 login.
Sub R_SetCookie(tok)
    Dim sec
    sec = ""
    If LCase("" & Request.ServerVariables("HTTPS")) = "on" Then sec = "; Secure"
    Response.AddHeader "Set-Cookie", "c_rev=" & tok & "; Path=/; Max-Age=" & R_SESS_TTL & "; HttpOnly; SameSite=Strict" & sec
End Sub

Sub R_ClearCookie()
    Dim sec
    sec = ""
    If LCase("" & Request.ServerVariables("HTTPS")) = "on" Then sec = "; Secure"
    Response.AddHeader "Set-Cookie", "c_rev=; Path=/; Max-Age=0; HttpOnly; SameSite=Strict" & sec
End Sub

Sub R_Go(target)
    Response.Status = "302 Found"
    Response.AddHeader "Location", target
    Response.End
End Sub

x_key = R_Cfg("admin", "reviewKey")
x_ip = "" & Request.ServerVariables("REMOTE_ADDR")
x_tok = Trim("" & Request.Cookies("c_rev"))
x_authed = False
If Len(x_tok) > 0 Then x_authed = R_SessionValid(x_tok)

' REQUEST_METHOD must be read before BinaryRead: afterwards IIS stops serving
' the other Request collections for this request. The body is parsed by
' C_PostRaw / C_PostVal, not Request.Form, or a Chinese reply would arrive
' mangled.
x_method = "" & Request.ServerVariables("REQUEST_METHOD")
x_act = ""
x_err = ""
If x_method = "POST" Then
    x_raw = C_PostRaw()
    x_act = Trim(C_PostVal(x_raw, "a"))
    If x_act = "" Then
        x_given = Trim(C_PostVal(x_raw, "k"))
        If R_FailBlocked(x_ip) Then
            x_err = "lock"
        ElseIf Len(x_key) > 0 And StrComp(x_given, x_key, vbBinaryCompare) = 0 Then
            x_tok = R_NewToken()
            R_SessWrite x_tok, C_Unix() + R_SESS_TTL, ""
            R_FailTouch x_ip, True
            R_SetCookie x_tok
            R_Go "review.asp"
        Else
            R_FailTouch x_ip, False
            x_err = "1"
        End If
    ElseIf x_act = "logout" Then
        R_SessWrite "", 0, Trim("" & Request.Cookies("c_rev"))
        R_ClearCookie
        R_Go "review.asp"
    ElseIf x_act = "ok" Or x_act = "del" Or x_act = "reply" Then
        If Not x_authed Then R_Go "review.asp"
        x_f = Trim(C_PostVal(x_raw, "f"))
        x_i = Trim(C_PostVal(x_raw, "i"))
        x_p = (Trim(C_PostVal(x_raw, "p")) = "1")
        If x_act = "ok" Then
            If C_PendingMove(x_f, x_i, True) Then R_Go "review.asp?done=ok" Else R_Go "review.asp?done=fail"
        ElseIf x_act = "del" Then
            If x_p Then
                If C_PendingMove(x_f, x_i, False) Then R_Go "review.asp?done=del" Else R_Go "review.asp?done=fail"
            Else
                If C_DropRecord(x_f, x_i) Then R_Go "review.asp?done=del" Else R_Go "review.asp?done=fail"
            End If
        Else
            x_t = C_PostVal(x_raw, "t")
            If C_SetReply(x_f, x_i, x_t, x_p) Then R_Go "review.asp?done=reply" Else R_Go "review.asp?done=fail"
        End If
    End If
End If

x_cmode = LCase("" & Request.Cookies("cmode"))
If x_cmode <> "dark" Then x_cmode = "light"
x_done = Trim("" & Request.QueryString("done"))
If InStr("|ok|del|reply|fail|", "|" & x_done & "|") = 0 Then x_done = ""

x_list = ""
x_total = 0
x_pub = ""
x_pubTotal = 0
If x_authed Then
    x_list = C_ReviewListHtml(C_PendingDir(), True, x_total)
    x_pub = C_ReviewListHtml(C_Dir(), False, x_pubTotal)
End If
%>
<!DOCTYPE html>
<html lang="zh-CN" color-mode="<%= x_cmode %>">
<head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <meta name="robots" content="noindex, nofollow" />
    <title><%= hEsc(uiGet("rvTitle")) %></title>
    <link rel="stylesheet" href="../css/index.css" />
    <link rel="stylesheet" href="../css/static.css" />
</head>
<body class="rv-page">
<div class="rv-wrap">
    <div class="rv-head">
        <h1><%= hEsc(uiGet("rvTitle")) %></h1>
        <% If x_authed Then %>
        <form method="post" action="review.asp" class="rv-logout"><input type="hidden" name="a" value="logout" /><button type="submit" class="rv-btn rv-plain"><%= hEsc(uiGet("rvLogout")) %></button></form>
        <% End If %>
    </div>

    <% If Not x_authed Then %>
    <form class="rv-login" method="post" action="review.asp">
        <label for="rv-k"><%= hEsc(uiGet("rvEnter")) %></label>
        <input id="rv-k" class="rv-input" type="password" name="k" autocomplete="current-password" required="required" autofocus="autofocus" />
        <button type="submit" class="rv-btn rv-ok"><%= hEsc(uiGet("rvLogin")) %></button>
        <% If x_err = "lock" Then %><p class="rv-warn"><%= hEsc(uiGet("rvLock")) %></p><% ElseIf x_err <> "" Then %><p class="rv-warn"><%= hEsc(uiGet("rvWrong")) %></p><% End If %>
    </form>
    <% Else %>
    <% If x_done = "ok" Then %><p class="rv-flash rv-flash-ok"><%= hEsc(uiGet("rvDoneOk")) %></p><% End If %>
    <% If x_done = "del" Then %><p class="rv-flash rv-flash-ok"><%= hEsc(uiGet("rvDoneDel")) %></p><% End If %>
    <% If x_done = "reply" Then %><p class="rv-flash rv-flash-ok"><%= hEsc(uiGet("rvDoneReply")) %></p><% End If %>
    <% If x_done = "fail" Then %><p class="rv-flash rv-flash-bad"><%= hEsc(uiGet("rvDoneFail")) %></p><% End If %>

    <h2 class="rv-sect"><%= uiFmt("rvSectPending", Array("{n}", CStr(x_total))) %></h2>
    <% If x_list = "" Then %>
    <p class="rv-none"><%= hEsc(uiGet("rvNone")) %></p>
    <% Else %>
    <%= x_list %>
    <% End If %>

    <% If x_pubTotal > 0 Then %>
    <h2 class="rv-sect"><%= uiFmt("rvSectPub", Array("{n}", CStr(x_pubTotal))) %></h2>
    <%= x_pub %>
    <% End If %>

    <p class="rv-note"><%= hEsc(uiGet("rvNote")) %></p>
    <% End If %>
</div>
</body>
</html>