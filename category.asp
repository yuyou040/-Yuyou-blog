<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_name = qGet("name", "")
Set x_pg = FilteredSlice("category", x_name, qGetInt("page", 1))
x_pageTitle = x_name
x_header = uiFmt("listHeader", Array("{type}", uiGet("typeCat"), "{name}", x_name, "{n}", x_pg.Item("total")))
%>
<!-- #include file="inc/head.asp" -->
<!-- #include file="inc/header.asp" -->
<!-- #include file="inc/leftbar.asp" -->
        <div id="center_bar">
            <div id="classify">
                <p><%= hEsc(x_header) %></p>
            </div>
            <% If x_pg.Item("n") > 0 Then
                Response.Write CardListHtml(x_pg.Item("arr"))
            Else
                Response.Write "            <div class=" & Chr(34) & "zuiclasss" & Chr(34) & "><p>" & uiFmt("emptyList", Array("{type}", uiGet("typeCat"))) & "</p></div>"
            End If %>
            <% Response.Write PaginationHtml(x_pg.Item("total"), g_PerPage, x_pg.Item("page"), categoryPageUrl(x_name), "paginationC") %>
        </div>
<!-- #include file="inc/rightbar.asp" -->
<!-- #include file="inc/footer.asp" -->
