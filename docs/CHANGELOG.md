# 《代理終端機》(CDY_AGENT) 變更紀錄

本檔案記錄本專案所有值得使用者知道的變更。

格式依 [Keep a Changelog](https://keepachangelog.com/zh-TW/1.1.0/)，版本號依語意化版本
（見 `rules/VERSION_RULES.md`）。日期格式為 `YYYY-MM-DD`。

## [Unreleased]

### Added (新增)
- 終端機裡可以直接用 `docker`、`docker compose`、`docker buildx`：build image、起測試用的資料庫或 Redis，也能讓 AI 自己 build、跑、看 log 驗證。自己開的埠用 `http://docker:<埠>` 連；`-v` 只能掛 `/workspace` 底下的路徑。所有工號共用同一個 Docker。
- 部署多一個 `docker` 容器（`docker:dind-rootless`，以 3000 執行、不是 privileged，但要 `seccomp`／`apparmor`／`systempaths` 三個 `unconfined` 與 `/dev/net/tun`），以及 `docker-data`、`docker-certs` 兩個 volume；agent、admin 唯讀掛 `docker-certs`。照新版 `compose.hub.yaml` 重新部署即可，不用另外建目錄。
- 說明頁加上 Docker 區塊。

### Changed (變更)
- Gemini CLI 換成 Google Antigravity CLI：指令從 `gemini` 改成 `agy`，第一次要由一個人執行 `agy` 登入。`agy` 執行時會在背景自動更新。
- image 改成手動推（`./push-hub.sh`），GitHub Actions 停用：push 到 `main` 不再自動建 image，也不再每週一自動重建。

---

## [1.3.0] - 2026-11-29

### Added (新增)
- 預裝 drawio-skill：用說的就能畫可編輯的 draw.io 圖（架構、UML、ERD、BPMN、網路、泳道等），也能從程式碼、Terraform、K8s、SQL、OpenAPI 產生，並匯出 PNG/SVG/PDF。在 claude 裡打 `/drawio-skill` 使用。原始碼放在 `/workspace/developer/drawio-skill`，每次容器啟動自動更新到最新版。
- 預裝 draw.io 桌面版 32.7.4（`drawio` 指令，已包成無頭執行）與 Graphviz（`dot`），給 drawio-skill 匯出與自動排版用。
- 預裝 markitdown：`markitdown` 指令把 PDF、Word、Excel、PowerPoint、HTML、圖片等轉成 Markdown；同時註冊 markitdown MCP，Claude 可以直接讀網址或檔案的內容。
- 網頁版檔案管理：同網域的 `/files`（FileBrowser Quantum），用瀏覽器上傳、下載、整理 `/workspace` 裡的檔案，登入沿用 Cloudflare Access；各工號的 `.agent`（git 身分與 SSH 金鑰）不顯示在清單與搜尋裡（知道路徑仍下載得到）。部署要多建 `/path/to/filebrowser` 資料目錄，並在 Tunnel 加一條 `files*` 的 public hostname。
- 終端機網頁右上角加上「📁 檔案」按鈕，點了在新分頁打開 `/files` 的檔案管理。連結可用 `AGENT_FILES_URL` 改，設成空字串就不顯示。
- 自動開好每個工號的 `main` session：agent 容器啟動時，替每個工號在 `/workspace/<工號>` 建 `main` 並跑 `claude --remote-control <工號>`，不用先登入網頁就能從 claude.ai/code 或 Claude 手機 App 接手。被關掉的話，下次登入會補建並直接進去。admin 入口不做。
- 說明頁加上「獨立技能」區塊（`~/.claude/skills` 裡的技能）、markitdown MCP 與新工具的說明，目錄區塊列出 `/workspace/developer`。

---

## [1.2.0] - 2026-11-28

### Added (新增)
- rea 的 Ghidra 分析會自動存檔（checkpoint）：分析結果與改名、註解存在 `~/.cache/rea/ghidra-checkpoints`，重開同一個檔直接接續，不必重新分析。要用分析種子（`REA_GHIDRA_SEED_FILE`）或指定語言時，得先取消 `REA_GHIDRA_CHECKPOINT_DIR`。

---

## [1.1.0] - 2026-11-28

### Added (新增)
- 預裝 Claude plugin `ui-ux-pro-max`（UI/UX 設計知識庫：風格、配色、字型、UX 準則與各框架寫法，另含品牌、簡報、橫幅等設計技能）。
- 預裝 Claude plugin `rea`（逆向工程：分析已發佈的執行檔、套件、Electron／網頁應用與韌體），連同它的 rea MCP。
- 預裝 Ghidra 12.2 與 JDK 25，讓 rea 可以反編譯原生程式（image 因此大約多 1 GB 以上）。
- 說明頁加上這兩個 plugin 的介紹與技能中文說明，MCP 區塊也列出 plugin 自帶的 MCP。

---

## [1.0.0] - 2026-11-23

首次建立變更紀錄：本版列出目前已提供的主要功能。

### Added (新增)
- 用瀏覽器輸入工號，就能在自己的 tmux session 裡使用 Claude Code、Gemini CLI、Codex CLI。
- 每個工號有自己的 session 選單與 `/workspace/<工號>`，選單裡可換工號。
- admin 入口 `/admin`：要密碼，看得到並可附接所有工號的 session，預設目錄是 `/repos`。
- `agent-git-setup` 讓每個工號設定自己的 git 身分與 SSH 金鑰。
- 選單按 `?` 或執行 `agent-help` 開啟說明頁，列出快捷鍵、已安裝的 plugin 與技能（附中文說明與觸發方式）、語言工具與網路限制。
- 容器啟動時自動補齊 Claude marketplace、plugin 與 codegraph MCP，不覆蓋已登入的憑證。
- 對外連線一律經 egress proxy，擋掉私網段，只放行 HTTP／HTTPS 與 CONNECT 到 22、443。
- image 由 GitHub Actions 建好推上 Docker Hub，每週一自動重建跟上新版的 Agent CLI。
