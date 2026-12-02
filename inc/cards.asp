<% ' ============================================================================
' inc/cards.asp - Repeated HTML render + list/filter helpers (Classic ASP).
'
'   Pure ASCII (Chinese comes from config.ini [ui] via uiGet and from the
'   post data at runtime). This file defines Functions ONLY (no top-level
'   executable code), so it is safe to include immediately after
'   inc/common.asp and before any page body. All loop/Dim logic lives inside
'   the functions; they read the g_* globals set by inc/common.asp.
'
'   Array-returning helpers (MatchPosts / IndexSlice return dicts to stay
'   clear of VBScript's "cannot return an array via Set" quirk; the array is
'   carried inside the dict and is array-free at the call boundary).
'   - NOTE: single scriptlet (one open tag above, close tag at end)
'     so splicing this file into a page defines every render/filter function.
' ============================================================================

' --- a single post card ------------------------------------------------------
Function CardHtml(p)
    Dim q, s
    q = Chr(34)
    s = "                <div class=" & q & "center" & q & ">" & vbCrLf
    s = s & "                    <img src=" & q & hEsc(coverUrl(D_Str(p.Item("cover")))) & q & " loading=" & q & "lazy" & q & " />" & vbCrLf
    s = s & "                    <h4><a href=" & q & hEsc(postUrl(p)) & q & ">" & hEsc(D_Str(p.Item("title"))) & "</a></h4>" & vbCrLf
    s = s & "                    <p>" & hEsc(D_Str(p.Item("brief"))) & "</p>" & vbCrLf
    s = s & "                    <div class=" & q & "xiaobiao" & q & ">" & vbCrLf
    s = s & "                        " & uiGet("dateLabel") & "<span>" & hEsc(D_Str(p.Item("dateText"))) & "</span>&nbsp; "
    s = s & uiGet("tagLabel") & TagLinksHtml(p)
    s = s & vbCrLf
    s = s & "                        <a class=" & q & "jixuyuedu" & q & " href=" & q & hEsc(postUrl(p)) & q & ">" & uiGet("readMore") & "</a>" & vbCrLf
    s = s & "                    </div>" & vbCrLf
    s = s & "                </div>"
    CardHtml = s
End Function

' --- tag links for a post (card + article meta) -----------------------------
Function TagLinksHtml(p)
    Dim q, s, tags, j
    q = Chr(34)
    s = ""
    tags = p.Item("tags")
    For j = 0 To UBound(tags)
        If j > 0 Then s = s & " "
        s = s & "<a class=" & q & "cardtag" & q & " href=" & q & hEsc(tagUrl(D_Str(tags(j)))) & q & ">" & hEsc(D_Str(tags(j))) & "</a>"
    Next
    TagLinksHtml = s
End Function

' --- a list of post cards ----------------------------------------------------
Function CardListHtml(parr)
    Dim i, s
    s = "            <div class=" & Chr(34) & "zuiclasss" & Chr(34) & ">" & vbCrLf
    For i = 0 To UBound(parr)
        s = s & vbCrLf & CardHtml(parr(i))
    Next
    s = s & vbCrLf & "            </div>"
    CardListHtml = s
End Function

' --- one archive row ---------------------------------------------------------
Function ArchiveItemHtml(p)
    Dim q, s
    q = Chr(34)
    s = "                    <div class=" & q & "guidangboxlist" & q & ">" & vbCrLf
    s = s & "                        <ul>" & vbCrLf
    s = s & "                            <li>" & vbCrLf
    s = s & "                                <p class=" & q & "gdtime" & q & ">" & hEsc(D_Str(p.Item("dateText"))) & "</p>" & vbCrLf
    s = s & "                                <p class=" & q & "gdtitle" & q & "><a href=" & q & hEsc(postUrl(p)) & q & ">" & hEsc(D_Str(p.Item("title"))) & "</a></p>" & vbCrLf
    s = s & "                                <img src=" & q & hEsc(coverUrl(D_Str(p.Item("cover")))) & q & ">" & vbCrLf
    s = s & "                            </li>" & vbCrLf
    s = s & "                        </ul>" & vbCrLf
    s = s & "                    </div>"
    ArchiveItemHtml = s
End Function

' --- all archive rows --------------------------------------------------------
Function ArchiveItemsHtml(parr)
    Dim i, s
    s = ""
    For i = 0 To UBound(parr)
        s = s & vbCrLf & ArchiveItemHtml(parr(i))
    Next
    ArchiveItemsHtml = s
End Function

' --- pagination (index pages) ------------------------------------------------
Function PaginationHtml(total, perPage, page)
    Dim q, s, totalPages, i
    q = Chr(34)
    If total < 1 Then PaginationHtml = "" : Exit Function
    totalPages = (total + perPage - 1) \ perPage
    If page < 1 Then page = 1
    If page > totalPages Then page = totalPages
    s = "            <div id=" & q & "fenye" & q & " style=" & q & "text-align: center;" & q & ">" & vbCrLf
    s = s & "                <div class=" & q & "bootstrap-iso" & q & ">" & vbCrLf
    s = s & "                    <div class=" & q & "pagination" & q & " id=" & q & "pagination1" & q & ">" & vbCrLf
    s = s & "                        <li class=" & q & "first" & q & "><a href=" & q & hEsc(homeUrl()) & q & ">" & uiGet("pageFirst") & "</a></li>" & vbCrLf
    If page > 1 Then
        s = s & "                        <li class=" & q & "prev" & q & "><a href=" & q & hEsc(indexUrl(page - 1)) & q & ">" & uiGet("pagePrev") & "</a></li>" & vbCrLf
    End If
    For i = 1 To totalPages
        If i = page Then
            s = s & "                        <li class=" & q & "page active" & q & "><a href=" & q & hEsc(indexUrl(i)) & q & ">" & i & "</a></li>" & vbCrLf
        Else
            s = s & "                        <li class=" & q & "page" & q & "><a href=" & q & hEsc(indexUrl(i)) & q & ">" & i & "</a></li>" & vbCrLf
        End If
    Next
    If page < totalPages Then
        s = s & "                        <li class=" & q & "next" & q & "><a href=" & q & hEsc(indexUrl(page + 1)) & q & ">" & uiGet("pageNext") & "</a></li>" & vbCrLf
    End If
    s = s & "                        <li class=" & q & "last" & q & "><a href=" & q & hEsc(indexUrl(totalPages)) & q & ">" & uiGet("pageLast") & "</a></li>" & vbCrLf
    s = s & "                    </div>" & vbCrLf
    s = s & "                </div>" & vbCrLf
    s = s & "            </div>"
    PaginationHtml = s
End Function

' --- left sidebar ------------------------------------------------------------
Function LeftBarHtml()
    Dim q, s, st, cats, tags, i, maxTags, shown
    q = Chr(34)
    Set st = g_Data.Item("stats")
    s = "            <div class=" & q & "left_bar_h" & q & ">" & vbCrLf
    s = s & "    <img src=" & q & hEsc(coverUrl(D_Str(g_Site.Item("avatar")))) & q & " />" & vbCrLf
    s = s & "    <p>" & hEsc(D_Str(g_Site.Item("author"))) & "</p>" & vbCrLf
    s = s & "    <p>" & hEsc(D_Str(g_Site.Item("subtitle"))) & "</p>" & vbCrLf
    s = s & "    <ul>" & vbCrLf
    s = s & "        <li>" & st.Item("articleCount") & "</li>" & vbCrLf
    s = s & "        <li>" & st.Item("categoryCount") & "</li>" & vbCrLf
    s = s & "        <li>" & st.Item("tagCount") & "</li>" & vbCrLf
    s = s & "        <li>" & st.Item("wordCountWan") & "</li>" & vbCrLf
    s = s & "        <li>" & uiGet("statArticles") & "</li>" & vbCrLf
    s = s & "        <li>" & uiGet("statCats") & "</li>" & vbCrLf
    s = s & "        <li>" & uiGet("statTags") & "</li>" & vbCrLf
    s = s & "        <li>" & uiGet("statWords") & "</li>" & vbCrLf
    s = s & "    </ul>" & vbCrLf
    s = s & "</div>" & vbCrLf
    s = s & "<div class=" & q & "left_bar_c" & q & ">" & vbCrLf
    s = s & "    <p>" & uiGet("catSection") & "</p>" & vbCrLf
    s = s & "    <div style=" & q & "width: 90%;" & q & ">" & vbCrLf
    s = s & "        <ul id=" & q & "qwe" & q & ">" & vbCrLf
    cats = g_Data.Item("categories")
    For i = 0 To UBound(cats)
        s = s & "            <li><a href=" & q & hEsc(catUrl(D_Str(cats(i).Item("name")))) & q & ">" & hEsc(D_Str(cats(i).Item("name"))) & "</a></li>" & vbCrLf
    Next
    s = s & "        </ul>" & vbCrLf
    s = s & "        <ul id=" & q & "asd" & q & ">" & vbCrLf
    For i = 0 To UBound(cats)
        s = s & "            <li>" & cats(i).Item("count") & "</li>" & vbCrLf
    Next
    s = s & "        </ul>" & vbCrLf
    s = s & "    </div>" & vbCrLf
    s = s & "</div>" & vbCrLf
    s = s & "<div class=" & q & "left_bar_f" & q & ">" & vbCrLf
    s = s & "    <p>" & uiGet("tagSection") & "</p>" & vbCrLf
    s = s & "    <ul>" & vbCrLf
    tags = g_Data.Item("tags")
    ' sidebar tag list: show the top 15 (tags are already sorted count desc);
    ' the full cloud lives on tags.asp
    maxTags = 15
    shown = UBound(tags) + 1
    If shown > maxTags Then shown = maxTags
    For i = 0 To shown - 1
        s = s & "        <li><a href=" & q & hEsc(tagUrl(D_Str(tags(i).Item("name")))) & q & ">" & hEsc(D_Str(tags(i).Item("name"))) & "</a></li>" & vbCrLf
    Next
    s = s & "    </ul>" & vbCrLf
    s = s & "</div>"
    LeftBarHtml = s
End Function

' --- right sidebar -----------------------------------------------------------
Function RightBarHtml()
    Dim q, s, recent, years, i
    q = Chr(34)
    s = "            <div class=" & q & "right_bar_h" & q & ">" & vbCrLf
    s = s & "    <span>&nbsp;&nbsp;" & uiGet("recentTitle") & "</span>" & vbCrLf
    s = s & "    <br />" & vbCrLf
    s = s & "    <div id=" & q & "rightbarh" & q & ">" & vbCrLf
    recent = g_Data.Item("recent")
    For i = 0 To UBound(recent)
        s = s & "        <div class=" & q & "zuijin" & q & ">" & vbCrLf
        s = s & "            <p class=" & q & "create_date" & q & " style=" & q & "margin-bottom:10px;" & q & ">" & hEsc(D_Str(recent(i).Item("dateText"))) & "</p>" & vbCrLf
        s = s & "            <p><a href=" & q & hEsc(postUrl(recent(i))) & q & ">" & hEsc(D_Str(recent(i).Item("title"))) & "</a></p>" & vbCrLf
        s = s & "            <hr />" & vbCrLf
        s = s & "        </div>" & vbCrLf
    Next
    s = s & "    </div>" & vbCrLf
    s = s & "</div>" & vbCrLf
    s = s & "<div class=" & q & "right_bar_c" & q & ">" & vbCrLf
    s = s & "    <p>" & uiGet("yearSection") & "</p>" & vbCrLf
    s = s & "    <div style=" & q & "width: 90%;" & q & ">" & vbCrLf
    s = s & "        <div>" & vbCrLf
    s = s & "            <ul id=" & q & "mnb" & q & ">" & vbCrLf
    years = g_Data.Item("years")
    For i = 0 To UBound(years)
        s = s & "                <li><a href=" & q & hEsc(archiveUrl(D_Str(years(i).Item("year")))) & q & ">" & hEsc(D_Str(years(i).Item("year"))) & "</a></li>" & vbCrLf
    Next
    s = s & "            </ul>" & vbCrLf
    s = s & "        </div>" & vbCrLf
    s = s & "        <div style=" & q & "display: flex;justify-content: end;" & q & ">" & vbCrLf
    s = s & "            <ul id=" & q & "zxc" & q & ">" & vbCrLf
    For i = 0 To UBound(years)
        s = s & "                <li>" & years(i).Item("count") & "</li>" & vbCrLf
    Next
    s = s & "            </ul>" & vbCrLf
    s = s & "        </div>" & vbCrLf
    s = s & "    </div>" & vbCrLf
    s = s & "</div>"
    RightBarHtml = s
End Function

' --- tag cloud ---------------------------------------------------------------
Function TagCloudHtml()
    Dim q, s, tags, i
    q = Chr(34)
    s = "            <div id=" & q & "tags" & q & ">" & vbCrLf
    tags = g_Data.Item("tags")
    For i = 0 To UBound(tags)
        s = s & "                <p data-count=" & q & tags(i).Item("count") & q & "><a href=" & q & hEsc(tagUrl(D_Str(tags(i).Item("name")))) & q & ">" & hEsc(D_Str(tags(i).Item("name"))) & "</a></p>" & vbCrLf
    Next
    s = s & "            </div>"
    TagCloudHtml = s
End Function

' --- tags page tail (inline style + random-class script) ---------------------
Function TagsTailHtml()
    Dim nl, s
    nl = vbCrLf
    s = "    <style type=" & Chr(34) & "text/css" & Chr(34) & ">" & nl
    s = s & "        #center_bar #tags p {" & nl
    s = s & "            padding: 0 20px 0 20px;" & nl
    s = s & "            margin: 0 auto;" & nl
    s = s & "            display: inline !important;" & nl
    s = s & "            text-align: center;" & nl
    s = s & "            line-height: 60px;" & nl
    s = s & "        }" & nl
    s = s & "        #tags p {" & nl
    s = s & "            height: 26px;" & nl
    s = s & "            line-height: 26px;" & nl
    s = s & "            padding-right: 6px;" & nl
    s = s & "        }" & nl
    s = s & "        #tags p a { color: inherit; }" & nl
    s = s & "        /* palette: --tag1..--tag6 come from index.css color-mode blocks */" & nl
    s = s & "        #tags .tags0 {}" & nl
    s = s & "        #tags .tags1 { color: var(--tag1); font-size: 22px; font-weight: 700; }" & nl
    s = s & "        #tags .tags2 { color: var(--tag2); font-size: 17px; font-weight: 600; }" & nl
    s = s & "        #tags .tags3 { color: var(--tag3); font-size: 18px; font-weight: 600; }" & nl
    s = s & "        #tags .tags4 { color: var(--tag4); font-size: 16px; }" & nl
    s = s & "        #tags .tags5 { color: var(--tag1); font-size: 18px; font-weight: 600; }" & nl
    s = s & "        #tags .tags6 { color: var(--tag5); font-size: 15px; }" & nl
    s = s & "        #tags .tags7 { color: var(--tag2); font-size: 16px; font-weight: 600; }" & nl
    s = s & "        #tags .tags8 { color: var(--tag6); font-size: 16px; font-weight: 600; }" & nl
    s = s & "        #tags .tags9 { color: var(--tag4); font-size: 15px; }" & nl
    s = s & "        #tags .tags10 { color: var(--tag3); font-size: 16px; }" & nl
    s = s & "        #tags .tags11 { color: var(--tag5); font-size: 14px; }" & nl
    s = s & "        #tags .tags12 { color: var(--tag6); font-size: 14px; }" & nl
    s = s & "        #tags p:hover { color: var(--primary); text-decoration: underline; }" & nl
    s = s & "    </style>" & nl
    s = s & "    <script>" & nl
    s = s & "        (function () {" & nl
    s = s & "            function go() {" & nl
    s = s & "                var ps = document.querySelectorAll('#tags p'), i, n;" & nl
    s = s & "                for (i = 0; i < ps.length; i++) {" & nl
    s = s & "                    n = Math.floor(Math.random() * 12) + 1;" & nl
    s = s & "                    ps[i].className = (ps[i].className ? ps[i].className + ' ' : '') + 'tags' + n;" & nl
    s = s & "                }" & nl
    s = s & "            }" & nl
    s = s & "            if (document.readyState !== 'loading') go();" & nl
    s = s & "            else document.addEventListener('DOMContentLoaded', go);" & nl
    s = s & "        })();" & nl
    s = s & "    </script>"
    TagsTailHtml = s
End Function

' --- friend links ------------------------------------------------------------
Function LinksHtml()
    Dim q, s, links, i, n, ln
    q = Chr(34)
    s = "            <div id=" & q & "youlian" & q & ">" & vbCrLf
    links = g_Links
    n = 0
    If Not IsNull(links) And IsArray(links) Then n = UBound(links) + 1
    For i = 0 To n - 1
        Set ln = links(i)
        s = s & "                <div class=" & q & "youlian" & q & ">" & vbCrLf
        s = s & "                    <img src=" & q & hEsc(coverUrl(D_Str(ln.Item("avatar")))) & q & " />" & vbCrLf
        s = s & "                    <span>" & hEsc(D_Str(ln.Item("name"))) & "</span>" & vbCrLf
        s = s & "                    <span><a href=" & q & hEsc(D_Str(ln.Item("url"))) & q & " target=" & q & "_blank" & q & ">" & uiGet("linkGo") & "</a></span>" & vbCrLf
        s = s & "                </div>" & vbCrLf
    Next
    s = s & "            </div>"
    LinksHtml = s
End Function

' --- moments (moments.asp) ---------------------------------------------------
' Relative time label: today -> [ui] momentsTimeToday ({t}), yesterday ->
' momentsTimeYesterday ({t}), else momentsTimeDate ({d} {t}, {d} = Y/M/D).
' All Chinese copy comes from config.ini [ui].
Function MomentTimeText(m)
    Dim datePart, timePart, today, yest
    datePart = D_Str(m.Item("dateText"))
    timePart = D_Str(m.Item("time"))
    If Len(timePart) = 0 Then
        MomentTimeText = datePart
        Exit Function
    End If
    today = Year(Now) & "/" & Month(Now) & "/" & Day(Now)
    yest = Year(Date - 1) & "/" & Month(Date - 1) & "/" & Day(Date - 1)
    If datePart = today Then
        MomentTimeText = uiFmt("momentsTimeToday", Array("{t}", timePart))
    ElseIf datePart = yest Then
        MomentTimeText = uiFmt("momentsTimeYesterday", Array("{t}", timePart))
    Else
        MomentTimeText = uiFmt("momentsTimeDate", Array("{d}", datePart, "{t}", timePart))
    End If
End Function

' --- one moment row (avatar + text + optional image grid + time) ------------
' WeChat-style images: 1 -> one big tile, 2 -> two tiles, 3-9 -> 3x3 grid.
' More than 9: the 9th tile gets a "see more" overlay ([ui] momentsMore).
' idx = position in the current page slice (data-idx, used by the lightbox).
Function MomentItemHtml(m, idx)
    Dim q, s, imgs, imgN, shown, more, cls, i
    q = Chr(34)
    imgs = m.Item("images")
    imgN = 0
    If Not IsNull(imgs) And IsArray(imgs) Then imgN = UBound(imgs) + 1
    s = "                <div class=" & q & "dongtai_item" & q & " data-idx=" & q & D_Str(idx) & q & ">" & vbCrLf
    s = s & "                    <img class=" & q & "dongtai_avatar" & q & " src=" & q & hEsc(coverUrl(D_Str(g_Site.Item("avatar")))) & q & " />" & vbCrLf
    s = s & "                    <div class=" & q & "dongtai_body" & q & ">" & vbCrLf
    s = s & "                        <p class=" & q & "dongtai_name" & q & ">" & hEsc(D_Str(g_Site.Item("author"))) & "</p>" & vbCrLf
    s = s & "                        <p class=" & q & "dongtai_text" & q & ">" & hEsc(D_Str(m.Item("text"))) & "</p>" & vbCrLf
    If imgN >= 1 Then
        shown = imgN
        If shown > 9 Then shown = 9
        more = imgN - shown
        If imgN = 1 Then
            cls = "g1"
        ElseIf imgN = 2 Then
            cls = "g2"
        Else
            cls = "g3"
        End If
        s = s & "                        <div class=" & q & "dongtai_img " & cls & q & ">" & vbCrLf
        For i = 0 To shown - 1
            s = s & "                            <div class=" & q & "dongtai_cell" & q & "><img src=" & q & hEsc(coverUrl(D_Str(imgs(i)))) & q & " />"
            If i = shown - 1 And more > 0 Then
                s = s & "<span class=" & q & "dongtai_more" & q & ">" & uiGet("momentsMore") & "</span>"
            End If
            s = s & "</div>" & vbCrLf
        Next
        s = s & "                        </div>" & vbCrLf
    End If
    s = s & "                        <p class=" & q & "dongtai_time" & q & ">" & MomentTimeText(m) & "</p>" & vbCrLf
    s = s & "                    </div>" & vbCrLf
    s = s & "                </div>"
    MomentItemHtml = s
End Function

' --- the whole moments page body (composer + feed slice) ----------------------
' parr = moment dicts for the current page; total = total moment count.
Function MomentsHtml(parr, total)
    Dim q, s, n, i, m
    q = Chr(34)
    n = 0
    If Not IsNull(parr) And IsArray(parr) Then n = UBound(parr) + 1
    s = "            <div id=" & q & "dongtai" & q & ">" & vbCrLf
    s = s & "                <div class=" & q & "dongtai_top" & q & ">" & vbCrLf
    s = s & "                    <img class=" & q & "dongtai_avatar" & q & " src=" & q & hEsc(coverUrl(D_Str(g_Site.Item("avatar")))) & q & " />" & vbCrLf
    s = s & "                    <div class=" & q & "dongtai_input" & q & ">" & vbCrLf
    s = s & "                        <textarea id=" & q & "dongtaiText" & q & " placeholder=" & q & hEsc(uiGet("momentsPlaceholder")) & q & " rows=" & q & "3" & q & "></textarea>" & vbCrLf
    s = s & "                        <div class=" & q & "dongtai_btns" & q & ">" & vbCrLf
    s = s & "                            <a href=" & q & "javascript:;" & q & " id=" & q & "dongtaiPublish" & q & ">" & uiGet("momentsPublish") & "</a>" & vbCrLf
    s = s & "                        </div>" & vbCrLf
    s = s & "                        <div id=" & q & "dongtaiTip" & q & " class=" & q & "dongtai_tip" & q & ">" & uiGet("momentsTip") & "</div>" & vbCrLf
    s = s & "                    </div>" & vbCrLf
    s = s & "                </div>" & vbCrLf
    If total < 1 Then
        s = s & "                <p class=" & q & "dongtai_empty" & q & ">" & uiGet("momentsEmpty") & "</p>" & vbCrLf
    End If
    For i = 0 To n - 1
        Set m = parr(i)
        s = s & vbCrLf & MomentItemHtml(m, i)
    Next
    s = s & vbCrLf & "            </div>"
    MomentsHtml = s
End Function

' --- lightbox (image modal viewer) -------------------------------------------
' JS string escaper for embedding URLs in a <script> literal.
Function JsEsc(s)
    Dim v, bs, dq
    bs = Chr(92)
    dq = Chr(34)
    v = D_Str(s)
    v = Replace(v, bs, bs & bs)
    v = Replace(v, dq, bs & dq)
    JsEsc = v
End Function

' <script> block: var DONGTAI_IMAGES = [ [urls of item0], [urls of item1], ... ]
' (aligned with data-idx order of the rendered slice).
Function MomentsImgDataHtml(parr)
    Dim s, i, m, imgs, k, n
    s = "    <script>" & vbCrLf
    s = s & "        var DONGTAI_IMAGES = [" & vbCrLf
    For i = 0 To UBound(parr)
        Set m = parr(i)
        imgs = m.Item("images")
        n = 0
        If Not IsNull(imgs) And IsArray(imgs) Then n = UBound(imgs) + 1
        s = s & "            ["
        For k = 0 To n - 1
            If k > 0 Then s = s & ","
            s = s & Chr(34) & JsEsc(D_Str(coverUrl(D_Str(imgs(k))))) & Chr(34)
        Next
        s = s & "]"
        If i < UBound(parr) Then s = s & ","
        s = s & vbCrLf
    Next
    s = s & "        ];" & vbCrLf
    s = s & "    </script>"
    MomentsImgDataHtml = s
End Function

' Static overlay markup (appended at the page tail).
Function MomentsLightboxHtml()
    Dim q, s
    q = Chr(34)
    s = "    <div id=" & q & "lightbox" & q & ">" & vbCrLf
    s = s & "        <img id=" & q & "lightboxImg" & q & " alt=" & q & q & ">" & vbCrLf
    s = s & "        <span id=" & q & "lightboxClose" & q & ">" & ChrW(10005) & "</span>" & vbCrLf
    s = s & "        <a id=" & q & "lightboxPrev" & q & " href=" & q & "javascript:;" & q & ">" & ChrW(10094) & "</a>" & vbCrLf
    s = s & "        <a id=" & q & "lightboxNext" & q & " href=" & q & "javascript:;" & q & ">" & ChrW(10095) & "</a>" & vbCrLf
    s = s & "        <span id=" & q & "lightboxCount" & q & "></span>" & vbCrLf
    s = s & "    </div>" & vbCrLf
    s = s & LightboxScriptHtml()
    MomentsLightboxHtml = s
End Function

' Vanilla lightbox script (inlined; replaces the old js/lightbox.js, no jQuery).
' Behaviours kept identical: click a tile -> open from that tile; click the
' "see more" badge -> open from the 10th image; background / x closes;
' left/right arrows and Esc work while open. URLs come from DONGTAI_IMAGES.
Function LightboxScriptHtml()
    Dim s, nl
    nl = vbCrLf
    s = "    <script>" & nl
    s = s & "    (function () {" & nl
    s = s & "        function init() {" & nl
    s = s & "            var box = document.getElementById('lightbox');" & nl
    s = s & "            if (!box) return;" & nl
    s = s & "            var img = document.getElementById('lightboxImg');" & nl
    s = s & "            var cnt = document.getElementById('lightboxCount');" & nl
    s = s & "            var prev = document.getElementById('lightboxPrev');" & nl
    s = s & "            var next = document.getElementById('lightboxNext');" & nl
    s = s & "            var list = [], cur = 0;" & nl
    s = s & "" & nl
    s = s & "            function show() {" & nl
    s = s & "                if (!list.length) return;" & nl
    s = s & "                img.src = list[cur];" & nl
    s = s & "                cnt.textContent = (cur + 1) + ' / ' + list.length;" & nl
    s = s & "                prev.style.display = (list.length > 1 && cur > 0) ? '' : 'none';" & nl
    s = s & "                next.style.display = (list.length > 1 && cur < list.length - 1) ? '' : 'none';" & nl
    s = s & "            }" & nl
    s = s & "            function open(urls, i) {" & nl
    s = s & "                list = urls || [];" & nl
    s = s & "                cur = i;" & nl
    s = s & "                if (cur < 0) cur = 0;" & nl
    s = s & "                if (cur > list.length - 1) cur = list.length - 1;" & nl
    s = s & "                box.classList.add('on');" & nl
    s = s & "                document.body.style.overflow = 'hidden';" & nl
    s = s & "                show();" & nl
    s = s & "            }" & nl
    s = s & "            function close() {" & nl
    s = s & "                box.classList.remove('on');" & nl
    s = s & "                img.removeAttribute('src');" & nl
    s = s & "                document.body.style.overflow = '';" & nl
    s = s & "            }" & nl
    s = s & "            function step(d) {" & nl
    s = s & "                var n = cur + d;" & nl
    s = s & "                if (n >= 0 && n < list.length) { cur = n; show(); }" & nl
    s = s & "            }" & nl
    s = s & "            function urlsOf(el) {" & nl
    s = s & "                var item = el.closest('.dongtai_item');" & nl
    s = s & "                if (!item) return [];" & nl
    s = s & "                var idx = parseInt(item.getAttribute('data-idx'), 10);" & nl
    s = s & "                return (window.DONGTAI_IMAGES && window.DONGTAI_IMAGES[idx]) || [];" & nl
    s = s & "            }" & nl
    s = s & "            function cellIndex(el) {" & nl
    s = s & "                var cells = el.parentNode.querySelectorAll('.dongtai_cell'), i;" & nl
    s = s & "                for (i = 0; i < cells.length; i++) { if (cells[i] === el) return i; }" & nl
    s = s & "                return 0;" & nl
    s = s & "            }" & nl
    s = s & "" & nl
    s = s & "            var bar = document.getElementById('center_bar');" & nl
    s = s & "            if (bar) {" & nl
    s = s & "                bar.addEventListener('click', function (e) {" & nl
    s = s & "                    var cell = e.target.closest('.dongtai_cell');" & nl
    s = s & "                    if (!cell) return;" & nl
    s = s & "                    var urls = urlsOf(cell);" & nl
    s = s & "                    if (!urls.length) return;" & nl
    s = s & "                    if (e.target.closest('.dongtai_more')) open(urls, 9);" & nl
    s = s & "                    else open(urls, cellIndex(cell));" & nl
    s = s & "                });" & nl
    s = s & "            }" & nl
    s = s & "            var closeBtn = document.getElementById('lightboxClose');" & nl
    s = s & "            if (closeBtn) closeBtn.addEventListener('click', function (e) { e.stopPropagation(); close(); });" & nl
    s = s & "            prev.addEventListener('click', function (e) { e.stopPropagation(); step(-1); });" & nl
    s = s & "            next.addEventListener('click', function (e) { e.stopPropagation(); step(1); });" & nl
    s = s & "            box.addEventListener('click', function (e) { if (e.target === box) close(); });" & nl
    s = s & "            document.addEventListener('keydown', function (e) {" & nl
    s = s & "                if (!box.classList.contains('on')) return;" & nl
    s = s & "                if (e.key === 'Escape') close();" & nl
    s = s & "                else if (e.key === 'ArrowRight') step(1);" & nl
    s = s & "                else if (e.key === 'ArrowLeft') step(-1);" & nl
    s = s & "            });" & nl
    s = s & "        }" & nl
    s = s & "        if (document.readyState !== 'loading') init();" & nl
    s = s & "        else document.addEventListener('DOMContentLoaded', init);" & nl
    s = s & "    })();" & nl
    s = s & "    </script>"
    LightboxScriptHtml = s
End Function

' --- moments slice for page `page` (mirrors IndexSlice) -----------------------
' Returns dict {n, arr?, total, totalPages, page} for moments.asp.
Function MomentsSlice(page)
    Dim d, perPage, total, start, cnt, i, arr
    Set d = D_NewDict
    perPage = g_MomentsPerPage
    If perPage < 1 Then perPage = 10
    total = 0
    If Not IsNull(g_Moments) And IsArray(g_Moments) Then total = UBound(g_Moments) + 1
    If page < 1 Then page = 1
    start = (page - 1) * perPage
    If start > total - 1 Then start = total - 1
    cnt = 0
    ReDim arr(perPage - 1)
    For i = start To (start + perPage - 1)
        If i > total - 1 Then Exit For
        If i < 0 Then Exit For
        Set arr(cnt) = g_Moments(i)
        cnt = cnt + 1
    Next
    If cnt > 0 Then ReDim Preserve arr(cnt - 1)
    d.Add "n", cnt
    If cnt > 0 Then d.Add "arr", arr
    d.Add "total", total
    d.Add "totalPages", (total + perPage - 1) \ perPage
    d.Add "page", page
    Set MomentsSlice = d
End Function

' --- moments pagination (moments.asp?page=N) ---------------------------------
Function MomentsPaginationHtml(total, perPage, page)
    Dim q, s, totalPages, i
    q = Chr(34)
    If total < 1 Then MomentsPaginationHtml = "" : Exit Function
    totalPages = (total + perPage - 1) \ perPage
    If page < 1 Then page = 1
    If page > totalPages Then page = totalPages
    s = "            <div id=" & q & "fenye" & q & " style=" & q & "text-align: center;" & q & ">" & vbCrLf
    s = s & "                <div class=" & q & "bootstrap-iso" & q & ">" & vbCrLf
    s = s & "                    <div class=" & q & "pagination" & q & " id=" & q & "paginationM" & q & ">" & vbCrLf
    s = s & "                        <li class=" & q & "first" & q & "><a href=" & q & hEsc(momentsPageUrl(1)) & q & ">" & uiGet("pageFirst") & "</a></li>" & vbCrLf
    If page > 1 Then
        s = s & "                        <li class=" & q & "prev" & q & "><a href=" & q & hEsc(momentsPageUrl(page - 1)) & q & ">" & uiGet("pagePrev") & "</a></li>" & vbCrLf
    End If
    For i = 1 To totalPages
        If i = page Then
            s = s & "                        <li class=" & q & "page active" & q & "><a href=" & q & hEsc(momentsPageUrl(i)) & q & ">" & i & "</a></li>" & vbCrLf
        Else
            s = s & "                        <li class=" & q & "page" & q & "><a href=" & q & hEsc(momentsPageUrl(i)) & q & ">" & i & "</a></li>" & vbCrLf
        End If
    Next
    If page < totalPages Then
        s = s & "                        <li class=" & q & "next" & q & "><a href=" & q & hEsc(momentsPageUrl(page + 1)) & q & ">" & uiGet("pageNext") & "</a></li>" & vbCrLf
    End If
    s = s & "                        <li class=" & q & "last" & q & "><a href=" & q & hEsc(momentsPageUrl(totalPages)) & q & ">" & uiGet("pageLast") & "</a></li>" & vbCrLf
    s = s & "                    </div>" & vbCrLf
    s = s & "                </div>" & vbCrLf
    s = s & "            </div>"
    MomentsPaginationHtml = s
End Function

' --- list / search / page filtering -----------------------------------------
Function PostMatch(p, kind, val)
    Dim tags, j, s
    If kind = "category" Then
        PostMatch = (D_Str(p.Item("category")) = val)
        Exit Function
    End If
    If kind = "year" Then
        PostMatch = (D_Str(p.Item("year")) = val)
        Exit Function
    End If
    If kind = "tag" Then
        PostMatch = False
        tags = p.Item("tags")
        For j = 0 To UBound(tags)
            If D_Str(tags(j)) = val Then PostMatch = True : Exit Function
        Next
        Exit Function
    End If
    If kind = "search" Then
        s = LCase(D_Str(p.Item("title")) & " " & D_Str(p.Item("brief")) & " " & D_StripHtml(D_Str(p.Item("body"))))
        PostMatch = (InStr(1, s, LCase(val), 1) > 0)
        Exit Function
    End If
    PostMatch = (kind = "none")
End Function

' kind = category|tag|year|search|none. Returns dict {n, arr?}.
Function MatchPosts(kind, val)
    Dim d, i, n, arr, total
    Set d = D_NewDict
    n = 0
    total = UBound(g_Posts) + 1
    ReDim arr(total)
    For i = 0 To total - 1
        If PostMatch(g_Posts(i), kind, val) Then
            Set arr(n) = g_Posts(i)
            n = n + 1
        End If
    Next
    If n > 0 Then ReDim Preserve arr(n - 1)
    d.Add "n", n
    If n > 0 Then d.Add "arr", arr
    Set MatchPosts = d
End Function

' Returns dict {n, arr, total, totalPages, page} for index page `page`.
Function IndexSlice(page)
    Dim d, perPage, total, start, cnt, i, arr
    Set d = D_NewDict
    perPage = g_PerPage
    If perPage < 1 Then perPage = 6
    total = UBound(g_Posts) + 1
    If page < 1 Then page = 1
    start = (page - 1) * perPage
    If start > total - 1 Then start = total - 1
    cnt = 0
    ReDim arr(perPage - 1)
    For i = start To (start + perPage - 1)
        If i > total - 1 Then Exit For
        If i < 0 Then Exit For
        Set arr(cnt) = g_Posts(i)
        cnt = cnt + 1
    Next
    If cnt > 0 Then ReDim Preserve arr(cnt - 1)
    d.Add "n", cnt
    If cnt > 0 Then d.Add "arr", arr
    d.Add "total", total
    d.Add "totalPages", (total + perPage - 1) \ perPage
    d.Add "page", page
    Set IndexSlice = d
End Function
%>
