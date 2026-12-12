<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_pageTitle = uiGet("tagsTitle")
x_extraTail = TagsTailHtml()
%>
<!-- #include file="inc/head.asp" -->
<!-- #include file="inc/header.asp" -->
<!-- #include file="inc/leftbar.asp" -->
        <div id="center_bar">
            <%= TagCloudHtml() %>
        </div>
<!-- #include file="inc/rightbar.asp" -->
<!-- #include file="inc/footer.asp" -->
