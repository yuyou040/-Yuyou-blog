/* 动态版主脚本：导航高亮 / 夜间模式 / 回到顶部 / 日期 / 懒加载 */
$(function () {
    // 动态站所有页面都在站点根，无子目录
    var basePath = '';

    // 顶部日期（原 asp/date.asp 的静态替代：公历 + 星期）
    var d = new Date();
    var weekNames = ['星期日', '星期一', '星期二', '星期三', '星期四', '星期五', '星期六'];
    var mm = d.getMonth() + 1, dd = d.getDate();
    $('#dates').text(
        d.getFullYear() + '年' + (mm < 10 ? '0' + mm : mm) + '月' + (dd < 10 ? '0' + dd : dd) + '日 ' + weekNames[d.getDay()]
    );

    // 导航高亮（按当前路径，动态 .asp 版）
    var path = location.pathname.toLowerCase();
    var active = '';
    if (path.indexOf('/archives.asp') === 0) active = 'archives';
    else if (path.indexOf('/tags.asp') === 0 || path.indexOf('/tag.asp') === 0) active = 'tags';
    else if (path.indexOf('/links.asp') === 0) active = 'links';
    else if (path.indexOf('/moments.asp') === 0) active = 'moments';
    else if (path.indexOf('/post.asp') === -1 && path.indexOf('/search.asp') === -1) active = 'home';
    if (active) {
        $('.daohang_a ul li[data-nav="' + active + '"]').addClass('active');
    }

    // 自适应：窄屏（<1101px）用 zoom 等比缩放 1200px 固定布局
    // zoom 参与布局计算，缩放后滚动条大小正确（transform:scale 做不到）
    var fitViewport = function () {
        var w = document.documentElement.clientWidth;
        document.body.style.zoom = w < 1101 ? String(w / 1200) : '';
    };
    fitViewport();
    $(window).on('resize', fitViewport);

    // 夜间模式切换（移植自原 index.js）
    function applyTheme(mode) {
        document.documentElement.setAttribute('color-mode', mode);
        localStorage.setItem('color-mode', mode);
        $('body').css({
            'background': 'url(' + basePath + 'img/' + (mode === 'dark' ? 'bg2.jpg' : 'bg.jpg') + ')',
            'transition': '0.4s'
        });
    }
    var saved = localStorage.getItem('color-mode');
    if (saved) {
        applyTheme(saved);
    } else {
        applyTheme('light');
    }
    $('.theme-toggle').on('click', function () {
        var cur = $('html').attr('color-mode') || 'light';
        applyTheme(cur === 'dark' ? 'light' : 'dark');
    });

    // 搜索入口
    $('.nav-search').on('click', function () {
        window.location.href = basePath + 'search.asp';
    });

    // 懒加载
    $('img').lazyload();

    // 回到顶部
    $(window).scroll(function () {
        $('.backtop').toggle($(window).scrollTop() >= 500);
    });
    $('.backtop').click(function () {
        $('body,html').animate({ scrollTop: 0 }, 500);
    });
});
