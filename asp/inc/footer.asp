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

<script>
/* Article index highlight: the sticky position is pure CSS, this only marks
   which heading has just scrolled past the 100px line. Passive listener plus
   requestAnimationFrame, so it costs nothing when the page is idle. */
(function () {
    var list = document.querySelector('.post-toc-list');
    if (!list) return;
    var items = [];
    var nodes = list.querySelectorAll('.post-toc-item');
    for (var i = 0; i < nodes.length; i++) {
        var a = nodes[i].querySelector('a');
        var id = a ? (a.getAttribute('href') || '').slice(1) : '';
        var el = id ? document.getElementById(id) : null;
        if (el) { items.push({ box: nodes[i], el: el }); }
    }
    if (!items.length) return;
    var current = null;
    var pending = false;
    function update() {
        pending = false;
        var hit = null;
        for (var i = 0; i < items.length; i++) {
            if (items[i].el.getBoundingClientRect().top <= 100) { hit = items[i]; }
        }
        if (hit === current) return;
        if (current) { current.box.classList.remove('is-active'); }
        current = hit;
        if (current) { current.box.classList.add('is-active'); }
    }
    function schedule() {
        if (pending) return;
        pending = true;
        requestAnimationFrame(update);
    }
    window.addEventListener('scroll', schedule, { passive: true });
    window.addEventListener('resize', schedule, { passive: true });
    update();
})();
</script>

</body>
</html>
