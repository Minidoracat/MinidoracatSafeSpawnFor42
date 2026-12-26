# Minidoracat Safe Spawn（安全重生保護）

Project Zomboid **Build 42** 安全重生保護模組。登入或重生後，暫時不讓殭屍追你，讓你有時間離開出生點。單人遊戲會讓殭屍停在原地；多人遊戲只影響由你這端模擬的殭屍，不會將你從其他電腦的畫面隱藏。保護不是無敵，附近有其他玩家時仍可能受傷。

## MOD 資訊

| 項目 | 內容 |
|------|------|
| **名稱** | Minidoracat Safe Spawn |
| **Mod ID** | `MinidoracatSafeSpawn` |
| **Workshop ID** | [`3653490664`](https://steamcommunity.com/sharedfiles/filedetails/?id=3653490664) |
| **Mod 版本** | 42.23.0-1.8.3 |
| **支援版本** | Build 42.23.0+（已對 42.23.0 完成 API 相容性稽核與實機回歸） |
| **作者** | Minidoracat |
| **架構** | client-server 混合（Lua） |
| **移植來源** | GhostAfterDead（作者：xk），已簡化移除技能 / 特性 / 書籍系統 |

## 功能特色

- **登入保護**：玩家登入 / 重生時自動啟用幽靈保護
- **新角色加成**：新角色獲得較長的保護時間（預設 60 秒現實時間）
- **舊角色保護**：回歸角色獲得較短的保護時間（預設 30 秒現實時間）
- **舊角色次數上限**：服主可限制回歸角色在一段時間內拿到幾次登入保護（多人遊戲，預設不限制），防止反覆上下線搜刮
- **視覺回饋**：保護期間玩家呈半透明（alpha 0.5）
- **倒數提示**：以 HaloNote 顯示剩餘保護時間（不發出聲音吸引殭屍）
- **管理員工具**：右鍵選單可切換本人隱形、查看保護狀態。關閉本人隱形不會取消別人授予的隱形
- **單人遊戲**：保護期間殭屍停在原地、不會走過來，保護結束後恢復正常
- **分割畫面**：每個位置各自倒數。多人遊戲的登入次數按主帳號和位置分開計算，改名不會重設次數。同一台電腦上的其他玩家在保護期間可能看不到你
- **多語系**：含繁體中文、簡體中文、英文、日文等 12 種語言

## 沙盒選項

| 選項 | 型別 | 預設 | 說明 |
|------|------|------|------|
| 啟用登入保護 | boolean | 開啟 | 重生 / 登入時是否啟用保護 |
| 舊角色保護時間 | integer (1–600) | 30 | 舊角色保護時間（秒，現實時間） |
| 舊角色保護次數上限 | integer (0–20) | 0 | 舊角色在計算時段內最多獲得幾次保護；0＝不限制（只在多人遊戲有效，斷線重連也算一次） |
| 保護次數計算時段 | integer (1–1440) | 60 | 保護次數上限的計算時段（分鐘，現實時間） |
| 新角色保護時間 | integer (1–600) | 60 | 新角色保護時間（秒，現實時間） |

## 安裝

從 Steam Workshop 訂閱：[Minidoracat Safe Spawn](https://steamcommunity.com/sharedfiles/filedetails/?id=3653490664)，並在遊戲的 Mods 選單中啟用。專用伺服器和玩家須使用相同版本的模組。只裝本模組時的伺服器設定如下；已有其他模組時，用分號接在各自清單末端，保留原有項目。

```ini
WorkshopItems=3653490664
Mods=\MinidoracatSafeSpawn
```

重登次數由伺服器隨世界存檔保存。更新時沿用原世界即可，不必搬移或建立 Lua 檔案。

## 本地開發

| 工具 | 用途 |
|------|------|
| `link_workshop.bat` | 手動同步、狀態檢查與歸檔卸載實體副本；不建立連結、不要求提權 |
| `PZ_Test.bat` | 暗色點選視窗，啟動前增量同步並記住本專案的選擇；保留 Steam／no-Steam／Debug 與多人組合，詳見 `../pz-family-docs/tools.md` |

若 PZ 不在預設安裝路徑，請用環境變數 `PZ_PATH` 指向遊戲目錄，不必修改共用啟動腳本。

## 專案結構（摘要）

```
MOD/MinidoracatSafeSpawn/Contents/mods/MinidoracatSafeSpawn/42/   # PZ 模組根目錄
├── mod.info
├── media/sandbox-options.txt                                     # 5 個沙盒選項
└── media/lua/
    ├── client/SafeSpawnMain.lua                                  # 客戶端主邏輯
    ├── server/SafeSpawnServer.lua                                # 伺服器端命令處理
    └── shared/Translate/<語系>/{Sandbox,UI}.json                 # 沙盒與介面翻譯
```

## 版本發布

版本資訊見兩份 `mod.info`，更新紀錄見 [CHANGELOG.md](CHANGELOG.md)。Workshop 簡介的語言與來源見 `scripts/workshop_publish.json`，繁中簡介也要同步至 `MOD/MinidoracatSafeSpawn/workshop.txt`。

## 致謝

- 原始概念與實作移植自 **GhostAfterDead**（作者：xk）。

### 發布到 Workshop

雙擊 `Publish_Workshop.bat`：先確認 Steam 用戶端已以作者帳號登入（未登入會喚起 Steam 並等你登入後重試），
再選擇更新 MOD 內容（含 `STEAM_CHANGELOG.md` 更新說明）／GIF 封面／簡介／全部；提交後回查 Steam，
任一不符即以非零碼結束。設定在 `scripts/workshop_publish.json`（Workshop ID、簡介語言槽來源、GIF 路徑）。

```
uv run --no-project python -B scripts/publish_workshop.py --mode all --yes       # 自動化／AI；或 content / preview / description
uv run --no-project python -B scripts/publish_workshop.py --mode all --dry-run   # 只檢查、顯示計畫
```

退出碼：`0` 成功／`2` 參數或取消／`3` 未登入、帳號不是擁有者／`4` 前置檢查失敗／`5` 提交失敗／`6` 已提交但回查不符。
網頁動態封面放 `MOD/<資料夾>/workshop/preview.gif`（不在 `Contents/`，不會下載給玩家）；遊戲內上傳器仍用 `preview.png`，
且每次會把網頁封面覆回靜態，需要動態封面時一律改用本工具發布。

## 授權

本專案以 [MIT License](LICENSE) 釋出，copyright 2026 Minidoracat。

MIT 覆蓋 Minidoracat 自有著作（MOD 程式碼與資料定義、`scripts/` 工具、專案文件）。
下列內容不在 MIT 範圍，完整界定見 [NOTICE](NOTICE)：

- **Project Zomboid** 引擎、API、遊戲素材與商標屬 The Indie Stone；Steamworks API 屬 Valve，兩者皆不隨本專案散布。
- **封面** `preview.png`／`poster.png`／`workshop/preview.gif` 是實機畫面，畫面中的遊戲素材屬 The Indie Stone，不以 MIT 授權。
- **移植來源** Steam Workshop id 2772690680「无敌2.0 GhostAfterDeath」（Workshop 擁有者：多罗猫；
  本專案程式碼內沿用的署名為「xk」）—— 該作品未找到任何可覆蓋再散布的授權聲明，
  本專案不對其原始著作主張任何授權；現行程式碼已大幅改寫，MIT 僅就改寫部分主張權利。
