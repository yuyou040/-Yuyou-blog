<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/comments.asp" -->
<%
' ============================================================================
' comment.asp - receives the POST, validates, appends, then 302 back to the
' post (PRG pattern, so a browser refresh never resubmits the comment).
' All user-visible strings live in config.ini [ui]; this page only emits
' a Location header.
' ============================================================================
Dim x_raw, x_slug, x_nick, x_site, x_body, x_mail, x_hp, x_ts, x_err, x_ip, x_delta, x_back, x_method

' /comment.asp only answers POST; a plain visit goes home.
x_method = "" & Request.ServerVariables("REQUEST_METHOD")
If x_method <> "POST" Then
    Response.Status = "302 Found"
    Response.AddHeader "Location", g_Pub
    Response.End
End If

' Read the client IP BEFORE the raw body: after Request.BinaryRead the other
' Request collections (including ServerVariables) are no longer served by IIS.
' "" & value is used instead of D_Str(): a plain concat turns Empty into an
' empty string without any type juggling (D_Str drops the ::1 loopback value).
x_ip = "" & Request.ServerVariables("HTTP_X_FORWARDED_FOR")
If InStr(x_ip, ",") > 0 Then x_ip = Trim(Left(x_ip, InStr(x_ip, ",") - 1))
If Len(x_ip) = 0 Then x_ip = "" & Request.ServerVariables("REMOTE_ADDR")

x_raw = C_PostRaw()
x_slug = Trim(C_PostVal(x_raw, "f"))
x_nick = Trim(C_PostVal(x_raw, "nick"))
x_site = Trim(C_PostVal(x_raw, "site"))
x_body = Trim(C_PostVal(x_raw, "body"))
x_mail = Trim(C_PostVal(x_raw, "mail"))
x_hp = Trim(C_PostVal(x_raw, "hp"))
x_ts = Trim(C_PostVal(x_raw, "ts"))
x_err = ""

If Len(x_hp) > 0 Then x_err = "bot"
If x_err = "" And C_BadSlug(x_slug) Then x_err = "bot"
If x_err = "" Then
    If Len(x_nick) = 0 Or Len(x_nick) > C_NICK_MAX Then x_err = "empty"
    If Len(x_body) < C_BODY_MIN Or Len(x_body) > C_BODY_MAX Then x_err = "len"
    If Len(x_site) > C_SITE_MAX Then x_err = "len"
End If
If x_err = "" And Not C_MailOk(x_mail) Then x_err = "mail"

' Reject form posts that arrive instantly or from a stale page (bot heuristic).
If x_err = "" Then
    If Not IsNumeric(x_ts) Or Len(x_ts) > 12 Then
        x_err = "bot"
    Else
        x_delta = CDbl(C_Unix()) - CDbl(x_ts)
        If x_delta < 3 Or x_delta > 7200 Then x_err = "bot"
    End If
End If

If x_err = "" And C_RateBlocked(x_ip) Then x_err = "fast"
If x_err = "" Then
    If Not C_Add(x_slug, x_nick, x_site, x_body, x_mail) Then x_err = "full"
End If
If x_err = "" Then C_RateTouch(x_ip)

x_back = g_Pub & "post.asp?f=" & Server.URLEncode(x_slug)
If x_err <> "" Then
    x_back = x_back & "&cerr=" & x_err
Else
    x_back = x_back & "&cok=1"
End If
x_back = x_back & "#comments"

Response.Status = "302 Found"
Response.AddHeader "Location", x_back
Response.End
%>