<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_pageTitle = uiGet("homeTitle")
x_bodyClass = "page-home"
Set x_homeStats = g_Data.Item("stats")
x_homeCats = g_Data.Item("categories")
x_homeTags = g_Data.Item("tags")
x_homeRecent = g_Data.Item("recent")
x_homeRecentN = D_ArrCount(x_homeRecent)
x_homeUpdated = "-"
If x_homeRecentN > 0 Then x_homeUpdated = D_Str(x_homeRecent(0).Item("dateText"))
x_homeMarqueeUnit = ""
If D_ArrCount(x_homeTags) > 0 Then
    For x_mi = 0 To UBound(x_homeTags)
        x_homeMarqueeUnit = x_homeMarqueeUnit & "<span>" & hEsc(D_Str(x_homeTags(x_mi).Item("name"))) & "</span><i>&#10022;</i>"
    Next
ElseIf D_ArrCount(x_homeCats) > 0 Then
    For x_mi = 0 To UBound(x_homeCats)
        x_homeMarqueeUnit = x_homeMarqueeUnit & "<span>" & hEsc(D_Str(x_homeCats(x_mi).Item("name"))) & "</span><i>&#10022;</i>"
    Next
Else
    x_homeMarqueeUnit = "<span>" & hEsc(D_Str(g_Site.Item("title"))) & "</span><i>&#10022;</i>"
End If
' Each marquee group repeats the unit 4x server-side, so the group is always
' wider than the viewport (replaces the old JS width-measuring fill loop);
' home.css then loops the two identical groups seamlessly via translateX(-50%).
x_homeMarquee = x_homeMarqueeUnit & x_homeMarqueeUnit & x_homeMarqueeUnit & x_homeMarqueeUnit
x_skillIcons = Array("&lt;%", "JS", "{ }", "&lt;/&gt;", "VB", "C", "PS")
%>
<!-- #include file="inc/head.asp" -->
<!-- #include file="inc/header.asp" -->
        <div id="center_bar">
            <section class="home-hero">
                <div class="home-hero-bg" aria-hidden="true"></div>
                <div class="home-hero-main">
                    <span class="home-badge reveal"><i class="home-dot"></i><%= hEsc(uiGet("homeBadge")) %></span>
                    <h1 class="home-title reveal"><%= hEsc(D_Str(g_Site.Item("title"))) %></h1>
                    <p class="home-subtitle reveal"><%= hEsc(D_Str(g_Site.Item("subtitle"))) %></p>
                    <p class="home-intro reveal"><span id="homeTyped" data-text="<%= hEsc(uiGet("homeHeroIntro")) %>"><%= hEsc(uiGet("homeHeroIntro")) %></span><span class="home-caret" aria-hidden="true"></span></p>
                    <div class="home-actions reveal">
                        <a class="home-btn primary" href="<%= blogUrl() %>"><%= hEsc(uiGet("homeBtnBlog")) %> <span>&rarr;</span></a>
                        <a class="home-btn ghost" href="#home-about"><%= hEsc(uiGet("homeBtnAbout")) %></a>
                    </div>
                </div>
                <div class="home-hero-side reveal">
                    <div class="home-orbit">
                        <span class="home-orbit-ring ring1" aria-hidden="true"></span>
                        <span class="home-orbit-ring ring2" aria-hidden="true"></span>
                        <img class="home-avatar" src="<%= hEsc(coverUrl(D_Str(g_Site.Item("avatar")))) %>" alt="<%= hEsc(D_Str(g_Site.Item("author"))) %>">
<% If D_ArrCount(x_homeTags) > 0 Then %>
                        <span class="home-chip chip1"><%= hEsc(D_Str(x_homeTags(0).Item("name"))) %></span>
<% End If %>
<% If D_ArrCount(x_homeTags) > 1 Then %>
                        <span class="home-chip chip2"><%= hEsc(D_Str(x_homeTags(1).Item("name"))) %></span>
<% End If %>
<% If D_ArrCount(x_homeTags) > 2 Then %>
                        <span class="home-chip chip3"><%= hEsc(D_Str(x_homeTags(2).Item("name"))) %></span>
<% End If %>
                    </div>
                    <p class="home-available"><%= hEsc(uiGet("homeAvailable")) %></p>
                </div>
                <div class="home-stats reveal">
                    <div><strong><%= x_homeStats.Item("articleCount") %></strong><span><%= hEsc(uiGet("statArticles")) %></span></div>
                    <div><strong><%= x_homeStats.Item("categoryCount") %></strong><span><%= hEsc(uiGet("statCats")) %></span></div>
                    <div><strong><%= x_homeStats.Item("tagCount") %></strong><span><%= hEsc(uiGet("statTags")) %></span></div>
                    <div><strong><%= hEsc(D_Str(x_homeStats.Item("wordCountWan"))) %></strong><span><%= hEsc(uiGet("statWords")) %></span></div>
                </div>
                <div class="home-social reveal">
<% x_socialN = 0
   For Each x_link In g_Links
       If x_socialN < 4 Then %>
                    <a href="<%= hEsc(D_Str(x_link.Item("url"))) %>" target="_blank" rel="noopener"><%= hEsc(D_Str(x_link.Item("name"))) %> <span>&nearr;</span></a>
<%         x_socialN = x_socialN + 1
       End If
   Next %>
                    <a href="<%= momentsUrl() %>"><%= hEsc(uiGet("navMoments")) %> <span>&rarr;</span></a>
                </div>
            </section>

            <div class="home-marquee" aria-hidden="true">
                <div class="home-marquee-track">
                    <div class="home-marquee-group"><%= x_homeMarquee %></div>
                    <div class="home-marquee-group"><%= x_homeMarquee %></div>
                </div>
            </div>

            <section class="home-section home-about" id="home-about">
                <header class="home-sec-head reveal">
                    <span class="home-sec-num">01</span>
                    <div class="home-sec-titles">
                        <h2><%= hEsc(uiGet("homeAboutTitle")) %></h2>
                        <p><%= hEsc(uiGet("homeAboutKicker")) %></p>
                    </div>
                </header>
                <div class="home-about-grid">
                    <aside class="home-profile reveal">
                        <div class="home-profile-avatar">
                            <img src="<%= hEsc(coverUrl(D_Str(g_Site.Item("avatar")))) %>" alt="<%= hEsc(D_Str(g_Site.Item("author"))) %>">
                        </div>
                        <h3><%= hEsc(D_Str(g_Site.Item("author"))) %></h3>
                        <p class="home-profile-sub"><%= hEsc(D_Str(g_Site.Item("subtitle"))) %></p>
                        <div class="home-info">
                            <div class="home-info-row"><span><%= hEsc(uiGet("homeInfoAuthor")) %></span><strong><%= hEsc(D_Str(g_Site.Item("author"))) %></strong></div>
                            <div class="home-info-row"><span><%= hEsc(uiGet("homeInfoFocus")) %></span><strong><%= hEsc(uiGet("homeInfoFocusValue")) %></strong></div>
                            <div class="home-info-row"><span><%= hEsc(uiGet("homeInfoStatus")) %></span><strong><%= hEsc(uiGet("homeInfoStatusValue")) %></strong></div>
                            <div class="home-info-row"><span><%= hEsc(uiGet("homeInfoUpdated")) %></span><strong><%= hEsc(x_homeUpdated) %></strong></div>
                        </div>
                    </aside>
                    <div class="home-about-copy reveal">
                        <p class="home-lead"><%= hEsc(uiGet("homeAboutP1")) %></p>
                        <p><%= hEsc(uiGet("homeAboutP2")) %></p>
                    </div>
                </div>
            </section>

            <section class="home-section home-skills">
                <header class="home-skills-head reveal">
                    <div class="home-skills-label">
                        <span class="home-sec-num">02</span>
                        <span class="home-skills-line" aria-hidden="true"></span>
                        <span class="home-skills-word"><%= hEsc(uiGet("homeSkillLabel")) %></span>
                    </div>
                    <h2><%= hEsc(uiGet("homeSkillTitle")) %></h2>
                    <p><%= hEsc(uiGet("homeSkillIntro")) %></p>
                </header>
                <div class="home-skills-grid">
<% For x_si = 0 To UBound(x_skillIcons)
       x_skillKey = "skill" & CStr(x_si + 1)
       x_skillPct = 0
       If IsNumeric(uiGet(x_skillKey & "Pct")) Then x_skillPct = CLng(CDbl(uiGet(x_skillKey & "Pct"))) %>
                    <div class="skill-card reveal" style="--pct:<%= x_skillPct %>;--i:<%= x_si %>">
                        <div class="skill-top">
                            <span class="skill-icon"><%= x_skillIcons(x_si) %></span>
                            <span class="skill-idx"><%= Right("0" & CStr(x_si + 1), 2) %></span>
                        </div>
                        <div class="skill-name"><span><%= hEsc(uiGet(x_skillKey & "Name")) %></span><em><%= hEsc(uiGet(x_skillKey & "Tag")) %></em></div>
                        <div class="skill-bar"><span class="skill-fill"></span></div>
                        <div class="skill-pct" data-pct="<%= x_skillPct %>"><%= x_skillPct %>%</div>
                        <p class="skill-desc"><%= hEsc(uiGet(x_skillKey & "Desc")) %></p>
                    </div>
<% Next %>
                </div>
            </section>

            <section class="home-section">
                <header class="home-sec-head reveal">
                    <span class="home-sec-num">03</span>
                    <div class="home-sec-titles">
                        <h2><%= hEsc(uiGet("homeCatTitle")) %></h2>
                        <p><%= hEsc(uiGet("homeCatIntro")) %></p>
                    </div>
                </header>
                <div class="home-cat-list">
<% If D_ArrCount(x_homeCats) > 0 Then
       For x_ci = 0 To UBound(x_homeCats) %>
                    <a class="home-cat-row" href="<%= hEsc(catUrl(D_Str(x_homeCats(x_ci).Item("name")))) %>">
                        <span class="home-cat-idx"><%= Right("0" & CStr(x_ci + 1), 2) %></span>
                        <span class="home-cat-name"><%= hEsc(D_Str(x_homeCats(x_ci).Item("name"))) %></span>
                        <span class="home-cat-count"><%= x_homeCats(x_ci).Item("count") %> <%= hEsc(uiGet("homeCatUnit")) %></span>
                        <span class="home-cat-arrow">&rarr;</span>
                    </a>
<%     Next
   End If %>
                </div>
            </section>

            <section class="home-section">
                <header class="home-sec-head reveal">
                    <span class="home-sec-num">04</span>
                    <div class="home-sec-titles">
                        <h2><%= hEsc(uiGet("homeRecentTitle")) %></h2>
                        <p><%= hEsc(uiGet("homeRecentIntro")) %></p>
                    </div>
                    <a class="home-sec-link" href="<%= blogUrl() %>"><%= hEsc(uiGet("homeRecentMore")) %> &rarr;</a>
                </header>
<% If x_homeRecentN > 0 Then %>
                <article class="home-featured reveal">
                    <a class="home-featured-media" href="<%= hEsc(postUrl(x_homeRecent(0))) %>">
                        <img src="<%= hEsc(coverUrl(D_Str(x_homeRecent(0).Item("cover")))) %>" alt="<%= hEsc(D_Str(x_homeRecent(0).Item("title"))) %>">
                    </a>
                    <div class="home-featured-body">
                        <div class="home-post-meta"><span><%= hEsc(D_Str(x_homeRecent(0).Item("dateText"))) %></span><span><%= hEsc(D_Str(x_homeRecent(0).Item("category"))) %></span></div>
                        <h3><a href="<%= hEsc(postUrl(x_homeRecent(0))) %>"><%= hEsc(D_Str(x_homeRecent(0).Item("title"))) %></a></h3>
                        <p><%= hEsc(D_Str(x_homeRecent(0).Item("brief"))) %></p>
                        <a class="home-textlink" href="<%= hEsc(postUrl(x_homeRecent(0))) %>"><%= hEsc(uiGet("readMore")) %> <span>&rarr;</span></a>
                    </div>
                </article>
<% End If %>
<% If x_homeRecentN > 1 Then %>
                <div class="home-post-list">
<%     For x_pi = 1 To x_homeRecentN - 1 %>
                    <a class="home-post-row reveal" href="<%= hEsc(postUrl(x_homeRecent(x_pi))) %>">
                        <span class="home-post-thumb"><img src="<%= hEsc(coverUrl(D_Str(x_homeRecent(x_pi).Item("cover")))) %>" alt="<%= hEsc(D_Str(x_homeRecent(x_pi).Item("title"))) %>" loading="lazy"></span>
                        <span class="home-post-info">
                            <span class="home-post-meta"><span><%= hEsc(D_Str(x_homeRecent(x_pi).Item("dateText"))) %></span><span><%= hEsc(D_Str(x_homeRecent(x_pi).Item("category"))) %></span></span>
                            <span class="home-post-title"><%= hEsc(D_Str(x_homeRecent(x_pi).Item("title"))) %></span>
                        </span>
                        <span class="home-post-arrow">&rarr;</span>
                    </a>
<%     Next %>
                </div>
<% End If %>
            </section>

            <section class="home-section">
                <header class="home-sec-head reveal">
                    <span class="home-sec-num">05</span>
                    <div class="home-sec-titles">
                        <h2><%= hEsc(uiGet("homeLinksTitle")) %></h2>
                        <p><%= hEsc(uiGet("homeLinksIntro")) %></p>
                    </div>
                </header>
                <div class="home-link-list">
<% If D_ArrCount(g_Links) > 0 Then
       For Each x_link In g_Links %>
                    <a class="home-link-row reveal" href="<%= hEsc(D_Str(x_link.Item("url"))) %>" target="_blank" rel="noopener">
                        <img src="<%= hEsc(coverUrl(D_Str(x_link.Item("avatar")))) %>" alt="<%= hEsc(D_Str(x_link.Item("name"))) %>" loading="lazy">
                        <span class="home-link-info">
                            <span class="home-link-name"><%= hEsc(D_Str(x_link.Item("name"))) %></span>
                            <span class="home-link-url"><%= hEsc(D_Str(x_link.Item("url"))) %></span>
                        </span>
                        <span class="home-link-arrow">&nearr;</span>
                    </a>
<%     Next
   End If %>
                </div>
            </section>

            <section class="home-cta reveal">
                <div class="home-cta-body">
                    <span class="home-cta-kicker"><%= hEsc(uiGet("homeCtaKicker")) %></span>
                    <h2><%= hEsc(uiGet("homeCtaTitle")) %></h2>
                    <p><%= hEsc(uiGet("homeCtaText")) %></p>
                    <div class="home-cta-actions">
                        <a class="home-btn primary" href="<%= blogUrl() %>"><%= hEsc(uiGet("homeCtaBtn")) %> <span>&rarr;</span></a>
                        <a class="home-btn ghost" href="<%= momentsUrl() %>"><%= hEsc(uiGet("homeCtaBtn2")) %></a>
                    </div>
                </div>
                <span class="home-cta-mark" aria-hidden="true">&#10022;</span>
            </section>
        </div>
<script>
(function () {
    var typed = document.getElementById('homeTyped');
    var caret = document.querySelector('.home-caret');
    var reducedMotion = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (typed) {
        var full = typed.getAttribute('data-text') || typed.textContent;
        if (!reducedMotion && full) {
            typed.textContent = '';
            var k = 0;
            var timer = setInterval(function () {
                k++;
                typed.textContent = full.slice(0, k);
                if (k >= full.length) {
                    clearInterval(timer);
                    if (caret) caret.className += ' is-done';
                }
            }, 42);
        }
    }
    var pcts = document.querySelectorAll('.skill-pct'), p;
    if (!reducedMotion && pcts.length && 'IntersectionObserver' in window) {
        var pio = new IntersectionObserver(function (entries) {
            for (var j = 0; j < entries.length; j++) {
                if (!entries[j].isIntersecting) continue;
                (function (el) {
                    var target = parseInt(el.getAttribute('data-pct'), 10) || 0;
                    var n = 0;
                    var step = Math.max(1, Math.round(target / 24));
                    var t = setInterval(function () {
                        n += step;
                        if (n >= target) {
                            n = target;
                            clearInterval(t);
                        }
                        el.textContent = n + '%';
                    }, 36);
                })(entries[j].target);
                pio.unobserve(entries[j].target);
            }
        }, { threshold: 0.5 });
        for (p = 0; p < pcts.length; p++) pio.observe(pcts[p]);
    }
})();
</script>
<!-- #include file="inc/footer.asp" -->
