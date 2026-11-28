<!-- #include file="inc/common.asp" -->
<!-- #include file="inc/cards.asp" -->
<%
x_pageTitle = uiGet("navMoments")
Set x_pg = MomentsSlice(qGetInt("page", 1))
x_extraTail = "    <script>" & vbCrLf & _
    "        $(function () {" & vbCrLf & _
    "            $('#dongtaiPublish').on('click', function () {" & vbCrLf & _
    "                $('#dongtaiTip').slideToggle(150);" & vbCrLf & _
    "            });" & vbCrLf & _
    "        });" & vbCrLf & _
    "    </script>"
If x_pg.Item("n") > 0 Then x_extraTail = x_extraTail & vbCrLf & MomentsImgDataHtml(x_pg.Item("arr"))
x_extraTail = x_extraTail & vbCrLf & MomentsLightboxHtml()
%>
<!-- #include file="inc/head.asp" -->
<!-- #include file="inc/header.asp" -->
<!-- #include file="inc/leftbar.asp" -->
        <div id="center_bar">
            <% If x_pg.Item("n") > 0 Then Response.Write MomentsHtml(x_pg.Item("arr"), x_pg.Item("total")) Else Response.Write MomentsHtml(Array(), x_pg.Item("total")) %>
            <% Response.Write MomentsPaginationHtml(x_pg.Item("total"), g_MomentsPerPage, x_pg.Item("page")) %>
        </div>
<!-- #include file="inc/rightbar.asp" -->
<!-- #include file="inc/footer.asp" -->
