<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_f = qGet("f", "")
Set x_post = FindPostByFile(x_f)
If IsObject(x_post) And Not (x_post Is Nothing) Then
    x_pageTitle = D_Str(x_post.Item("title"))
Else
    x_pageTitle = uiGet("nfTitle")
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
                        <%= bodyAssets(D_Str(x_post.Item("body"))) %>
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
<!-- #include file="inc/footer.asp" -->
