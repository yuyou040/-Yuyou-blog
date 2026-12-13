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
' Auth: a POST of the passphrase sets a 7-day HttpOnly cookie holding a short
' hash of it, never the passphrase itself. Approve/delete are POST too, so a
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

' Short non-reversible digest of the passphrase, used as the cookie value.
Function R_Token(s)
    Dim i, h, c
    h = 7
    For i = 1 To Len(s)
        c = Asc(Mid(s, i, 1))
        h = (h * 31 + c) Mod 1000003
    Next
    R_Token = CStr(h) & "-" & CStr(Len(s))
End Function

Sub R_Go(target)
    Response.Status = "302 Found"
    Response.AddHeader "Location", target
    Response.End
End Sub

x_key = R_Cfg("admin", "reviewKey")
x_tok = ""
If Len(x_key) > 0 Then x_tok = R_Token(x_key)
x_authed = False
If Len(x_tok) > 0 Then
    If ("" & Request.Cookies("c_rev")) = x_tok Then x_authed = True
End If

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
        If Len(x_key) > 0 And x_given = x_key Then
            ' Hand-written Set-Cookie: the Response.Cookies collection URL-encodes
            ' both the name and the value (c_rev arrives as c%5Frev), which then
            ' cannot be read back by Request.Cookies("c_rev").
            Response.AddHeader "Set-Cookie", "c_rev=" & x_tok & "; Path=/; Max-Age=604800; HttpOnly; SameSite=Lax"
            R_Go "review.asp"
        End If
        x_err = "1"
    ElseIf x_act = "logout" Then
        Response.AddHeader "Set-Cookie", "c_rev=; Path=/; Max-Age=0; HttpOnly; SameSite=Lax"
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
        <% If x_err <> "" Then %><p class="rv-warn"><%= hEsc(uiGet("rvWrong")) %></p><% End If %>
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