<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_name = qGet("name", "")
Set x_res = MatchPosts("category", x_name)
x_pageTitle = x_name
x_header = uiFmt("listHeader", Array("{type}", uiGet("typeCat"), "{name}", x_name, "{n}", x_res.Item("n")))
%>
<!-- #include file="inc/head.asp" -->
<!-- #include file="inc/header.asp" -->
<!-- #include file="inc/leftbar.asp" -->
        <div id="center_bar">
            <div id="classify">
                <p><%= hEsc(x_header) %></p>
            </div>
            <% If x_res.Item("n") > 0 Then
                Response.Write CardListHtml(x_res.Item("arr"))
            Else
                Response.Write "            <div class=" & Chr(34) & "zuiclasss" & Chr(34) & "><p>" & uiFmt("emptyList", Array("{type}", uiGet("typeCat"))) & "</p></div>"
            End If %>
        </div>
<!-- #include file="inc/rightbar.asp" -->
<!-- #include file="inc/footer.asp" -->
