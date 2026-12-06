        <div id="right_bar">
<%= RightBarHtml() %>
<% If Len(D_Str(x_tocHtml)) > 0 Then %>
            <div id="post-toc-slot"><%= x_tocHtml %></div>
<% End If %>
        </div>
