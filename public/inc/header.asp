
<body>
    <div id="header">
    <div class="daohang">
        <div class="daohang_a">
            <ul>
                <li style="pointer-events: none;"><a class="brand" href="<%= homeUrl() %>"><%= hEsc(D_Str(g_Site.Item("title"))) %></a></li>
                <li data-nav="home"><a href="<%= homeUrl() %>"><%= uiGet("navHome") %></a></li>
                <li data-nav="moments"><a href="<%= momentsUrl() %>"><%= uiGet("navMoments") %></a></li>
                <li data-nav="archives"><a href="<%= archivesUrl() %>"><%= uiGet("navArchives") %></a></li>
                <li data-nav="tags" class="biaoqian"><a href="<%= tagsUrl() %>"><%= uiGet("navTags") %></a></li>
                <li data-nav="links"><a href="<%= linksUrl() %>"><%= uiGet("navLinks") %></a></li>
                <p id="dates"></p>
                <p class="easyui-linkbutton nav-search" title="<%= uiGet("searchIconTip") %>"><img src="<%= g_Base %>img/search.png"
                        style="width: 25px;height: 25px;margin-left: 240px;cursor: pointer;"></p>
                <p class="easyui-linkbutton theme-toggle" title="<%= uiGet("themeTip") %>"><img src="<%= g_Base %>img/deng.png"
                        style="width: 30px;height: 30px;margin-left: 25px;position: relative;cursor: pointer;"></p>
            </ul>
        </div>
    </div>
</div>

    <div id="content">
