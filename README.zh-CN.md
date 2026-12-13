# Yuyou'blog（动态 Classic ASP 版）

**[English](README.md)** | 简体中文

> **部署环境**：本项目为 Classic ASP 站点，需要 **Windows + IIS**（启用 ASP 组件）。不支持 GitHub Pages、Vercel、Netlify 等静态托管平台，也不支持 Linux/macOS。Clone 后请按下方「部署」章节的步骤在本机 IIS 上运行。

纯**动态** Classic ASP（VBScript）博客：每个页面都是实时 `.asp`，服务端基于本地预构建的数据缓存渲染。**无 Node、无数据库、无后台**；文章、动态或配置更新后需运行一次缓存构建命令，请求端不再读取和解析全部内容文件。

由原纯静态构建版（`build.vbs` + `themes/` 模板 → 静态文件）改造而来。当前仓库根目录就是 IIS 站点根，并包含 `build-cache.vbs`（本地数据构建）与 `setup-iis.vbs`（IIS 部署）。

## 目录结构（仓库根目录即 IIS 站点根）

```text
.
├── build-cache.vbs      # 本地数据缓存构建
├── setup-iis.vbs        # IIS 一键部署（管理员运行）
├── global.asa           # 应用启动钩子（预热数据缓存）
├── asp/                 # 全部 Classic ASP 页面与 include
│   ├── index.asp        # 首页（服务端分页 ?page=N，每页 [site]perPage 篇）
│   ├── post.asp         # 文章详情（?f=<文件名>，白名单校验，正文图片自动改相对路径）
│   ├── archives.asp     # 归档（?year=YYYY 分年；缺省全部，按年倒序）
│   ├── category.asp     # 分类列表（?name=<UTF-8 编码>）
│   ├── taglist.asp      # 标签列表（?name=<UTF-8 编码>）
│   ├── tagcloud.asp     # 标签云（随机字号/配色）
│   ├── search.asp       # 服务端全文搜索（?q=<UTF-8 编码>，标题/简介/标签/正文）
│   ├── links.asp        # 友链（config.ini [links.N]）
│   ├── moments.asp      # 动态（朋友圈风格短动态流，数据来自 content/moments/）
│   ├── notfound.asp     # 404 页
│   ├── comment.asp      # 评论提交（POST 校验后写入待审队列）
│   ├── review.asp       # 评论审核（口令登录 / 通过 / 删除 / 公开回复 / mailto 回信）
│   └── inc/
│       ├── common.asp   # 站点初始化（每请求一次）+ 公共助手（uiGet/URL/编码等）
│       ├── data.asp     # 纯 VBScript 数据层（构建器与 ASP 运行时共用）
│       ├── comments.asp # 评论存储（待审队列 / 审核 / 转义 / 限频 / POST 解析）
│       ├── site-cache.dat # 本地构建生成的完整数据缓存（不要手改）
│       ├── cards.asp    # 渲染函数（卡片/分页/左右栏/标签云…）+ 过滤函数
│       └── head/header/leftbar/rightbar/footer.asp  # 布局公共块
├── config.ini           # 站点配置（UTF-8 无 BOM）
├── web.config           # IIS 站点配置（默认文档 / 禁下载 / 禁目录浏览）
├── comments/            # 评论数据（正式 <文章>.txt + 待审 pending/<文章>.txt，不进仓库）
├── content/posts/       # 文章源文件（front matter + HTML 正文，UTF-8 无 BOM）
├── content/moments/     # 动态源文件（front matter + 短文本正文，UTF-8 无 BOM）
├── css/ img/            # 静态资源
└── ueditor/             # 正文内嵌图片
```

## 本地数据构建

文章、动态、`config.ini` 等内容更新后，在仓库根目录运行：

```text
cscript //nologo build-cache.vbs
```

- **前置**：`cscript` 是 Windows 自带的 Windows Script Host，无需安装 Node 或其他工具。
- **执行位置**：在仓库根目录（即 IIS 站点目录）执行；脚本通过自身位置推导路径，也可用绝对路径调用：
  ```text
  cscript //nologo "F:\Yuyou-blog-static\public\build-cache.vbs"
  ```
- **构建内容**：复用 `asp/inc/data.asp`，完成内容读取、front matter 解析、排序、统计、序列化及回读校验，生成 `asp/inc/site-cache.dat`。
- **成功输出**：打印 `Cache built: <路径>` 与 `Payload chars: <数量>`，退出码 `0`。
- **失败处理**：打印 `Build failed - ...` 并返回非零退出码；旧缓存保留，站点不受影响。
- **生效方式**：构建完成后**刷新浏览器即可看到更新，无需重启 IIS**。ASP 请求只检查并载入缓存文件；**未重新构建前，站点会继续使用旧缓存**；缓存缺失或损坏时页面会明确报错，不会在请求中自动重建。
- **需重新构建的场景**：新增/修改/删除 `content/posts/`、`content/moments/` 下的文件，或修改 `config.ini`。

## 页面 URL 约定

| 页面 | URL |
|---|---|
| 首页 | `/`（`?page=N` 翻页，第 1 页无参数） |
| 文章 | `/post.asp?f=<文件名>` |
| 归档 | `/archives.asp`（`?year=YYYY`） |
| 标签云 | `/tagcloud.asp` |
| 标签列表 | `/taglist.asp?name=<UTF-8 编码>` |
| 分类列表 | `/category.asp?name=<UTF-8 编码>` |
| 搜索 | `/search.asp?q=<UTF-8 编码>` |
| 友链 | `/links.asp` |
| 动态 | `/moments.asp`（`?page=N` 分页，每页 `[site]momentsPerPage` 条） |

公开 URL 与物理目录分离：页面文件在 `asp/` 下，`web.config` 里的 URL Rewrite 规则把根级 `/<页面>.asp` 在进程内重写到 `asp/<页面>.asp`，因此地址栏不会出现 `/asp/`；`/index.asp` 会 301 到 `/`。

## 部署（IIS，单站点）

前置：IIS 已安装 **ASP 角色服务**（服务器管理器 → 添加角色和功能 → IIS → 开发工具 → **ASP**）。

另外必须安装 **URL Rewrite** 模块（`web.config` 用了 `<rewrite>` 段，缺模块整站会 500.19）：https://www.iis.net/downloads/microsoft/url-rewrite

```text
# 管理员命令行：一键部署（会先自动构建缓存，再建站点）
cscript //nologo setup-iis.vbs [端口] [站点名]

# 或手动执行（端口自定）：
cscript //nologo build-cache.vbs
%windir%\System32\inetsrv\appcmd.exe add site /name:YuyouBlog /path:"F:\Yuyou-blog-static\public" /port:8080
```

> 部署脚本需以管理员身份运行（右键命令提示符 → 以管理员身份运行）。`cscript` 为 Windows 自带，无需 PowerShell 执行策略放行。

要点：
- 站点物理路径指向仓库根目录（本机当前为 `F:\Yuyou-blog-static\public`）。
- Classic ASP 默认在 IIS 7.5+ 被禁用，需开关 `HKLM\SOFTWARE\Microsoft\InetStp\ASP\EnableASP = 1` 并回收应用池（脚本已处理）。
- `.asp` 由 IIS **全局** `asp.dll` 处理器执行，`web.config` 无需再注册 handler。
- `web.config`：默认文档 `asp/index.asp`（并把 `index.asp` 也列为默认文档，使 `/asp/` 直接打开首页）；`httpErrors` 把 404 交给 `asp/notfound.asp`，该页会把旧的根路径（`/index.asp`、`/post.asp?f=…` 等）301 到 `/asp/` 下同名页，其余请求仍返回真正的 404 状态；禁目录浏览；禁 `config.ini` / `*.html`（文章源）直接下载；用 `requestFiltering/hiddenSegments` 禁 `/asp/inc`、`/content`、`/asp/_prewarm.asp` 直接访问，生成的 `asp/inc/site-cache.dat` 因此也无法通过 URL 下载。
- ASP 运行时不写盘；只有本地构建器和部署脚本会生成缓存文件。

## 新增 / 修改文章

编辑 `content/posts/<日期>-<slug>.html`（**UTF-8 无 BOM**）。**保存后执行 `cscript //nologo build-cache.vbs` 更新站点**。

```html
---
id: 83
title: "我的新文章"
date: 2026-11-06
category: 技术向
tags: Vue,TypeScript
brief: "一句话简介"
cover: img/my-cover.jpg
slug: my-new-post
---
<p>正文 HTML……（可用任意编辑器写，或从 UEditor 导出粘贴）</p>
```

| 字段 | 必填 | 说明 |
|---|---|---|
| `title` | 是 | 标题（自动 HTML 转义，可放心用引号/尖括号） |
| `date` | 是 | `YYYY-MM-DD`，决定排序与文件名 |
| `category` | 否 | 分类；新分类自动追加 |
| `tags` | 否 | 逗号分隔，第一个作为卡片上的主标签 |
| `brief` | 否 | 列表页简介（换行折叠为空格） |
| `cover` | 否 | 封面图，相对站点根（`img/...`） |
| `slug` | 否 | URL 片段，缺省从 title 生成 |
| `id` | 否 | 存档用；同日期文章按 id 降序 |

正文图片（运行时自动处理）：`img/...`、`ueditor/...`、旧绝对路径 → 改写为当前页正确的相对路径；外链保持原样。

## 评论（无数据库，先审后显）

文章页底部自带评论区，纯 ASP + 文件，不需要数据库、不需要 JavaScript：

- **两步存储**：新评论先写入 `comments/pending/<文章文件名>.txt`，审核通过后才移入 `comments/<文章文件名>.txt` 并显示在文章页。两个文件都是 UTF-16LE，字段以 `Chr(31)` 分隔、记录以 `Chr(30)` 分隔，所以正文里的逗号、竖线、引号、换行都不会破坏解析。
- **字段**：`时间 · 昵称 · 网站 · 正文 · 邮箱 · 回复时间 · 回复正文`。新字段一律追加在尾部，四列、五列时期的旧记录照常渲染；邮箱只在审核页可见，文章页永不输出。
- **提交**：原生表单 POST 到 `/comment.asp`，服务端校验后写入 pending，再 302 回 `post.asp?f=<文件名>&cok=1#comments`（PRG 模式，刷新页面不会重复提交），页面上会提示"待审核"。
- **审核**：打开 `/asp/review.asp`，输入 `config.ini` 里 `[admin] reviewKey` 的口令。登录成功后服务端签发一个随机会话号（存在 `comments/_rev.txt`），cookie 里只有这个随机值，7 天有效，点「退出」立即吊销；同一地址连续输错 5 次锁 10 分钟。页面分「待审」「已发布」两区，待审条目才能「通过」；两区都可「删除」或「回信」——回信是 `mailto:` 链接，收件人与 `Re: 文章标题` 已预填，正文引用原评论。
- **公开回复**：每条评论下面有一个折叠的「公开回复」框，写进去的文字存进同一条记录，并显示在该评论正文下方（左侧竖线 + yuyou 标签），所有访客可见；待审阶段也能先写，通过后一起出现。重新打开留空保存即删除该回复。
- **校验**：昵称 1–24 字，正文 2–2000 字，网址可选（≤120 字且须以 `http://` / `https://` 开头），邮箱可选（≤100 字，需含 `@` 与 `.`，且不得包含 `? & = # % / \ " ' < > ( ) , ; : |`——这些字符会在 `mailto:` 里另起参数，改写回信的主题或正文）。`f` 必须是内容构建时实际载入的文章，不能凭空编一个文件名。另有隐藏蜜罐字段、3 秒–2 小时时间窗、同 IP 20 秒限频三道防刷；待审队列单篇上限 100 条、整个目录 1 MB，超过即拒绝。
- **安全**：评论正文、昵称、网址、站长回复在输出时统一转义（`& < > "`），正文里的换行转 `<br />`，不接受任何 HTML；网址只允许 `http`/`https`，其他协议不渲染成链接；写入前剥掉 `Chr(30)`/`Chr(31)`，伪造不出额外记录；文件名走 `C_BadSlug` 白名单校验，`..`、斜杠、冒号等一律拒绝；`comments` 与 `config.ini` 由 IIS `hiddenSegments` 挡住，直接访问是 404；全站响应带 `X-Content-Type-Options: nosniff`、`X-Frame-Options: SAMEORIGIN`、`Referrer-Policy: strict-origin-when-cross-origin`。
- **权限**：`comments`（及其下的 `pending`）必须对 IIS 应用池身份可写。`setup-iis.vbs` 会自动创建该目录并授予 `IIS_IUSRS` 修改权限；手工部署时执行：
  ```text
  icacls "F:\Yuyou-blog-static\public\comments" /grant "IIS_IUSRS:(OI)(CI)M"
  ```
- **备份 / 清理**：整个 `comments` 目录复制即完成备份（正式与待审都在里面）；删掉某个 `.txt` 即清空该文章的评论。该目录已写入 `.gitignore`，评论不会进仓库。
- **缓存**：评论是每次请求实时读文件的，不参与 `site-cache.dat`；但改 `config.ini` 里的评论文案（`cTitle`/`cMail`…）之后仍需重建缓存。`[admin]` 段不进缓存，改口令无需重建。

## 新增动态

在 `content/moments/` 下新建一个 `.html`（**UTF-8 无 BOM**），保存后执行 `cscript //nologo build-cache.vbs` 重新构建：

```html
---
date: 2026-11-17 08:05
image: img/xxx.jpg
---
动态正文（纯文本，换行保留；`<` 等字符自动转义）
```

- `date` 必填，`YYYY-MM-DD HH:MM`（`HH:MM` 可省略）；时间显示为「今天/昨天 + 时分」或「日期 + 时分」
- `image` 可选，多张图用英文逗号分隔（相对站点根 `img/...`），最多展示 9 张：1 张大图 / 2 张并排 / 3~9 张九宫格，超过 9 张第 9 格显示「查看更多」
- 文件名以 `_` 或 `.` 开头的会被忽略（`_template.html` 即模板）
- 动态按 `date` 倒序排列；列表分页 `?page=N`，每页条数由 `[site]momentsPerPage` 控制（缺省 10）；首页/侧栏统计不受动态影响

## 修改站点配置

编辑 `config.ini`（**UTF-8 无 BOM**），保存后执行 `cscript //nologo build-cache.vbs` 重新构建：
- `[site]` 标题/副标题/作者/头像/`perPage`/`recentCount`/`momentsPerPage`（动态页每页条数）/`categoryOrder`（`|` 分隔）/`uncategorized`/`trustProxy`
  - `trustProxy` 只在站点前面套了反向代理或 CDN 时设为 `1`（此时由代理写 `X-Forwarded-For`）。直连 IIS 时必须保持 `0`，否则评论限频可以被伪造的请求头绕过。
- `[footer]` 底栏版权与动力说明
- `[ui]` 全部中文文案（占位符 `{type}`/`{name}`/`{n}`/`{kw}` 运行时替换）
- `[links.N]` 友链（`name`/`url`/`avatar`，N 从 1 连续编号，可增删）

## 编码约定（重要）

| 文件 | 编码 |
|---|---|
| `asp/` 下的 `*.asp` | **纯 ASCII**（代码全英文；中文一律来自 `config.ini [ui]` 与 `content/posts`） |
| `config.ini` / `content/posts/*.html` | **UTF-8 无 BOM** |
| HTTP 输出 | **UTF-8**（页面内设 `Response.CodePage=65001` + `Response.Charset=utf-8`） |

## 本 IIS 环境实测的运行时约束（重要）

以下为本机 IIS 10 实测踩坑，代码已按此规避，改动时请保留：

1. **变量名不能以下划线开头** —— `Dim _x` / `Dim __x` 触发编译错误 `800a0408`（Invalid character）。内部变量统一用 `x_` 前缀（如 `x_fso`），`g_*`（全局）、`D_*`（数据层函数）不受影响。
2. **`Request.CodePage` 不可读写**（`800a01b6`）—— 查询参数不依赖它，改为从 `ServerVariables("QUERY_STRING")` 取原始串，用 `Utf8UrlDecode`（`asp/inc/common.asp`，纯 VBScript 位运算）手工 UTF-8 解码；`Response.CodePage` 正常可用。
3. **`Server.MapPath("")` 在含中文/空格路径上报 `ASP 0171`** —— 页面内站点根改用 `ServerVariables("APPL_PHYSICAL_PATH")`；`_prewarm.asp` 在 `Application_OnStart` 中无 `Request`，改用 `Server.MapPath("/")`（该写法可用）。
4. **`<location><handlers><clear/></handlers></location>` 触发 `500.19`** —— 故不使用 location 块；`asp/inc/`、`content/`、`asp/_prewarm.asp` 改由 `web.config` 的 `requestFiltering/hiddenSegments` 拦截（实测返回 404），`*.ini`/`*.html` 另由 MIME 移除拦截。
5. **`httpErrors` 的 `responseMode="ExecuteURL"` 未生效** —— 404 现为 IIS 默认页；如需自定义 404，可在 IIS 站点「错误页」手动将 404 指向 `/notfound.asp`。

## 安全

- 无数据库、无后台、无登录页；内容直接编辑 `content/posts/`。
- `*.ini` / `*.html`（文章源）禁直接下载；目录浏览关闭。
- `post.asp?f=` 走白名单（`FindPostByFile` 只接受已加载的文章文件名），不解析任意路径。
- 正文渲染前对字面 `<%` 转义，防注入执行。
