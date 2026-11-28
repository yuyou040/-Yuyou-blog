<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_kw = qGet("q", "")
Set x_res = MatchPosts("search", x_kw)
x_pageTitle = uiGet("searchTitle")
%>
<!-- #include file="inc/head.asp" -->
<!-- #include file="inc/header.asp" -->
<!-- #include file="inc/leftbar.asp" -->
        <div id="center_bar">
            <div id="search">
                <h2><%= uiGet("searchTitle") %>&nbsp;<span style="font-size: 16px;font-weight: none;"><%= uiGet("searchSlogan") %></span></h2>
                <div id="sicon">
                    <i class="iconsearch"></i>
                    <form action="<%= searchUrl("") %>" method="get" style="display: inline;">
                        <input type="search" name="q" value="<%= hEsc(x_kw) %>" placeholder="<%= uiGet("searchPlaceholder") %>" onkeydown="if(event.keyCode==13){this.form.submit();return false;}">
                    </form>
                </div>
            </div>
            <div class="qqqq" style="border-radius: 0.46875rem;">
                <br>
                <% If Len(x_kw) > 0 Then %>
                    <div id="stext">
                        <p><%= hEsc(uiFmt("searchResult", Array("{kw}", x_kw, "{n}", x_res.Item("n")))) %></p>
                    </div>
                    <% If x_res.Item("n") > 0 Then
                        Response.Write CardListHtml(x_res.Item("arr"))
                    Else
                        Response.Write "            <div class=" & Chr(34) & "zuiclasss" & Chr(34) & "><p>" & hEsc(uiFmt("searchEmpty", Array("{kw}", x_kw))) & "</p></div>"
                    End If %>
                <% Else %>
                    <div id="stext">
                        <p><%= uiGet("searchIntro") %></p>
                    </div>
                    <div class="zuiclass"></div>
                <% End If %>
            </div>
        </div>
<!-- #include file="inc/rightbar.asp" -->
<!-- #include file="inc/footer.asp" -->
