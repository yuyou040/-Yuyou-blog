<!-- #include file="inc/data.asp" -->
<% ' ============================================================================
' _prewarm.asp - app-start loader for the prebuilt data cache.
'
'   Invoked by global.asa Application_OnStart via Server.Execute (no client).
'   scripts/build-cache.vbs performs the full content build; this file only
'   loads inc/site-cache.dat into Application when empty or when its file stamp
'   changes. ASP requests never rebuild from content files.
'
'   Pure ASCII. Root path comes from Server.MapPath("/"): the Request object
'   does not exist in Application_OnStart, and Server.MapPath("") raises on
'   this Chinese/spaced path while the "/" form works in both contexts.
'
'   On Error Resume Next: an app-start failure must never crash the pool.
'   The next page request performs the same load and reports any cache error.
' ============================================================================
Dim x_root, x_stamp, x_payload, x_check, x_needLoad
On Error Resume Next
x_root = D_Str(Server.MapPath("/"))
x_needLoad = False
If Len(x_root) > 0 Then
    If Right(x_root, 1) <> "\" Then x_root = x_root & "\"
End If
If Len(x_root) > 0 Then
    x_stamp = D_CacheFileStamp(x_root)
    If Err.Number = 0 Then
        x_payload = D_Str(Application("B_Payload"))
        x_needLoad = (Len(x_payload) = 0)
        If (Not x_needLoad) Then
            If D_Str(Application("B_CacheStamp")) <> x_stamp Then x_needLoad = True
        End If
    End If
    If Err.Number = 0 And x_needLoad Then
        x_payload = D_ReadFile(D_CacheFilePath(x_root))
    End If
    If Err.Number = 0 Then
        Set x_check = D_CacheDeSer(x_payload)
    End If
    If Err.Number = 0 And x_needLoad Then
        Application("B_Payload") = x_payload
        Application("B_CacheStamp") = x_stamp
    End If
End If
Err.Clear
%>
