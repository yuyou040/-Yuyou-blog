<!-- #include file="inc/data.asp" -->
<% ' ============================================================================
' _prewarm.asp - app-pool-start pre-warm worker.
'
'   Invoked by global.asa Application_OnStart via Server.Execute (no client),
'   and harmless if hit directly (idempotent: only rebuilds when the payload
'   is missing or its content signature is stale - exactly the check
'   inc/common.asp performs per request). It builds the B_Payload cache the
'   same way common.asp does, so the ~0.5-1s data load happens here instead of
'   inline in the page. NOTE: Application_OnStart fires on the first request
'   after an app start (not at pool start), so without IIS Application
'   Initialization the first request still waits for this build.
'
'   Pure ASCII. Root path comes from Server.MapPath("/"): the Request object
'   does not exist in Application_OnStart, and Server.MapPath("") raises on
'   this Chinese/spaced path while the "/" form works in both contexts.
'
'   On Error Resume Next: a pool-start failure must never crash the pool.
'   The payload is stored only if the WHOLE chain succeeded; otherwise the
'   next request rebuilds loudly in common.asp.
' ============================================================================
Dim x_root, x_cfg, x_posts, x_moments, x_data, x_sig, x_payload, x_needBuild
On Error Resume Next
x_root = D_Str(Server.MapPath("/"))
If Len(x_root) > 0 Then
    If Right(x_root, 1) <> "\" Then x_root = x_root & "\"
End If
If Len(x_root) > 0 Then
    x_sig = D_ContentSignature(x_root)
    x_payload = D_Str(Application("B_Payload"))
    ' NOTE: VBScript "Or"/"And" do NOT short-circuit, so D_CachePayloadSig
    ' must only run on a non-empty payload (it would raise on an empty one).
    x_needBuild = (Len(x_payload) = 0)
    If (Not x_needBuild) Then
        If D_CachePayloadSig(x_payload) <> x_sig Then x_needBuild = True
    End If
    If x_needBuild Then
        Set x_cfg = D_LoadConfig(x_root)
        If Err.Number <> 0 Then
            Err.Clear
            x_needBuild = False
        End If
    End If
    If x_needBuild Then
        x_posts = D_LoadPosts(x_root, "content\posts", D_Str(x_cfg.Item("site").Item("uncategorized")))
        If Err.Number <> 0 Then
            Err.Clear
            x_needBuild = False
        End If
    End If
    If x_needBuild Then
        x_moments = D_LoadMoments(x_root, "content\moments")
        If Err.Number <> 0 Then
            Err.Clear
            x_needBuild = False
        End If
    End If
    If x_needBuild Then
        Set x_data = D_BuildSiteData(x_posts, Split(D_Str(x_cfg.Item("site").Item("categoryOrder")), "|"), CLng(CDbl(D_Str(x_cfg.Item("site").Item("recentCount")))))
        If Err.Number <> 0 Then
            Err.Clear
            x_needBuild = False
        End If
    End If
    If x_needBuild Then
        Application("B_Payload") = D_CacheSerialize(x_sig, x_cfg, x_posts, x_moments, x_data)
    End If
End If
%>
