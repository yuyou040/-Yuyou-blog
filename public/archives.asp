<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_year = qGet("year", "")
If Len(x_year) > 0 Then
    Set x_res = MatchPosts("year", x_year)
    x_title = x_year & " " & uiGet("archiveYearSuffix")
Else
    Set x_res = MatchPosts("none", "")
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
                    <% If x_res.Item("n") > 0 Then Response.Write ArchiveItemsHtml(x_res.Item("arr")) %>
                </div>
            </div>
        </div>
<!-- #include file="inc/rightbar.asp" -->
<!-- #include file="inc/footer.asp" -->
