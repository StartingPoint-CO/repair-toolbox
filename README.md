# 維修工具箱 v1（Repair Toolbox）

在客人電腦上用一行 PowerShell 指令叫出工具選單，勾選後自動下載 / 安裝常用維修工具。
工具清單集中在 `tools.json`，日後新增工具只改清單、不用改腳本。

> ⚠️ 本腳本尚未在 Windows 實機驗證過語法與行為，上線前須先在 ROG 實測一輪（見文末清單）。

## 一行指令用法

在客人電腦以系統管理員身分開 PowerShell，貼上：

```powershell
irm https://raw.githubusercontent.com/StartingPoint-CO/repair-toolbox/main/toolbox.ps1 | iex
```

- 網址中的 `StartingPoint-CO` 是 GitHub 帳號、repo 名稱 `repair-toolbox`；換帳號或改 repo 名時，toolbox.ps1 開頭的 $ManifestUrl、$ToolboxUrl 與本行指令要一起改。
- 腳本偵測到不是管理員時，會自動跳 UAC 以管理員身分重新開啟（irm 模式下會從 repo 重新抓最新版腳本執行）。
- 視窗開啟後：勾選工具 → 看下方備註（名稱後有 `*` 的項目有授權/防毒注意事項）→ 按「開始安裝」，逐項處理、單項失敗不中斷，最後跳彙總（成功 X、失敗 Y 並列出失敗項目）。
- 免安裝工具、開機映像與 log 都放在 `C:\ProgramData\RepairToolbox\`，log 在其 `logs\` 子資料夾（檔名含日期時間）。

## 各 method 說明（tools.json 的 method 欄位）

| method | 行為 |
|---|---|
| `winget` | 用 winget 靜默安裝官方套件（`winget install --id <wingetId> -e --silent`，並自動接受協議）。電腦沒有 winget 時會提示先到 Microsoft Store 更新「App Installer」並跳過該項。 |
| `portable` | 免安裝：下載檔案到 `RepairToolbox\<工具名>\`，zip 自動解壓、單檔 exe 直接放。若清單有給 `sha256` 會驗證，不符就刪檔報失敗；沒給就不驗。 |
| `installer` | 下載安裝檔後以靜默參數執行（清單 `silentArgs`，沒給預設 `/S`），等待裝完。 |
| `odt` | Office 部署：下載微軟官方 Office Deployment Tool 解出 `setup.exe`，依清單的 `odtProductId` / `odtChannel` 產生繁中 64-bit 的 `configuration.xml`，執行 `setup.exe /configure`。 |
| `boot-image` | 只下載開機映像到 `RepairToolbox\BootImages\` 並提示用 Rufus / Ventoy 自行寫入隨身碟。**腳本絕不自動寫入任何磁碟。** |

## 如何新增工具（改 tools.json）

1. 在 `tools.json` 陣列加一筆物件，必填：`name`、`category`（分類標題）、`method`、`officialUrl`、`licenseNote`、`avNote`。
2. 依 method 補欄位：
   - winget：`wingetId`（務必先用 `winget search <名稱>` 在實機確認過 ID，不要猜）。特殊來源再加 `source`（如 LINE 用 `"source": "msstore"`）。
   - portable / installer / boot-image：`downloadUrl`（檔案直連網址；沒填會退回用 officialUrl，若 officialUrl 不是檔案連結，該項會報錯提醒補網址）、選填 `sha256`（官方原檔的 SHA256，建議自有上傳的檔案都要給）、installer 選填 `silentArgs`。
   - odt：`odtProductId`、`odtChannel`、選填 `odtDownloadUrl`（沒給時腳本會嘗試從微軟官方下載頁解析 ODT 直連網址）。
3. `licenseNote` 寫「免費」以外的內容、或 `avNote` 寫「無」以外的內容，選單上該項名稱後會自動加 `*`，點選時下方顯示備註。
4. 改完存檔、推上 GitHub 就生效，不用改 `toolbox.ps1`。

## 已知注意事項

### LINE（待實機確認）
LINE 在 winget 社群 repo 查無套件，目前清單用的是 Microsoft Store 來源：`wingetId` 為商店產品 ID `XPFCC4CD725961`，並以 `source: msstore` 安裝。上線前須在 Windows 實機跑一次 `winget search LINE` 雙重確認；若 msstore 路線不穩，備援是改走 line.me 官網 Windows 安裝版（method 改 installer、自有上傳官方安裝檔）。

### MemTest86+（Secure Boot）
MemTest86+ 是開機映像（method `boot-image`），其 v9.x 尚未取得微軟 Secure Boot 簽署，部分主機需先進 BIOS 調整 Secure Boot 設定才能開機執行。另注意：它的 `downloadUrl` 目前未填（官網只有下載頁），上線前要補上官方 ISO 直連網址或改自有上傳，並補 `sha256`。MemTest64（portable）同理，`downloadUrl` 待補 TechPowerUp 直連或自有上傳網址。

### Office 只安裝、不啟用
工具箱對 Microsoft 365 Apps 與 Office 2024 **只負責用微軟官方 ODT 安裝，不負責啟用**：不預置任何金鑰、不放任何啟用工具。裝完之後由客人自行登入他自己的微軟帳號（Microsoft 365）或輸入他購買的金鑰（Office 2024）完成啟用。
清單預設：Microsoft 365 Apps 用 `O365ProPlusRetail`（企業版；中小企業版改 `O365BusinessRetail`）、Office 2024 用零售專業版 `ProPlus2024Retail`。Office 2024 若客人是其他版本，改 `tools.json` 的 `odtProductId` 即可：家用及中小企業版 `HomeBusiness2024Retail`、家用版 `Home2024Retail`、LTSC 大量授權 `ProPlus2024Volume`（此時 `odtChannel` 必須一併改為 `PerpetualVL2024`，零售與大量授權不可混用）。

### 免費版限個人使用的三項
HWiNFO、WizTree、OCCT 的免費版都明文限個人/非商業使用，選單上已標 `*` 與備註。目前決策為照放、標註清楚，是否購授權或換替代品另行決定。

## 上線前實機驗證清單（ROG）

- [ ] `toolbox.ps1` 在 Windows PowerShell 5.1 直接執行無語法錯誤（本檔案在無 pwsh 的環境撰寫，僅做過括號平衡粗檢）
- [ ] 非管理員啟動時，UAC 重啟流程（檔案模式與 irm 模式各一次）正常
- [ ] 從 GitHub raw 抓 `tools.json` 成功；斷網/網址錯誤時跳錯誤訊息並結束
- [ ] `winget search LINE` 確認 LINE 套件與 msstore 安裝路線
- [ ] 隨選 2–3 支 winget 工具實裝（注意已安裝工具的 winget ExitCode 行為）
- [ ] MemTest64 / MemTest86+ 補上 `downloadUrl` 與 `sha256` 後，下載與驗證流程正常
- [ ] ODT 兩項各跑一次：configuration.xml 產生正確、setup.exe 能啟動部署
- [ ] log 檔案有寫入 `C:\ProgramData\RepairToolbox\logs\`，視窗 log 框即時同步
