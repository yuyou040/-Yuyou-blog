    </div>
    <div id="footer">
    <p><%= hEsc(D_Str(g_Footer.Item("copyright"))) %></p>
    <p><%= hEsc(D_Str(g_Footer.Item("poweredBy"))) %></p>
</div>
<a href="#" class="backtop" title="Top" aria-label="Top">
    <%= ChrW(65087) %>
</a>
<% If Len(x_extraTail) > 0 Then Response.Write x_extraTail %>

<script>
/* Theme switch without a reload: add .theme-fade so CSS animates every colour
   for one second, then flip the root attribute and store the same cookie the
   server reads (next page renders correctly, no flash). The href on the button
   still works when JavaScript is off. */
(function () {
    var link = document.querySelector('.theme-toggle');
    if (!link) return;
    var root = document.documentElement;
    link.addEventListener('click', function (e) {
        e.preventDefault();
        var next = root.getAttribute('color-mode') === 'dark' ? 'light' : 'dark';
        var d = new Date();
        d.setTime(d.getTime() + 31536000000);
        document.cookie = 'cmode=' + next + ';path=/;expires=' + d.toUTCString();
        root.classList.add('theme-fade');
        requestAnimationFrame(function () {
            root.setAttribute('color-mode', next);
            window.setTimeout(function () {
                root.classList.remove('theme-fade');
            }, 1000);
        });
    });
})();
</script>

</body>
</html>
