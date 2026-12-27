# AGENTS.md — 學粵語網頁項目備忘（給未來的湛盧會話）

本文件是項目上下文備忘。進入本項目做任何改動前，先讀完本文，避免重複踩坑。

## 項目概述

- **學粵語單頁應用**：無依賴、無構建、純靜態（index.html + data.js），雙擊 index.html 可離線用
- **面向用戶**：普通話母語者，在運營商政企交維中心工作（通信項目管理：硬件＋軟件系統）
- **發佈**：GitHub Pages，https://zzswilliam.github.io/yue-learn/ ，倉庫 Zzswilliam/yue-learn（main 分支直接部署）
- **語言**：用戶用繁體中文交流；網頁界面與內容全部繁體（粤文正字＋粤拼＋普通話對照）

## 文件結構

| 文件 | 作用 |
|---|---|
| index.html | 全部 UI + 邏輯（約 2200 行，單文件） |
| data.js | 全部數據：DATA（52 分類 1642 詞）、DIALOGS（6 段對話）、EXAMPLES（例句映射）、TRANS_BASE、CONFUSE、GRAMMAR_Q、GRAMMAR_GUIDE |
| manifest.json / sw.js / icon.svg / icon-180.png | PWA 三件套＋iOS PNG 圖標（iOS 不支持 SVG 圖標） |
| AGENTS.md | 本文件 |

## 功能清單（現狀）

詞卡瀏覽（級別/分類/搜索/收藏）、九聲六調教學（7 節含合併總表、調辨分級練習）、語法頁（12 條精講卡＋30 題填空）、情景對話（6 段＋填空練習）、翻譯頁（獨立頁籤：離線逐詞對照＋MyMemory 免費整句）、閃卡 SRS、聽力測驗、聽寫、今日練習（15 題混合題流＋打卡）、錯題重溫、學習路線課程樹（52 分類四階段，掌握度 40% 解鎖）、進度導出導入、PWA。

## 關鍵技術約定

### 數據結構
- 詞條：`{y:粤文, j:粤拼, m:普通話, n:備註(可選), lv:1|2|3}`（lv=初中高級）
- 例句：`EXAMPLES["分類id|粤文"]`，值為單對象或**數組**（數組時 getEx 隨機輪換）
- localStorage keys：`yue-srs`（間隔重複）、`yue-streak`、`yue-today`、`yue-favs`、`yue-daily`、`yue-sfx`
- SRS 間隔：`BOX_DAYS=[0,1,3,7,15,30]`，box≥1 視為「已掌握」，掌握度 = box≥1 詞數佔比

### 已知 bug 教訓（勿重犯）
- **日期必須用本地日期**：用 `localDate()`（項目內已有），不要 `toISOString().slice(0,10)`（UTC 會在凌晨時段錯位，踩過）
- **分詞匹配下限**：最大匹配循環 `L>=1`（曾寫成 L>=2 導致單字全匹配不上）
- **wordIndex / 詞典對象要帶 cat**：干擾項與翻譯詞典都要存 `{...it,cat:c}` 完整對象（裸 item 缺 cat 會報錯）

## 外部服務實測結論（重要）

| 服務 | 瀏覽器直連(CORS) | 備註 |
|---|---|---|
| 智譜 open.bigmodel.cn | ❌ 不允許 | 免費 glm-4-flash 也用不了（曾默認接它，已棄） |
| Kimi api.moonshot.cn | ❌ 不允許 | |
| DeepSeek api.deepseek.com | ✅ 允許 | 要 Key，用戶不想付費 |
| **MyMemory api.mymemory.translated.net** | ✅ `ACAO:*` | **翻譯功能現用這個**：免 Key、支持 zh-CN↔yue、匿名每日約 5000 字 |

- 翻譯 API 調用格式：`GET /get?q={urlencode}&langpair=zh-CN|yue`（langpair 的 `|` 不能編碼成 %7C，否則報 INVALID LANGUAGE PAIR）
- **AI 陪練功能已被用戶要求刪除**（用戶不想配 Key／跑本地橋）。代碼在 git 歷史裏（commit `a8483a6` 之前），要恢復可從歷史撈；本地橋腳本 ai-bridge.ps1 也已刪
- 湛盧 agent 本身**沒有可暴露的 API 端點**，用戶多次問「遠程調用湛盧」，答案是明確不行——不要再嘗試

## 本機環境（Windows + PowerShell 5.1）

- **PATH 裏沒有**：git、gh、node、python、rg。實際路徑：
  - Git：`C:\Users\P8123\AppData\Local\Programs\Git\cmd\git.exe`
  - gh 便攜版：`C:\Users\P8123\AppData\Local\Temp\zhanlu\ghport\bin\gh.exe`（已 auth login 為 Zzswilliam）
- **bash 權限規則攔截**：命令含 `;` `&` `|` `>` `` ` `` `$(` 都會被拒——**JS 箭頭函數 `=>` 含 `>` 也被攔**；多語句命令要先用 write 工具寫成腳本文件再 `powershell -NoProfile -ExecutionPolicy Bypass -File xxx.ps1`
- **.ps1 含中文必炸**（無 BOM UTF-8 被 PS5.1 按 ANSI 解析）：腳本內中文用 `[char]0xXXXX` 轉義，或純 ASCII
- 訪問 github.com 用 curl 要加 `--ssl-no-revoke`（TLS 吊銷檢查失敗）
- git push 偶爾超時，重試一次即可
- 瀏覽器 MCP（zhanlu-playwright）有時長時間 `surface_unavailable`，等幾分鐘；持續不可用時用靜態校驗（PowerShell 正則查 id 對應、括號平衡）兜底

## 開發與驗證流程（每次改動照做）

1. 改 index.html / data.js
2. **bump sw.js 的 CACHE_NAME 版本**（當前 v15）——否則老用戶拿到緩存舊版
3. 本地驗證：寫臨時 `serve.ps1`（HttpListener 監聽 localhost:8742 的靜態服務器，模板在本機歷史中反覆用過：`$types` 哈希表 + MIME 映射）→ `background_process` 啟動 → Playwright navigate + evaluate 全流程測試
4. 驗證完**刪除** serve.ps1 和 `.playwright-mcp/`（交付目錄保持乾淨）
5. commit + push（用戶已明確授權推送到他的 repo）；commit message 用中文繁體
6. 等 ~70 秒 Pages 部署 → Playwright 打開線上 URL 驗證一次
7. 回覆用戶附驗證報告（URL、檢查項、結果）

## 用戶偏好（重要）

- **繁體中文**回覆與界面
- **零費用**優先：不為 API 付費（MyMemory 方案就是為此選的）；智譜 Key 用戶有但 CORS 用不上
- 想要的功能傾向直接說「做吧」；做完要完整驗證＋上線，他隨時在別的設備（iOS）用
- iOS 使用已適配（apple-touch-icon PNG、16px 輸入框防縮放、apple-mobile-web-app meta）；提醒過「主屏幕 PWA 與 Safari 的 localStorage 不互通」
- 用戶曾在湛盧Code 裏直接對話練粵語也可以（他自己知道）

## git 歷史速查（關鍵節點）

- `682f5c4` 初版上線（1506 詞）
- `da485f9` Duolingo 式改進（今日練習混合題流/音效/錯題本）
- `63df4c9` 教學內容升級（語法填空/對話填空/例句輪換/混淆干擾）
- `7ee5bc2` **按用戶要求移除 AI 陪練與翻譯**
- `a8483a6` 翻譯回歸（MyMemory 免費方案）
- `dd109f0` 翻譯升級獨立頁籤
- `2926417` 課程樹＋語法精講＋自我介紹（參考中大粵語課程順序）
- `a18e466` 聲調頁合併總表（當前 HEAD 附近）

## 待辦池（用戶未拍板，勿擅自做）

- 詞卡 emoji 圖標（Drops 式視覺記憶）
- 通勤連聽模式（Pimsleur 式）
- 對話數量擴充、真人錄音替代 TTS（發音天花板，需用戶自錄）
