/* 动态页图片灯箱（模态框大图浏览）
   - 点击九宫格任意一格：从该图开始浏览同一条动态的全部图片
   - 点击「查看更多」角标：从第 10 张开始浏览（可前后翻页查看全部）
   - 背景 / × 关闭；← → 键盘翻页；Esc 关闭
   依赖：页面已定义 DONGTAI_IMAGES（data-idx -> 图片 URL 数组） */
$(function () {
    var $box = $('#lightbox'), $img = $('#lightboxImg');
    var list = [], cur = 0;

    function show() {
        if (!list.length) return;
        $img.attr('src', list[cur]);
        $('#lightboxCount').text((cur + 1) + ' / ' + list.length);
        $('#lightboxPrev').toggle(list.length > 1 && cur > 0);
        $('#lightboxNext').toggle(list.length > 1 && cur < list.length - 1);
    }

    function open(urls, i) {
        list = urls || [];
        cur = i;
        if (cur < 0) cur = 0;
        if (cur > list.length - 1) cur = list.length - 1;
        $box.addClass('on');
        $('body').css('overflow', 'hidden');
        show();
    }

    function close() {
        $box.removeClass('on');
        $img.removeAttr('src');
        $('body').css('overflow', '');
    }

    function step(d) {
        var n = cur + d;
        if (n >= 0 && n < list.length) {
            cur = n;
            show();
        }
    }

    function urlsOf($el) {
        return DONGTAI_IMAGES[+ $el.closest('.dongtai_item').attr('data-idx')] || [];
    }

    // 点击格子 -> 大图（从当前格开始）
    $('#center_bar').on('click', '.dongtai_cell', function (e) {
        e.stopPropagation();
        var urls = urlsOf($(this));
        if (urls.length) open(urls, $(this).index('.dongtai_cell'));
    });

    // 点击「查看更多」-> 从第 10 张开始
    $('#center_bar').on('click', '.dongtai_more', function (e) {
        e.stopPropagation();
        var urls = urlsOf($(this));
        if (urls.length) open(urls, 9);
    });

    $('#lightboxClose').on('click', function (e) {
        e.stopPropagation();
        close();
    });
    $('#lightboxPrev').on('click', function (e) {
        e.stopPropagation();
        step(-1);
    });
    $('#lightboxNext').on('click', function (e) {
        e.stopPropagation();
        step(1);
    });
    // 点背景关闭（点图片/按钮不关闭）
    $box.on('click', function (e) {
        if (e.target === this) close();
    });
    $(document).on('keydown', function (e) {
        if (!$box.hasClass('on')) return;
        if (e.which === 27) close();
        else if (e.which === 39) step(1);
        else if (e.which === 37) step(-1);
    });
});
