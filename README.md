# Yuyou'blog — Dynamic Classic ASP Blog

**English** | [简体中文](README.zh-CN.md)

> **Runtime requirement:** This is a Classic ASP application and requires **Windows + IIS** with the ASP role service enabled. It cannot run on GitHub Pages, Vercel, Netlify, Linux, or macOS. After cloning, follow the [Deployment](#deployment-iis-single-site) section to run it locally in IIS.

A fully dynamic Classic ASP (VBScript) blog. Every page is rendered from a locally prebuilt data cache. There is **no Node.js, database, admin panel, or client-side framework**. After changing posts, moments, or configuration, run one cache-build command; incoming requests no longer read and parse every content file.

The repository root is also the IIS site root. It contains the application, content, `build-cache.vbs` for local data builds, and `setup-iis.vbs` for IIS deployment.

## Project Structure

```text
.
├── build-cache.vbs       # Build the local data cache
├── setup-iis.vbs         # One-command IIS deployment (run as administrator)
├── global.asa            # Application start hook (pre-warms the data cache)
├── asp/                  # Classic ASP pages and their includes
│   ├── index.asp         # Home page with server-side pagination (?page=N)
│   ├── post.asp          # Post detail (?f=<filename>, whitelist validated)
│   ├── archives.asp      # Archives, optionally filtered by ?year=YYYY
│   ├── category.asp      # Posts by category (?name=<UTF-8 encoded>)
│   ├── taglist.asp       # Posts by tag (?name=<UTF-8 encoded>)
│   ├── tagcloud.asp      # Tag cloud
│   ├── search.asp        # Server-side full-text search (?q=<UTF-8 encoded>)
│   ├── links.asp         # Friend links from config.ini [links.N]
│   ├── moments.asp       # Social-style moments feed
│   ├── notfound.asp      # Informational 404 page
│   ├── comment.asp       # Comment submission (POST, writes to the pending queue)
│   ├── review.asp        # Moderation: passphrase login, approve / delete / reply / public reply
│   └── inc/
│       ├── common.asp    # Request initialization and shared helpers
│       ├── data.asp      # VBScript data layer shared by builder and runtime
│       ├── comments.asp  # Comment store: pending queue, review, escaping, throttling
│       ├── cards.asp     # Rendering helpers and filters
│       └── head/header/leftbar/rightbar/footer.asp
├── config.ini            # Site configuration (UTF-8 without BOM)
├── web.config            # IIS default document, 404 page and access restrictions
├── comments/             # Comment data: <post>.txt approved + pending/<post>.txt waiting, git-ignored
├── content/posts/        # Posts: front matter + HTML body
├── content/moments/      # Moments: front matter + plain-text body
├── css/ img/             # Static assets
└── ueditor/              # Images embedded in post bodies
```

`asp/inc/site-cache.dat` is a generated build artifact and is intentionally ignored by Git.

## Build the Data Cache

After changing posts, moments, or `config.ini`, run this command from the repository root:

```text
cscript //nologo build-cache.vbs
```

- **Prerequisite:** `cscript` is included with Windows Script Host; Node.js and other dependencies are not required.
- **Path resolution:** The script derives the site root from its own location, so it can also be invoked by absolute path:
  ```text
  cscript //nologo "F:\Yuyou-blog-static\public\build-cache.vbs"
  ```
- **Build process:** Reuses `asp/inc/data.asp` to load content, parse front matter, sort and aggregate data, serialize the cache, and verify it by reading it back.
- **Output:** `asp/inc/site-cache.dat`.
- **Success:** Prints `Cache built: <path>` and `Payload chars: <count>`, then exits with code `0`.
- **Failure:** Prints `Build failed - ...` and exits nonzero. The previous cache is preserved.
- **Activation:** Refresh the browser after a successful build; IIS does not need to be restarted. Until then, the site continues serving the previous cache. A missing or invalid cache produces an explicit error rather than a request-time rebuild.

Rebuild after adding, editing, or deleting files under `content/posts/` or `content/moments/`, or after changing `config.ini`.

## Page URLs

| Page | URL |
|---|---|
| Home | `/` (`?page=N`; page 1 has no parameter) |
| Post | `/post.asp?f=<filename>` |
| Archives | `/archives.asp` (`?year=YYYY`) |
| Tag cloud | `/tagcloud.asp` |
| Tag list | `/taglist.asp?name=<UTF-8 encoded>` |
| Category list | `/category.asp?name=<UTF-8 encoded>` |
| Search | `/search.asp?q=<UTF-8 encoded>` |
| Friend links | `/links.asp` |
| Moments | `/moments.asp` (`?page=N`) |

Public URLs are decoupled from the filesystem: pages live in `asp/`, while a URL Rewrite rule in `web.config` rewrites root-level `/<page>.asp` to `asp/<page>.asp` in-process, so the address bar never shows `/asp/`. `/index.asp` 301-redirects to `/`.

## Deployment (IIS, Single Site)

Install the IIS **ASP** role service first: Server Manager → Add Roles and Features → Web Server (IIS) → Application Development → **ASP**.

Also install the **URL Rewrite** module (`web.config` uses a `<rewrite>` block; without the module the site answers 500.19): https://www.iis.net/downloads/microsoft/url-rewrite

Run the deployment script from an **elevated** command prompt:

```text
cscript //nologo setup-iis.vbs [port] [siteName]
```

Defaults are port `8080` and site name `YuyouBlog`. The script builds the cache, enables Classic ASP, recreates the named IIS site, and recycles the application pool.

Manual alternative:

```text
cscript //nologo build-cache.vbs
%windir%\System32\inetsrv\appcmd.exe add site /name:YuyouBlog /path:"F:\Yuyou-blog-static\public" /port:8080
```

Important details:

- Point the site's physical path at the repository root. On the current machine this is `F:\Yuyou-blog-static\public`.
- The script sets `HKLM\SOFTWARE\Microsoft\InetStp\ASP\EnableASP = 1` for IIS 7.5+.
- `.asp` is handled by IIS's global `asp.dll` mapping; `web.config` does not register another handler.
- `web.config` disables directory browsing and blocks direct access to `/inc`, `/content`, `/_prewarm.asp`, `config.ini`, and source `*.html` files.
- ASP requests do not write to disk. Only the local builder and deployment script generate the cache.

## Add or Edit a Post

Create or edit `content/posts/<date>-<slug>.html` using **UTF-8 without BOM**, then run `cscript //nologo build-cache.vbs`.

```html
---
id: 83
title: "My new post"
date: 2026-11-06
category: Technology
tags: Vue,TypeScript
brief: "A short summary"
cover: img/my-cover.jpg
slug: my-new-post
---
<p>HTML body...</p>
```

| Field | Required | Description |
|---|---|---|
| `title` | Yes | Post title; HTML-escaped during rendering |
| `date` | Yes | `YYYY-MM-DD`; controls ordering |
| `category` | No | New categories are added automatically |
| `tags` | No | Comma-separated; the first tag appears on the card |
| `brief` | No | Summary shown on list pages |
| `cover` | No | Cover image relative to the site root |
| `slug` | No | Optional URL fragment |
| `id` | No | Used to order posts sharing the same date |

At runtime, local body-image paths such as `img/...` and `ueditor/...` are rewritten to valid relative URLs. External image URLs are preserved.

## Comments (no database, held for review)

Every post page carries a comment section built on plain ASP + files: no database, no JavaScript.

- **Two-step storage**: a new comment lands in `comments/pending/<post-filename>.txt`; only after it is approved does it move into `comments/<post-filename>.txt` and show up on the post. Both files are UTF-16LE, fields separated by `Chr(31)` and records by `Chr(30)`, so commas, pipes, quotes and line breaks inside a comment never break the parse.
- **Fields**: `time · nickname · site · body · email · reply time · reply body`. New fields are always appended at the end, so records written by earlier versions still render; email is only ever shown on the review page, never on a post.
- **Submit**: a native form POSTs to `/comment.asp`; the server validates, appends to pending, then 302s back to `post.asp?f=<filename>&cok=1#comments` (PRG, so a refresh never resubmits) with a "waiting for review" notice.
- **Review**: open `/asp/review.asp` and enter the passphrase from `config.ini` `[admin] reviewKey`. A successful login mints a random session id kept in `comments/_rev.txt`; the cookie carries only that id (7 days, HttpOnly, SameSite=Strict, Secure over HTTPS) and logout revokes it immediately. Five wrong attempts from one address trigger a 10-minute cool-down. The page is split into Pending and Published; only pending entries can be approved. Both can be deleted, and Reply opens a `mailto:` link with the recipient and `Re: <post title>` prefilled and the original comment quoted.
- **Public reply**: every entry has a collapsed "public reply" box. What you save there goes into the same record and renders right under that comment for every visitor (left rule + your `yuyou` name); you can write it while the comment is still pending and it appears together with the approval. Save it empty to remove the reply.
- **Validation**: nickname 1–24 chars, body 2–2000 chars, site optional (≤120 chars, must start with `http://` or `https://`), email optional (≤100 chars, needs `@` and `.`, and must not contain `? & = # % / \ " ' < > ( ) , ; : |` — those would open a new parameter in the `mailto:` reply link and rewrite its subject or body). The `f` slug must be a post the content builder actually loaded, so a made-up filename cannot create a comment file. Three anti-spam layers: a hidden honeypot field, a 3-second to 2-hour submit window, and a 20-second per-IP throttle. The review queue is capped at 100 entries per post and 1 MB for the folder.
- **Safety**: body, nickname, site and the author reply are escaped on output (`& < > "`), newlines become `<br />`, and no HTML is accepted; site links are only rendered for `http`/`https`; `Chr(30)`/`Chr(31)` are stripped before a record is written, so a crafted body cannot forge extra records; file names go through the `C_BadSlug` whitelist; `comments` and `config.ini` are blocked by IIS `hiddenSegments` (404); every response carries `X-Content-Type-Options: nosniff`, `X-Frame-Options: SAMEORIGIN` and `Referrer-Policy: strict-origin-when-cross-origin`.
- **Permissions**: `comments` (and the `pending` folder inside it) must be writable by the IIS app-pool identity. `setup-iis.vbs` creates the folder and grants it automatically; for a manual deployment run:
  ```text
  icacls "F:\Yuyou-blog-static\public\comments" /grant "IIS_IUSRS:(OI)(CI)M"
  ```
- **Backup / reset**: copy the whole `comments` folder to back up (approved and pending both live there); delete one `.txt` to clear that post's comments. The folder is git-ignored.
- **Cache**: comments are read from disk on every request and are not part of `site-cache.dat`; editing the comment strings in `config.ini` still requires a cache rebuild. The `[admin]` section never enters the cache, so changing the passphrase needs no rebuild.

## Add a Moment

Create an `.html` file under `content/moments/` using **UTF-8 without BOM**, then rebuild the cache.

```html
---
date: 2026-11-17 08:05
image: img/example.jpg
---
Plain-text moment body. Line breaks are preserved and HTML-sensitive characters are escaped.
```

- `date` is required: `YYYY-MM-DD HH:MM`; the time portion is optional.
- `image` is optional. Separate multiple images with commas. Up to nine tiles are displayed; additional images are available through the lightbox.
- Files beginning with `_` or `.` are ignored, including `_template.html`.
- Moments are sorted newest first. `[site]momentsPerPage` controls feed pagination.

## Site Configuration

Edit `config.ini` using **UTF-8 without BOM**, then rebuild the cache.

- `[site]`: title, subtitle, author, avatar, page sizes, recent-post count, category order, and uncategorized label
  - `trustProxy`: set to `1` only when a reverse proxy or CDN sits in front of IIS and writes `X-Forwarded-For`. Behind plain IIS it must stay `0`, otherwise the comment throttle can be skipped with a forged header.
- `[footer]`: copyright and footer text
- `[ui]`: interface text and runtime placeholders such as `{type}`, `{name}`, `{n}`, and `{kw}`
- `[links.N]`: friend links with `name`, `url`, and `avatar`; numbering starts at 1

## Encoding Rules

| File type | Encoding |
|---|---|
| `*.asp` under `asp/` | **ASCII only**; Chinese text comes from `config.ini [ui]` and content files |
| `config.ini`, `content/posts/*.html`, `content/moments/*.html` | **UTF-8 without BOM** |
| HTTP output | **UTF-8** via `Response.CodePage=65001` and `Response.Charset=utf-8` |

## IIS-Specific Constraints

These behaviors were verified on the current IIS 10 installation. Preserve the existing workarounds when modifying the application:

1. **Variable names must not begin with an underscore.** Names such as `Dim _x` cause compilation error `800a0408`; internal variables use the `x_` prefix instead.
2. **`Request.CodePage` is not readable or writable** (`800a01b6`). Query strings are read from `ServerVariables("QUERY_STRING")` and decoded with the custom `Utf8UrlDecode` implementation in `asp/inc/common.asp`.
3. **`Server.MapPath("")` fails with `ASP 0171` on paths containing Chinese characters or spaces.** Normal requests use `ServerVariables("APPL_PHYSICAL_PATH")`; `_prewarm.asp` uses `Server.MapPath("/")` because `Request` is unavailable during `Application_OnStart`.
4. **`<location><handlers><clear/></handlers></location>` causes `500.19`.** Access restrictions therefore use `requestFiltering/hiddenSegments` in `web.config`.
5. **`httpErrors` with `responseMode="ExecuteURL"` does not activate `notfound.asp`.** Configure the site's 404 error page manually in IIS if a custom error page is required.

## Security

- No database, administrator panel, or login endpoint.
- Direct downloads of configuration and source content are blocked; directory browsing is disabled.
- `post.asp?f=` accepts only filenames present in the loaded post whitelist.
- Literal `<%` sequences in post bodies are escaped before rendering.

## License

Released under the [MIT License](LICENSE).
