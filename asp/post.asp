<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<!-- #include file="inc/comments.asp" -->
<%
x_f = qGet("f", "")
Set x_post = FindPostByFile(x_f)
If IsObject(x_post) And Not (x_post Is Nothing) Then
    x_pageTitle = D_Str(x_post.Item("title"))
    x_body = D_Str(x_post.Item("body"))
    x_tocHtml = ""

    Set x_h3Re = CreateObject("VBScript.RegExp")
    x_h3Re.Global = True
    x_h3Re.IgnoreCase = True
    x_h3Re.Pattern = "(<h3\b[^>]*>)([\s\S]*?)(</h3\s*>)"
    Set x_h3Matches = x_h3Re.Execute(x_body)

    If x_h3Matches.Count > 0 Then
        Set x_idRe = CreateObject("VBScript.RegExp")
        x_idRe.Global = True
        x_idRe.IgnoreCase = True
        x_idRe.Pattern = "\sid\s*=\s*(""([^""]*)""|'([^']*)'|([^\s>]+))"

        Set x_allIds = CreateObject("Scripting.Dictionary")
        Set x_seenHeadingIds = CreateObject("Scripting.Dictionary")
        Set x_allIdMatches = x_idRe.Execute(x_body)
        For Each x_idMatch In x_allIdMatches
            x_id = x_idMatch.SubMatches(1)
            If x_id = "" Then x_id = x_idMatch.SubMatches(2)
            If x_id = "" Then x_id = x_idMatch.SubMatches(3)
            If x_id <> "" Then
                If Not x_allIds.Exists(x_id) Then x_allIds.Add x_id, True
            End If
        Next

        x_bodyWithIds = ""
        x_lastPos = 0
        x_headingNumber = 0
        x_tocItems = ""
        For Each x_h3Match In x_h3Matches
            x_openTag = x_h3Match.SubMatches(0)
            x_headingHtml = x_h3Match.SubMatches(1)
            x_closeTag = x_h3Match.SubMatches(2)
            x_headingTitle = D_StripHtml(x_headingHtml)
            x_headingNumber = x_headingNumber + 1

            Set x_headingIdMatches = x_idRe.Execute(x_openTag)
            x_headingId = ""
            If x_headingIdMatches.Count > 0 Then
                Set x_headingIdMatch = x_headingIdMatches(0)
                x_headingId = x_headingIdMatch.SubMatches(1)
                If x_headingId = "" Then x_headingId = x_headingIdMatch.SubMatches(2)
                If x_headingId = "" Then x_headingId = x_headingIdMatch.SubMatches(3)
            End If

            If x_headingId = "" Or x_seenHeadingIds.Exists(x_headingId) Then
                x_headingId = "post-heading-" & x_headingNumber
                Do While x_allIds.Exists(x_headingId)
                    x_headingId = x_headingId & "-"
                Loop
                If x_headingIdMatches.Count > 0 Then
                    x_openTag = x_idRe.Replace(x_openTag, " id=""" & hEsc(x_headingId) & """")
                Else
                    x_openTag = Left(x_openTag, Len(x_openTag) - 1) & " id=""" & hEsc(x_headingId) & """>"
                End If
                x_allIds.Add x_headingId, True
            End If
            If Not x_seenHeadingIds.Exists(x_headingId) Then x_seenHeadingIds.Add x_headingId, True

            If x_headingTitle <> "" Then
                x_tocItems = x_tocItems & "<div class=""zuijin post-toc-item""><p><a href=""#" & hEsc(x_headingId) & """>" & hEsc(x_headingTitle) & "</a></p><hr /></div>"
            End If

            x_bodyWithIds = x_bodyWithIds & Mid(x_body, x_lastPos + 1, x_h3Match.FirstIndex - x_lastPos) & x_openTag & x_headingHtml & x_closeTag
            x_lastPos = x_h3Match.FirstIndex + x_h3Match.Length
        Next
        x_body = x_bodyWithIds & Mid(x_body, x_lastPos + 1)

        If x_tocItems <> "" Then
            x_tocHtml = "<nav class=""right_bar_h post-toc"" aria-label=""&#25991;&#31456;&#30446;&#24405;""><span>&nbsp;&nbsp;&#25991;&#31456;&#30446;&#24405;</span><br /><div class=""post-toc-list"">" & x_tocItems & "</div></nav>"
        End If
    End If
Else
    x_pageTitle = uiGet("nfTitle")
    x_tocHtml = ""
End If

' --- comments ---------------------------------------------------------------
x_cList = ""
x_cCount = 0
x_cErr = qGet("cerr", "")
If InStr("|empty|len|fast|bot|full|", "|" & x_cErr & "|") = 0 Then x_cErr = ""
If IsObject(x_post) And Not (x_post Is Nothing) Then
    If Not C_BadSlug(x_f) Then x_cList = C_ListHtml(x_f, x_cCount)
End If
%>
<!-- #include file="inc/head.asp" -->
<!-- #include file="inc/header.asp" -->
<!-- #include file="inc/leftbar.asp" -->
        <div id="center_bar">
            <% If IsObject(x_post) And Not (x_post Is Nothing) Then %>
                <div class="zuiclass">
                    <img class="zuiclassimg" src="<%= hEsc(coverUrl(D_Str(x_post.Item("cover")))) %>" />
                    <div class="neirong">
                        <h2><%= hEsc(D_Str(x_post.Item("title"))) %></h2>
                        <span class='spanneirong'><%= uiGet("dateLabel") %><%= hEsc(D_Str(x_post.Item("dateText"))) %> &nbsp; <%= uiGet("catLabel") %><a class="cardtag" href="<%= hEsc(catUrl(D_Str(x_post.Item("category")))) %>"><%= hEsc(D_Str(x_post.Item("category"))) %></a> &nbsp; <%= uiGet("tagLabel") %><%= TagLinksHtml(x_post) %></span>
                        <%= bodyAssets(x_body) %>
                    </div>
                    <div class="comments" id="comments">
                        <h3 class="c-head"><%= uiFmt("cTitle", Array("{n}", CStr(x_cCount))) %></h3>
                        <% If x_cErr <> "" Then %>
                        <p class="c-msg"><%= hEsc(uiGet("cErr" & UCase(Left(x_cErr, 1)) & Mid(x_cErr, 2))) %></p>
                        <% End If %>
                        <% If x_cList = "" Then %>
                        <p class="c-empty"><%= hEsc(uiGet("cEmpty")) %></p>
                        <% Else %>
                        <ul class="c-list"><%= x_cList %></ul>
                        <% End If %>
                        <form class="c-form" method="post" action="<%= hEsc(g_Pub) %>comment.asp">
                            <input type="hidden" name="f" value="<%= hEsc(x_f) %>" />
                            <input type="hidden" name="ts" value="<%= C_Unix() %>" />
                            <p class="c-trap"><label>Leave this field empty<input type="text" name="hp" value="" tabindex="-1" autocomplete="off" /></label></p>
                            <p class="c-row">
                                <input class="c-input" type="text" name="nick" maxlength="<%= C_NICK_MAX %>" placeholder="<%= hEsc(uiGet("cName")) %>" required="required" autocomplete="nickname" />
                                <input class="c-input" type="text" name="site" maxlength="<%= C_SITE_MAX %>" placeholder="<%= hEsc(uiGet("cSite")) %>" autocomplete="url" />
                            </p>
                            <p><textarea class="c-textarea" name="body" rows="5" maxlength="<%= C_BODY_MAX %>" placeholder="<%= hEsc(uiGet("cBody")) %>" required="required"></textarea></p>
                            <p class="c-actions"><button class="c-submit" type="submit"><%= hEsc(uiGet("cSubmit")) %></button></p>
                        </form>
                    </div>
                </div>
            <% Else %>
                <div class="guidangbox">
                    <h2>404</h2>
                    <div id="guidangboxlist">
                        <div class="guidangboxlist">
                            <ul>
                                <li>
                                    <p class="gdtitle"><%= uiGet("nfHint") %></p>
                                    <p><a href="<%= homeUrl() %>"><%= uiGet("nfHome") %></a></p>
                                </li>
                            </ul>
                        </div>
                    </div>
                </div>
            <% End If %>
        </div>
<!-- #include file="inc/rightbar.asp" -->
<script>
(function () {
    var toc = document.querySelector('.post-toc');
    if (!toc) return;

    var slot = document.getElementById('post-toc-slot');
    var article = document.getElementById('center_bar');
    var sidebar = document.getElementById('right_bar');
    var widthReference = sidebar && sidebar.querySelector('.right_bar_h:not(.post-toc)');
    var list = toc.querySelector('.post-toc-list');
    var nodes = toc.querySelectorAll('.post-toc-item');
    var entries = [];
    var i, link, targetId, target;

    if (!slot || !article || !sidebar || !widthReference || !list) return;

    for (i = 0; i < nodes.length; i++) {
        link = nodes[i].querySelector('a');
        if (!link) continue;
        targetId = link.getAttribute('href').replace(/^#/, '');
        target = document.getElementById(targetId);
        if (target) entries.push({ item: nodes[i], link: link, heading: target });
    }

    if (!entries.length) return;

    var activeIndex = -1;
    var ticking = false;
    var isFixed = false;
    var stickyTop = 76; /* 60px sticky nav + 16px breathing room */
    function scheduleFrame(callback) {
        if (window.requestAnimationFrame) window.requestAnimationFrame(callback);
        else window.setTimeout(callback, 16);
    }

    function setFixed(fixed) {
        if (fixed === isFixed) return;
        if (fixed) {
            slot.style.height = toc.offsetHeight + 'px';
            toc.className = 'right_bar_h post-toc is-fixed';
        } else {
            toc.className = 'right_bar_h post-toc';
            slot.style.height = '';
            toc.style.left = '';
            toc.style.top = '';
            toc.style.right = '';
            toc.style.width = '';
            toc.style.boxSizing = '';
        }
        isFixed = fixed;
    }

    function updateFixedGeometry() {
        var zoom = parseFloat(window.getComputedStyle(document.body).zoom);
        var referenceRect = widthReference.getBoundingClientRect();
        var tocStyle = window.getComputedStyle(toc);
        var horizontalPadding = parseFloat(tocStyle.paddingLeft) + parseFloat(tocStyle.paddingRight);
        if (!zoom || isNaN(zoom)) zoom = 1;
        toc.style.left = referenceRect.left / zoom + 'px';
        toc.style.top = stickyTop / zoom + 'px';
        toc.style.right = 'auto';
        toc.style.width = Math.max(0, referenceRect.width / zoom - horizontalPadding) + 'px';
        toc.style.boxSizing = 'content-box';
    }

    function updateSticky() {
        var articleBottom = article.getBoundingClientRect().bottom;
        var tocHeight = toc.getBoundingClientRect().height;
        if (articleBottom <= stickyTop + tocHeight) {
            setFixed(false);
            return;
        }

        setFixed(slot.getBoundingClientRect().top <= stickyTop);
        if (isFixed) updateFixedGeometry();
    }

    function updateActive() {
        var activationLine = Math.min(160, window.innerHeight * 0.25);
        var nextIndex = 0;
        var i, rect, itemRect, listRect;

        for (i = 0; i < entries.length; i++) {
            rect = entries[i].heading.getBoundingClientRect();
            if (rect.top <= activationLine) nextIndex = i;
            else break;
        }

        if (window.pageYOffset + window.innerHeight >= Math.max(
            document.documentElement.scrollHeight,
            document.body.scrollHeight
        ) - 2) {
            nextIndex = entries.length - 1;
        }
        if (nextIndex === activeIndex) return;

        for (i = 0; i < entries.length; i++) {
            entries[i].item.className = i === nextIndex
                ? 'zuijin post-toc-item is-active'
                : 'zuijin post-toc-item';
            if (i === nextIndex) entries[i].link.setAttribute('aria-current', 'location');
            else entries[i].link.removeAttribute('aria-current');
        }

        activeIndex = nextIndex;
        itemRect = entries[activeIndex].item.getBoundingClientRect();
        listRect = list.getBoundingClientRect();
        if (itemRect.top < listRect.top) {
            list.scrollTop -= listRect.top - itemRect.top;
        } else if (itemRect.bottom > listRect.bottom) {
            list.scrollTop += itemRect.bottom - listRect.bottom;
        }
    }

    function scheduleUpdate() {
        if (ticking) return;
        ticking = true;
        scheduleFrame(function () {
            updateSticky();
            updateActive();
            ticking = false;
        });
    }

    window.addEventListener('scroll', scheduleUpdate, false);
    window.addEventListener('resize', scheduleUpdate, false);
    window.addEventListener('load', scheduleUpdate, false);
    scheduleUpdate();
})();
</script>
<!-- #include file="inc/footer.asp" -->
