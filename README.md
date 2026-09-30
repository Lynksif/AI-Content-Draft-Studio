# AI Content Draft Studio

Nhập **từ khóa + yêu cầu**, AI viết bài WordPress chuẩn SEO và lưu thành **bản nháp** để bạn duyệt.
AI tự làm các bước: tìm internal link, chấm điểm on-page, tạo ảnh bìa, lưu Schema và meta SEO, gắn Category.

AI chạy ngay trên máy bạn (Codex, Claude Code, VS Code…) bằng gói tài khoản sẵn có, nên WordPress **không cần API key AI**.

```
Codex / Claude Code / VS Code
        │  MCP (tool aicds_*)
        ▼
aicds  (chạy trên máy bạn, mật khẩu lưu trong Keyring/Keychain/DPAPI)
        │  HTTPS + Application Password
        ▼
WordPress + plugin "AI Content Draft Studio"  →  /wp-json/aicds/v1  (chỉ tạo bản nháp)
```

## Mục lục

1. [Cấu trúc repo](#1-cấu-trúc-repo)
2. [Yêu cầu](#2-yêu-cầu)
3. [Cài plugin WordPress](#3-cài-plugin-wordpress)
4. [Tạo tài khoản cho AI](#4-tạo-tài-khoản-cho-ai--application-password)
5. [Cài trên máy tính](#5-cài-trên-máy-tính)
6. [Thêm website](#6-thêm-website)
7. [Kết nối AI client](#7-kết-nối-ai-client)
8. [Cấu hình theo dự án](#8-cấu-hình-theo-dự-án)
9. [Cách dùng](#9-cách-dùng)
10. [Chạy song song với connector khác](#10-chạy-song-song-với-connector-khác)
11. [Bảo mật](#11-bảo-mật)
12. [Cập nhật và gỡ cài đặt](#12-cập-nhật-và-gỡ-cài-đặt)
13. [Xử lý sự cố](#13-xử-lý-sự-cố)
14. [Đóng gói và phát hành](#14-đóng-gói-và-phát-hành)

---

## 1. Cấu trúc repo

```
.
├── wordpress-plugin/ai-content-draft-studio/   # Plugin WordPress (PHP)
├── agent/                                      # Cài trên máy: MCP server, skill, lệnh aicds
│   ├── INSTALL.sh            (Linux/macOS)
│   ├── INSTALL-WINDOWS.ps1   (Windows)
│   ├── UNINSTALL.sh
│   ├── plugins/ai-content-draft-studio/        # MCP server + skill (Codex plugin)
│   ├── .agents/plugins/marketplace.json        # Codex marketplace "aicds-local"
│   └── templates/            (.aicds.json, AGENTS.md, vscode-mcp.json)
├── scripts/build-release.sh  # Đóng gói 2 file zip vào dist/
├── docs/                     # Tài liệu chi tiết
└── .github/workflows/release.yml  # Tự tạo GitHub Release khi đẩy tag v*
```

## 2. Yêu cầu

| Nơi | Yêu cầu |
|---|---|
| WordPress | 6.4+ (khuyên 6.9+), PHP 7.4+ có `mbstring`, `dom`, `gd` + FreeType (để tạo ảnh bìa), **HTTPS** |
| Máy tính | Node.js 18+ · Linux: `secret-tool` (`sudo apt install libsecret-tools`) · macOS: Keychain có sẵn · Windows: PowerShell 5+ |
| AI client | Một trong các công cụ: Codex CLI/app, Claude Code, VS Code (Copilot Agent/Cline), Cursor… (hỗ trợ MCP) |

---

## 3. Cài plugin WordPress

Chọn **một** trong các cách sau.

**Cách A — Upload zip (dễ nhất)**
1. Tải `ai-content-draft-studio-vX.Y.Z.zip` ở trang **Releases** của repo, hoặc tự tạo zip theo [mục 14](#14-đóng-gói-và-phát-hành).
2. Vào WordPress → *Plugins → Add New → Upload Plugin* → chọn file zip → *Install Now* → *Activate*.

> Không dùng nút **Code → Download ZIP** của GitHub để cài vào WordPress. File đó chứa cả repo, không phải một plugin.

**Cách B — WP-CLI**
```bash
wp plugin install ai-content-draft-studio-vX.Y.Z.zip --activate
```

**Cách C — FTP/SSH**
Chép thư mục `wordpress-plugin/ai-content-draft-studio` vào `wp-content/plugins/`, rồi vào *Plugins* bấm **Activate**.

Sau khi kích hoạt, trong menu quản trị sẽ có **AI Drafts** với 3 mục: *Hàng đợi từ khóa*, *Bài do AI tạo*, *Cài đặt & Kết nối*.

## 4. Tạo tài khoản cho AI + Application Password

1. *Users → Add New*: tạo user riêng cho AI (ví dụ `ai-writer`) với vai trò **Editor**. Có thể dùng tài khoản Editor sẵn có.
2. Đăng nhập bằng user đó (hoặc sửa user đó bằng tài khoản admin), vào *Profile → Application Passwords*. Đặt tên `aicds` rồi bấm *Add New Application Password*.
3. Sao chép mật khẩu dạng `xxxx xxxx xxxx xxxx xxxx xxxx`. **Không dán mật khẩu này vào chat hay ảnh chụp màn hình.**

> WordPress chỉ cho dùng Application Password khi site chạy **HTTPS**.

---

## 5. Cài trên máy tính

### Linux / macOS

**Cách A — git clone (khuyên dùng, không phải tìm file zip)**
```bash
git clone https://github.com/<TÀI-KHOẢN>/<TÊN-REPO>.git ~/aicds-src
cd ~/aicds-src/agent
bash INSTALL.sh
```

**Cách B — từ file zip Release**
```bash
# Tìm file zip vừa tải, ở bất kỳ thư mục nào trong home (Downloads, "Tải về"…)
find ~ -iname "ai-content-draft-studio-agent*.zip" -not -path "*/.local/*" 2>/dev/null

rm -rf ~/aicds-setup && mkdir -p ~/aicds-setup
unzip -o "ĐƯỜNG_DẪN_FILE_ZIP" -d ~/aicds-setup
cd ~/aicds-setup/ai-content-draft-studio-agent
bash INSTALL.sh
```

Bộ cài sẽ làm các việc sau:

- Chép chương trình vào `~/.local/share/ai-content-draft-studio`.
- Tạo lệnh `~/.local/bin/aicds` và tự thêm `~/.local/bin` vào PATH trong `~/.zshrc` / `~/.bashrc`.
- Đăng ký MCP `aicds_wordpress` cho **Codex** và **Claude Code** nếu máy có CLI của chúng.
- Cài skill `aicds-seo-writer`.

Khi bộ cài hỏi *"Thêm website ngay bây giờ? (y/N)"*, trả lời **ngay tại câu hỏi đó**.

Cài xong, mở Terminal mới hoặc chạy `source ~/.zshrc`.

> Linux: chạy trong Terminal của phiên desktop đã đăng nhập, không qua SSH/TTY, để lưu được mật khẩu vào GNOME Keyring/KWallet.

### Windows

```powershell
git clone https://github.com/<TÀI-KHOẢN>/<TÊN-REPO>.git $HOME\aicds-src
cd $HOME\aicds-src\agent
powershell -ExecutionPolicy Bypass -File .\INSTALL-WINDOWS.ps1
```

Bộ cài chép chương trình vào `%LOCALAPPDATA%\AIContentDraftStudio\app`, tạo lệnh `aicds` và thêm vào PATH. Mật khẩu được mã hóa bằng DPAPI của user hiện tại. Cài xong, hãy mở PowerShell mới.

## 6. Thêm website

```bash
aicds site add <id> https://domain-cua-ban.com
# ví dụ:
aicds site add goal123go https://goal123go.io
```

- **Username:** nhập **tên đăng nhập** (ví dụ `tieuvy`), **không phải** mật khẩu.
- **Application Password:** dán mật khẩu ở mục 4. Khi gõ chỉ hiện dấu `*`.
- Kết nối thành công sẽ hiện: `✅ Kết nối OK: … User: … [editor] · SEO: … · Chế độ: draft_only`.

Các lệnh khác:

```bash
aicds site list            # xem các site và trạng thái mật khẩu
aicds site test <id>       # kiểm tra kết nối
aicds site remove <id>     # gỡ site khỏi máy (không đụng WordPress)
aicds setup codex|claude   # đăng ký lại MCP
```

Có thể thêm nhiều site. Mỗi site có mật khẩu riêng trong kho bảo mật của hệ điều hành.

---

## 7. Kết nối AI client

Bộ cài đã tự đăng ký cho Codex và Claude Code. Nếu cần làm thủ công, dùng các cấu hình dưới đây.

Trong đó `SERVER` là đường dẫn tới file server:
- Linux/macOS: `~/.local/share/ai-content-draft-studio/plugins/ai-content-draft-studio/server/index.mjs`
- Windows: `%LOCALAPPDATA%\AIContentDraftStudio\app\plugins\ai-content-draft-studio\server\index.mjs`

### Codex (CLI / IDE extension / app)

```bash
codex mcp add aicds_wordpress -- node "$HOME/.local/share/ai-content-draft-studio/plugins/ai-content-draft-studio/server/index.mjs"
# skill (tùy chọn):
codex plugin marketplace add "$HOME/.local/share/ai-content-draft-studio"
codex plugin add ai-content-draft-studio@aicds-local
```

Hoặc thêm trực tiếp vào `~/.codex/config.toml`:

```toml
[mcp_servers.aicds_wordpress]
command = "node"
args = ["/home/<user>/.local/share/ai-content-draft-studio/plugins/ai-content-draft-studio/server/index.mjs"]
```

### Claude Code

```bash
claude mcp add --scope user aicds_wordpress -- node "$HOME/.local/share/ai-content-draft-studio/plugins/ai-content-draft-studio/server/index.mjs"
```

Skill được chép vào `~/.claude/skills/aicds-seo-writer`.

### VS Code (Copilot Agent mode, Cline…)

Tạo file `.vscode/mcp.json` trong dự án:

```json
{
  "servers": {
    "aicds_wordpress": {
      "type": "stdio",
      "command": "node",
      "args": ["/home/<user>/.local/share/ai-content-draft-studio/plugins/ai-content-draft-studio/server/index.mjs"]
    }
  }
}
```

### Cursor / Windsurf / client MCP khác

```json
{
  "mcpServers": {
    "aicds_wordpress": { "command": "node", "args": ["<SERVER>"] }
  }
}
```

### Không dùng bridge (WordPress 6.9+ có MCP Adapter)

Cách này không cần cài gì trên máy:

1. Cài plugin chính thức **MCP Adapter** trên WordPress.
2. Vào *AI Drafts → Cài đặt*, tick **Đăng ký Abilities `aicds/*`**.
3. Các AI client hỗ trợ MCP qua HTTP sẽ gọi thẳng WordPress (các ability `aicds/save-draft`, `aicds/find-related`…).

Kiểm tra trong client: `Gọi aicds_sites rồi aicds_health`.

---

## 8. Cấu hình theo dự án

Trong thư mục dự án bạn mở bằng Codex hoặc Claude Code:

```bash
echo '{ "site": "goal123go" }' > .aicds.json                                   # site mặc định của thư mục này
cp ~/.local/share/ai-content-draft-studio/templates/AGENTS.md ./AGENTS.md    # Codex
cp ~/.local/share/ai-content-draft-studio/templates/AGENTS.md ./CLAUDE.md    # Claude Code
```

Khi máy có nhiều site mà thư mục không có `.aicds.json`, AI sẽ **hỏi lại** site trước khi ghi, không tự đoán.

## 9. Cách dùng

**Từ AI client:**

```
Viết bài cho từ khóa "máy lọc không khí cho phòng ngủ". Yêu cầu: 1500 từ, có bảng so sánh, FAQ 5 câu.
Viết trang dịch vụ "vệ sinh máy lạnh tại Thủ Đức", có Schema Service.
Audit lại bản nháp #123 và sửa cho đạt trên 85 điểm.
```

**Từ WordPress (hàng đợi):**
1. Vào *AI Drafts → Hàng đợi từ khóa*. Nhập mỗi dòng một từ khóa, thêm yêu cầu, chọn loại (bài viết/trang), chọn category hoặc để AI tự chọn.
2. Trong AI client, nói: `Viết các job đang chờ trên site của tôi.`

**AI tự làm:**
1. Đọc quy tắc site.
2. Tìm bài để internal link.
3. Viết bài và audit, sửa đến khi đạt ≥ 85.
4. Tạo ảnh bìa 1200×630.
5. Lưu **bản nháp** kèm SEO, Schema, Category và tag.
6. Trả về link sửa và link xem trước.

Bạn đọc lại rồi tự bấm **Xuất bản**.

**Cài đặt trong WordPress** (*AI Drafts → Cài đặt & Kết nối*):
- Quy tắc viết chung, số từ tối thiểu, số internal link tối thiểu.
- Tự gắn hoặc tạo category.
- Plugin SEO nhận meta: tự nhận diện, Rank Math, Yoast, SEOPress, The SEO Framework, hoặc không dùng.
- Chế độ Schema: tự tránh trùng / xuất đầy đủ / tắt.
- Màu và thương hiệu cho ảnh bìa.
- Công tắc bật/tắt API.

**Công cụ MCP:** `aicds_sites` · `aicds_health` · `aicds_site_context` · `aicds_find_related` · `aicds_suggest_categories` · `aicds_audit` · `aicds_save_draft` · `aicds_get_draft` · `aicds_list_drafts` · `aicds_generate_cover` · `aicds_upload_image` · `aicds_list_jobs` · `aicds_add_jobs` · `aicds_claim_job` · `aicds_fail_job`

---

## 10. Chạy song song với connector khác

Mọi định danh đều dùng tiền tố riêng `aicds`, nên không đụng tới connector đang có (ví dụ `g3ar4ub-wordpress-drafts`):

| Thành phần | Connector g3ar4ub | AI Content Draft Studio |
|---|---|---|
| MCP | `g3ar4ub_wordpress` | `aicds_wordpress` |
| Tool | `wordpress_*` | `aicds_*` |
| Codex marketplace / plugin | `g3ar4ub-local` / `g3ar4ub-wordpress-drafts` | `aicds-local` / `ai-content-draft-studio` |
| Skill | `g3ar4ub-draft-workflow` | `aicds-seo-writer` |
| REST WordPress | `g3ar4ub-ai/v1` | `aicds/v1` |
| CSS trong bài | `g3ai-*` | không dùng class riêng |
| Kho mật khẩu | `ai-wordpress-multisite-drafts` | `ai-content-draft-studio` |
| Registry site | `~/.config/g3ar4ub-wordpress-drafts/` | `~/.config/ai-content-draft-studio/` |
| Biến môi trường | `AIWP_*` | `AICDS_*` |

Ngoài việc tách tên, plugin còn giữ các nguyên tắc sau:

- Chỉ sửa bài **do chính nó tạo** (meta `_aicds_managed`), và chỉ khi bài đang là nháp hoặc chờ duyệt.
- Schema và meta SEO dự phòng chỉ xuất ra cho bài của nó.
- Khi có Rank Math, Yoast hoặc SEOPress, plugin không xuất trùng Article/WebPage/Breadcrumb/Organization.

## 11. Bảo mật

- Không có endpoint xuất bản hoặc xóa. Server luôn ép trạng thái `draft`.
- Trước mỗi lần ghi, MCP kiểm tra domain WordPress báo về có khớp domain đã đăng ký không, để tránh ghi nhầm site.
- Mật khẩu chỉ nằm trong Keyring (Linux), Keychain (macOS) hoặc DPAPI (Windows). Repo này **không chứa** mật khẩu, và `.gitignore` chặn `.aicds.json` cùng các file bí mật.
- Nội dung được lọc qua `wp_kses_post`, loại bỏ `<script>`, `<style>` và thuộc tính `on*=`.
- Tắt khẩn cấp: bỏ tick *Bật API* trong Cài đặt, hoặc **Revoke** Application Password.
- Nếu lỡ để lộ Application Password (chat, ảnh chụp, commit): Revoke ngay, tạo mật khẩu mới, rồi chạy lại `aicds site add`.

## 12. Cập nhật và gỡ cài đặt

**Cập nhật**
```bash
cd ~/aicds-src && git pull && bash agent/INSTALL.sh      # máy tính (Windows: chạy lại INSTALL-WINDOWS.ps1)
```
Với WordPress: upload zip mới qua *Plugins → Add New → Upload*, rồi chọn **Replace current with uploaded**.

**Gỡ cài đặt**
```bash
bash ~/.local/share/ai-content-draft-studio/UNINSTALL.sh           # giữ danh sách site + mật khẩu
bash ~/.local/share/ai-content-draft-studio/UNINSTALL.sh --purge   # xóa luôn cả hai
```
Với WordPress: xóa plugin. Bài viết và ảnh vẫn được giữ. Muốn xóa cả cài đặt và hàng đợi thì tick tùy chọn trong Cài đặt trước khi xóa plugin.

---

## 13. Xử lý sự cố

| Triệu chứng | Nguyên nhân | Cách xử lý |
|---|---|---|
| `unzip: cannot find or open …zip` | Terminal không đứng ở thư mục chứa file zip | Dùng lệnh `find` ở mục 5, hoặc cài bằng `git clone` |
| `cd: no such file or directory …ai-content-draft-studio-agent` | Bước unzip trước đó bị lỗi | Sửa bước unzip trước |
| `bash: INSTALL.sh: No such file or directory` | Đang đứng sai thư mục | `cd` vào thư mục `agent` (repo) hoặc `ai-content-draft-studio-agent` (zip) |
| `zsh: command not found: aicds` | PATH chưa có `~/.local/bin` | `source ~/.zshrc`, hoặc gọi `~/.local/bin/aicds` |
| `zsh: command not found: n` | Gõ `n` ở dòng lệnh thay vì trả lời câu hỏi của bộ cài | Không sao, bỏ qua |
| `Bạn vừa dán Application Password vào ô username` / `Xác thực … thất bại` | Nhập nhầm username và mật khẩu | Ô đầu nhập **tên đăng nhập**, ô sau dán mật khẩu. Revoke mật khẩu đã lộ |
| 401 | Sai mật khẩu, mật khẩu bị thu hồi, hoặc site chưa có HTTPS | Tạo Application Password mới, chạy lại `aicds site add` |
| `rest_no_route` / 404 | Plugin WordPress chưa kích hoạt | Kích hoạt plugin |
| `host_mismatch` | URL đăng ký khác *Settings → General* (www / http) | `aicds site add <id> <URL đúng như Site Address>` |
| `Secret Service…` / `secret-tool chưa được cài` | Thiếu libsecret, hoặc không ở phiên desktop | `sudo apt install libsecret-tools`, mở Terminal trong desktop |
| `Có 2 site … Hãy truyền tham số site` | Nhiều site, thư mục chưa có `.aicds.json` | Tạo `.aicds.json` (mục 8) hoặc nói rõ site trong câu lệnh |
| Không tạo được ảnh bìa | Hosting thiếu GD/FreeType | Nhờ hosting bật GD, hoặc dùng `aicds_upload_image` |
| AI không thấy tool `aicds_*` | Chưa mở phiên mới sau khi cài | Đóng và mở lại Codex/Claude Code, rồi chạy `aicds setup` |

---

## 14. Đóng gói và phát hành

**Tạo zip trên máy:**
```bash
bash scripts/build-release.sh
# → dist/ai-content-draft-studio-v1.0.0.zip        (upload vào WordPress)
# → dist/ai-content-draft-studio-agent-v1.0.0.zip  (bộ cài trên máy)
```

**Đưa repo lên GitHub lần đầu:**
```bash
cd ai-content-draft-studio
git init -b main            # bỏ qua nếu thư mục đã có .git
git add -A && git commit -m "AI Content Draft Studio v1.0.0"
git remote add origin https://github.com/<TÀI-KHOẢN>/<TÊN-REPO>.git
git push -u origin main
```

**Tạo Release tự động:** workflow `.github/workflows/release.yml` sẽ đóng gói 2 file zip và đính vào trang Releases.
```bash
git tag v1.0.0 && git push origin v1.0.0
```

Khi nâng phiên bản, sửa số version ở 3 chỗ:
- `wordpress-plugin/ai-content-draft-studio/ai-content-draft-studio.php`: dòng `Version:` và hằng `AICDS_VERSION`
- `readme.txt`: dòng `Stable tag`
- `agent/plugins/ai-content-draft-studio/.codex-plugin/plugin.json` và hằng `VERSION` trong `server/client.mjs`

## Giấy phép

GPL-2.0-or-later. Font Be Vietnam Pro dùng giấy phép SIL Open Font License 1.1 (`assets/fonts/OFL.txt`).
