
<body<% If Len(D_Str(x_bodyClass)) > 0 Then Response.Write " class=" & Chr(34) & hEsc(x_bodyClass) & Chr(34) %>>
    <div id="header">
    <div class="daohang">
        <div class="daohang_a">
            <ul>
                <li style="pointer-events: none;"><a class="brand" href="<%= homeUrl() %>"><%= hEsc(D_Str(g_Site.Item("title"))) %></a></li>
                <li data-nav="home" class="<%= navClass("", "home") %>"><a href="<%= homeUrl() %>"><%= uiGet("navHome") %></a></li>
                <li data-nav="blog" class="<%= navClass("", "blog") %>"><a href="<%= blogUrl() %>"><%= uiGet("navBlog") %></a></li>
                <li data-nav="moments" class="<%= navClass("", "moments") %>"><a href="<%= momentsUrl() %>"><%= uiGet("navMoments") %></a></li>
                <li data-nav="archives" class="<%= navClass("", "archives") %>"><a href="<%= archivesUrl() %>"><%= uiGet("navArchives") %></a></li>
                <li data-nav="tags" class="<%= navClass("biaoqian", "tags") %>"><a href="<%= tagsUrl() %>"><%= uiGet("navTags") %></a></li>
                <li data-nav="links" class="<%= navClass("", "links") %>"><a href="<%= linksUrl() %>"><%= uiGet("navLinks") %></a></li>
                <p id="dates"><%= hEsc(topDateText()) %></p>
                <a class="easyui-linkbutton nav-search" title="<%= uiGet("searchIconTip") %>" href="<%= g_Base %>search.asp"><img src="<%= g_SiteBase %>img/search.png"
                        style="width: 25px;height: 25px;margin-left: 20px;cursor: pointer;" alt="<%= uiGet("searchIconTip") %>"></a>
                <a class="easyui-linkbutton theme-toggle" title="<%= uiGet("themeTip") %>" href="<%= hEsc(x_themeUrl) %>"><img src="<%= g_SiteBase %>img/deng.png"
                        style="width: 30px;height: 30px;margin-left: 25px;position: relative;cursor: pointer;" alt="<%= uiGet("themeTip") %>"></a>
            </ul>
        </div>
    </div>
</div>

    <div id="content">
