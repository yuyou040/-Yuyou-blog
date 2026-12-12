    </div>
    <div id="footer">
    <p><%= hEsc(D_Str(g_Footer.Item("copyright"))) %></p>
    <p><%= hEsc(D_Str(g_Footer.Item("poweredBy"))) %></p>
</div>
<a href="#" class="backtop" title="Top" aria-label="Top">
    <%= ChrW(65087) %>
</a>
<% If Len(x_extraTail) > 0 Then Response.Write x_extraTail %>

</body>
</html>
