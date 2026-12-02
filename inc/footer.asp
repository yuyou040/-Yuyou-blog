    </div>
    <div id="footer">
    <p><%= hEsc(D_Str(g_Footer.Item("copyright"))) %></p>
    <p><%= hEsc(D_Str(g_Footer.Item("poweredBy"))) %></p>
</div>
<div class="backtop">
    <%= ChrW(65087) %>
</div>
<% If Len(x_extraTail) > 0 Then Response.Write x_extraTail %>

</body>
</html>
