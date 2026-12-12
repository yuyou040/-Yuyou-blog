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
/* Theme switch without a reload. Preferred path is a View Transition: the
   browser snapshots the page before and after the attribute flip and
   crossfades them, so even the background image and gradients fade together
   (background-image can never be interpolated by a CSS transition).
   Fallback for older engines: --bg-prev keeps the old background for
   body::before to fade out while .theme-fade animates every colour.
   A busy flag swallows clicks during the window instead of letting a second
   timer cut the first animation short. */
(function () {
    var link = document.querySelector('.theme-toggle');
    if (!link) return;
    var root = document.documentElement;
    var busy = false;

    function flip(next) {
        root.setAttribute('color-mode', next);
    }

    /* During the snapshot the pointer sits over the view-transition layer, so
       #header:hover stops matching and --navp drops to 0 - the nav bar loses its
       blue background and then fades it back in. Hold it at 1 for the length of
       the transition, then hand control back on the next pointer move or wheel. */
    function holdNav() {
        var header = document.getElementById('header');
        if (!header) return;
        header.classList.add('nav-hold');
        function release() {
            header.classList.remove('nav-hold');
            document.removeEventListener('mousemove', release, true);
            document.removeEventListener('wheel', release, true);
        }
        window.setTimeout(function () {
            document.addEventListener('mousemove', release, true);
            document.addEventListener('wheel', release, true);
        }, 400);
    }

    function fadeFallback(next) {
        document.body.style.setProperty('--bg-prev', getComputedStyle(document.body).backgroundImage);
        root.classList.add('theme-fade');
        requestAnimationFrame(function () { flip(next); });
        window.setTimeout(function () {
            root.classList.remove('theme-fade');
            document.body.style.removeProperty('--bg-prev');
            busy = false;
        }, 600);
    }

    link.addEventListener('click', function (e) {
        e.preventDefault();
        if (busy) return;
        busy = true;
        var next = root.getAttribute('color-mode') === 'dark' ? 'light' : 'dark';
        var d = new Date();
        d.setTime(d.getTime() + 31536000000);
        document.cookie = 'cmode=' + next + ';path=/;expires=' + d.toUTCString();
        var calm = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
        if (!calm && typeof document.startViewTransition === 'function') {
            holdNav();
            document.startViewTransition(function () { flip(next); }).finished
                .then(function () { busy = false; }, function () { busy = false; });
            window.setTimeout(function () { busy = false; }, 1500);
        } else {
            fadeFallback(next);
        }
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
