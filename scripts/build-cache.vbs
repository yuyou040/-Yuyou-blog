Option Explicit

Dim x_fso, x_root, x_webRoot, x_dataPath, x_source, x_start, x_finish
Dim x_sig, x_cfg, x_posts, x_moments, x_data, x_payload, x_check
Dim x_target, x_temp, x_verify, x_oldStamp, x_oldPayload, x_newStamp

On Error Resume Next

Set x_fso = CreateObject("Scripting.FileSystemObject")
B_Check "create filesystem object"
x_root = x_fso.GetParentFolderName(x_fso.GetParentFolderName(WScript.ScriptFullName))
x_webRoot = x_fso.BuildPath(x_root, "public")
x_dataPath = x_fso.BuildPath(x_webRoot, "inc\data.asp")

x_source = B_ReadUtf8(x_dataPath)
B_Check "read data layer"
x_start = InStr(x_source, "<%")
x_finish = InStrRev(x_source, "%>")
If x_start < 1 Or x_finish <= x_start + 1 Then
    Err.Raise vbObjectError + 800, "build-cache", "data.asp scriptlet tags not found"
End If
B_Check "locate data layer scriptlet"
x_source = Mid(x_source, x_start + 2, x_finish - x_start - 2)
ExecuteGlobal x_source
B_Check "load data layer"

x_sig = D_ContentSignature(x_webRoot)
B_Check "compute content signature"
Set x_cfg = D_LoadConfig(x_webRoot)
B_Check "load config"
x_posts = D_LoadPosts(x_webRoot, "content\posts", D_Str(x_cfg.Item("site").Item("uncategorized")))
B_Check "load posts"
x_moments = D_LoadMoments(x_webRoot, "content\moments")
B_Check "load moments"
Set x_data = D_BuildSiteData(x_posts, Split(D_Str(x_cfg.Item("site").Item("categoryOrder")), "|"), CLng(CDbl(D_Str(x_cfg.Item("site").Item("recentCount")))))
B_Check "build site data"
x_payload = D_CacheSerialize(x_sig, x_cfg, x_posts, x_moments, x_data)
B_Check "serialize cache"
Set x_check = D_CacheDeSer(x_payload)
B_Check "verify serialized cache"

x_target = D_CacheFilePath(x_webRoot)
x_temp = x_target & ".tmp"
B_WriteUtf8 x_temp, x_payload
B_Check "write temporary cache"
x_verify = D_ReadFile(x_temp)
B_Check "read temporary cache"
If x_verify <> x_payload Then
    Err.Raise vbObjectError + 801, "build-cache", "cache text changed during UTF-8 round-trip"
End If
B_Check "verify UTF-8 round-trip"
Set x_check = D_CacheDeSer(x_verify)
B_Check "verify temporary cache"
x_oldStamp = ""
x_oldPayload = ""
If x_fso.FileExists(x_target) Then
    If x_fso.GetFile(x_target).Size > 0 Then
        x_oldStamp = D_CacheFileStamp(x_webRoot)
        x_oldPayload = D_ReadFile(x_target)
    End If
End If
B_Check "read previous cache"
x_fso.CopyFile x_temp, x_target, True
B_Check "replace cache file"
If x_verify <> x_oldPayload Then
    x_newStamp = D_CacheFileStamp(x_webRoot)
    B_Check "read new cache stamp"
    If x_newStamp = x_oldStamp Then
        WScript.Sleep 1100
        B_WriteUtf8 x_temp, x_payload
        B_Check "refresh temporary cache stamp"
        x_fso.CopyFile x_temp, x_target, True
        B_Check "refresh cache stamp"
        x_newStamp = D_CacheFileStamp(x_webRoot)
        B_Check "verify refreshed cache stamp"
    End If
    If x_newStamp = x_oldStamp Then
        Err.Raise vbObjectError + 802, "build-cache", "cache stamp did not change; run the builder again"
    End If
    B_Check "advance cache stamp"
End If
If x_fso.FileExists(x_temp) Then x_fso.DeleteFile x_temp, True
Err.Clear

WScript.Echo "Cache built: " & x_target
WScript.Echo "Payload chars: " & CStr(Len(x_payload))
WScript.Quit 0

Sub B_Check(context)
    Dim message
    If Err.Number <> 0 Then
        message = context & ": " & Err.Description & " (0x" & Hex(Err.Number) & ")"
        Err.Clear
        WScript.Echo "Build failed - " & message
        WScript.Quit 1
    End If
End Sub

Function B_ReadUtf8(path)
    Dim stm
    Set stm = CreateObject("ADODB.Stream")
    stm.Type = 2
    stm.Charset = "utf-8"
    stm.Open
    stm.LoadFromFile path
    B_ReadUtf8 = stm.ReadText
    stm.Close
    Set stm = Nothing
End Function

Sub B_WriteUtf8(path, text)
    Dim stm
    Set stm = CreateObject("ADODB.Stream")
    stm.Type = 2
    stm.Charset = "utf-8"
    stm.Open
    stm.WriteText text
    stm.SaveToFile path, 2
    stm.Close
    Set stm = Nothing
End Sub
