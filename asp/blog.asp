<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_pageTitle = uiGet("blogTitle")
Set x_pg = IndexSlice(qGetInt("page", 1))
%>
<!-- #include file="inc/head.asp" -->
<!-- #include file="inc/header.asp" -->
<!-- #include file="inc/leftbar.asp" -->
        <div id="center_bar">
            <% If x_pg.Item("n") > 0 Then Response.Write CardListHtml(x_pg.Item("arr")) %>
            <% Response.Write PaginationHtml(x_pg.Item("total"), g_PerPage, x_pg.Item("page"), blogPageUrl(1), "pagination1") %>
        </div>
<!-- #include file="inc/rightbar.asp" -->
<!-- #include file="inc/footer.asp" -->
