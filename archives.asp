<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_year = qGet("year", "")
If Len(x_year) > 0 Then
    Set x_pg = FilteredSlice("year", x_year, qGetInt("page", 1))
    x_title = x_year & " " & uiGet("archiveYearSuffix")
Else
    Set x_pg = FilteredSlice("none", "", qGetInt("page", 1))
    x_title = uiGet("archiveTitle")
End If
x_pageTitle = uiGet("archiveTitle")
%>
<!-- #include file="inc/head.asp" -->
<!-- #include file="inc/header.asp" -->
<!-- #include file="inc/leftbar.asp" -->
        <div id="center_bar">
            <div class="guidangbox">
                <h2><%= hEsc(x_title) %></h2>
                <div id="guidangboxlist">
                    <% If x_pg.Item("n") > 0 Then Response.Write ArchiveItemsHtml(x_pg.Item("arr")) %>
                </div>
            </div>
            <% Response.Write PaginationHtml(x_pg.Item("total"), g_PerPage, x_pg.Item("page"), archivePageUrl(x_year, 1), "paginationA") %>
        </div>
<!-- #include file="inc/rightbar.asp" -->
<!-- #include file="inc/footer.asp" -->
