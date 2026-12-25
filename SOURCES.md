# PowerShell 維修工具箱 v1 — 查證來源與結論

查證日期：2026-12-25
查證方式：以 microsoft/winget-pkgs 官方 repo 的索引站（winget.run 同源資料的 winget.tech / wingetly.io / winstall.app / everyversion.net 等）交叉核對 Package ID，大小寫照抄；授權以原廠 EULA／官網為準。
圖例：✅ winget 已驗證｜⚠️ 需人工再確認｜➖ 不走 winget（設計上改用其他方式）

## 規格/監控

- **CPU-Z** ✅ — ID `CPUID.CPU-Z`
  - 來源：https://winget.tech/app/cpuid-cpu-z ；https://everyversion.net/cpuid-cpu-z/
  - 結論：winget 有官方套件，免費，無誤判問題。
- **GPU-Z** ✅ — ID `TechPowerUp.GPU-Z`
  - 來源：https://winget.tech/app/techpowerup-gpu-z ；https://Winstall.App/apps/TechPowerUp.GPU-Z
  - 結論：winget 有官方套件，免費（Freeware），無誤判問題。
- **HWiNFO** ✅ — ID `REALiX.HWiNFO`
  - 來源：https://wingetly.io/tags/hardware ；授權：https://www.hwinfo.com/files/license.pdf
  - 結論：winget 有套件；⚠️授權重點：免費版（HWiNFO64/ARM64）僅限非商業使用，商用僅 14 天評估，維修營業使用需買 Pro（Engineer/Corporate）。工具箱上線前建議使用者評估是否購 Pro，或在選單上標註此限制。
- **Core Temp** ✅ — ID `ALCPU.CoreTemp`
  - 來源：https://winget.tech/app/core-temp ；winget-pkgs manifest：https://raw.githubusercontent.com/microsoft/winget-pkgs/master/manifests/a/ALCPU/CoreTemp/1.21.0/ALCPU.CoreTemp.installer.yaml
  - 結論：winget 有官方套件（安裝檔來自 alcpu.com），免費，無誤判問題。

## 磁碟

- **CrystalDiskInfo** ✅ — ID `CrystalDewWorld.CrystalDiskInfo`
  - 來源：https://installhub.app/apps/crystaldiskinfo/ ；https://origindl.com/en/crystaldiskinfo/
  - 結論：winget 有官方套件，免費，無誤判問題。
- **CrystalDiskMark** ✅ — ID `CrystalDewWorld.CrystalDiskMark`
  - 來源：https://everyversion.net/crystaldiskmark/
  - 結論：winget 有官方套件，免費，無誤判問題。
- **WizTree** ✅ — ID `AntibodySoftware.WizTree`
  - 來源：https://www.diskanalyzer.com/eula ；https://github.com/initdc/my-win-preset
  - 結論：winget 有套件；⚠️授權重點：EULA 明寫免費版「PERSONAL USE ONLY」，商用環境需購買 supporter code（每據點、依員工數計價）。與 HWiNFO 同屬「免費但商用要授權」的一類。

## 系統日常

- **7-Zip** ✅ — ID `7zip.7zip`
  - 來源：https://github.com/trisminh/setupkit/blob/HEAD/docs/CATALOG.md
  - 結論：winget 有官方套件，免費，無誤判問題。
- **Everything** ✅ — ID `voidtools.Everything`
  - 來源：https://github.com/trisminh/setupkit/blob/HEAD/docs/CATALOG.md
  - 結論：winget 有官方套件，免費，無誤判問題。
- **Notepad++** ✅ — ID `Notepad++.Notepad++`
  - 來源：https://github.com/trisminh/setupkit/blob/HEAD/docs/CATALOG.md
  - 結論：winget 有官方套件，免費（GPL），無誤判問題。
- **Rufus** ✅ — ID `Rufus.Rufus`
  - 來源：https://github.com/trisminh/setupkit/blob/HEAD/docs/CATALOG.md
  - 結論：winget 有官方套件，免費（GPL）；因會寫入 USB 開機區，少數防毒可能以行為偵測警示，非普遍誤判。
- **Ventoy** ✅ — ID `Ventoy.Ventoy`
  - 來源：https://winget.tech/app/ventoy ；https://everyversion.net/ventoy/
  - 結論：winget 有套件（ZIP 免安裝型），免費（GPL-3.0）；2024 年曾有未附原始碼的二進位 blob 爭議，建議只用官網版並驗 SHA256。
- **Chrome** ✅ — ID `Google.Chrome`
  - 來源：https://DlSoftware247.Com/guides/chrome-install-windows/ ；https://cloudsat.io/learn/install-chrome-silently-msi-winget-powershell
  - 結論：winget 有官方套件（`Google.Chrome` 為企業版 MSI、machine scope；另有 `Google.Chrome.EXE` 並存，工具箱用前者），免費，無誤判問題。
- **LINE** ⚠️ — winget-pkgs 社群 repo 查不到
  - 來源：https://fptwaze.com/software/line/install ；Microsoft Store 條目：https://apps.microsoft.com/detail/XPFCC4CD725961
  - 結論：多次搜尋 winget-pkgs 索引站均查無 `LINE.LINE` 之類的社群套件——**查不到，不猜 ID**。查到的只有 Microsoft Store 來源的產品 ID `XPFCC4CD725961`（LY Corporation 官方上架），winget 可用 `--source msstore` 安裝。建議下一步：寫腳本前在 Windows 實機跑一次 `winget search LINE` 雙重確認；若 msstore 路線不穩，改走 line.me 官網 Windows 安裝版（installer 方式、自有上傳官方安裝檔）。
- **PotPlayer** ✅ — ID `Daum.PotPlayer`
  - 來源：https://winget.tech/app/potplayer ；https://winget.ragerworks.com/package/Daum.PotPlayer
  - 結論：winget 有官方套件（Kakao），免費，無誤判問題。
- **Adobe Reader（64-bit）** ✅ — ID `Adobe.Acrobat.Reader.64-bit`
  - 來源：https://winpkg.com/apps/Adobe.Acrobat.Reader.64-bit ；https://everyversion.net/adobe-acrobat-reader-64-bit/
  - 結論：winget 有官方套件（64 位元版），免費，無誤判問題。

## 測試/燒機

- **OCCT** ✅ — ID `OCBase.OCCT.Personal`
  - 來源：https://Winstall.App/apps/OCBase.OCCT.Personal ；授權：https://www.ocbase.com/download-personal
  - 結論：winget 有套件（Personal 版，本身即免安裝型）；⚠️授權重點：原廠下載頁明寫 Personal 版不得用於商用/營業環境，商用需 Pro/Enterprise 授權。與 HWiNFO、WizTree 同類，上線前要讓使用者知道。
- **Prime95** ✅ — ID `mersenne.prime95`（注意全小寫 mersenne）
  - 來源：https://winget.tech/app/prime95 ；https://wingetly.io/apps/mersenne/prime95
  - 結論：winget 有套件（ZIP 免安裝型），免費，無誤判問題。
- **FurMark** ✅ — ID `Geeks3D.FurMark.2`
  - 來源：https://everyversion.net/furmark-2/ ；https://winget.ragerworks.com/package/Geeks3D.FurMark.2
  - 結論：winget 有兩個並存套件：FurMark 2 用 `Geeks3D.FurMark.2`、FurMark 1 用 `Geeks3D.FurMark.1`（舊的無尾碼 `Geeks3D.FurMark` 已被拆分取代）。工具箱建議用 FurMark 2。免費，無已知普遍誤判。
- **MemTest86+** ➖ — 無 winget（開機映像）
  - 來源：https://www.memtest.org/
  - 結論：開機型工具本就不走 winget，設計正確：method=boot-image，官網提供 Windows USB Installer 與 ISO。免費（GPL-2.0、商用可）。注意 v9.x 尚未取得微軟 Secure Boot 簽署，部分主機需調整 Secure Boot 才能開機執行。
- **MemTest64** ➖ — winget 查不到
  - 來源：https://www.techpowerup.com/memtest64/ ；https://pcsoftwareguide.com/software/memtest64/
  - 結論：在 winget-pkgs 索引站多次搜尋**查不到 MemTest64 的 winget 套件，不猜 ID**。TechPowerUp 官方版即免安裝單檔 exe（免安裝、不寫登錄、不需管理員），method=portable 成立：作法為腳本直連 TechPowerUp 下載區，或自有上傳官方原檔（務必附 SHA256）。免費，無誤判問題。另注意其版本停留在 1.0（2017 年），定位為 Windows 內快篩，最終判定仍建議搭配 MemTest86+ 開機測。

## 驅動/移除

- **DDU** ✅ — ID `Wagnardsoft.DisplayDriverUninstaller`
  - 來源：https://winpkg.com/apps/Wagnardsoft.DisplayDriverUninstaller ；https://Winstall.App/apps/Wagnardsoft.DisplayDriverUninstaller
  - 結論：winget 有官方套件，免費；因會深刪驅動/登錄，行為敏感、少數防毒可能警示，屬預期內，建議安全模式使用。
- **Geek Uninstaller** ✅ — ID `GeekUninstaller.GeekUninstaller`
  - 來源：https://winget.tech/app/geek-uninstaller ；https://Winstall.App/apps/GeekUninstaller.GeekUninstaller
  - 結論：winget 有套件（ZIP 免安裝型），免費版可用（另有付費 Pro），無誤判問題。

## 網路

- **Advanced IP Scanner** ✅ — ID `Famatech.AdvancedIPScanner`
  - 來源：https://winget.tech/app/advanced-ip-scanner ；https://winpkg.pages.dev/apps/Famatech.AdvancedIPScanner
  - 結論：winget 有官方套件，免費。注意兩點：(1) 網路掃描工具易被部分防毒歸類為風險工具/PUA；(2) 現行版 2.5.4594.1 經 NVD 列有 CVE-2024-30376（本地權限提升），winget 目前也只收這一版，部署前建議使用者知悉，選單上可標註。

## Office（ODT，不查 winget）

- **ODT 官方下載頁**：https://www.microsoft.com/en-us/download/details.aspx?id=49117
  - 結論：自解壓 exe 內含 setup.exe 與範例 configuration.xml；部署指令為 `setup.exe /configure configuration.xml`（或先 `/download` 預抓離線檔）。微軟另有 Office Customization Tool（config.office.com）可視覺化產生 XML。
- **Microsoft 365 Apps**
  - 來源：https://learn.microsoft.com/nl-nl/microsoft-365-apps/insider/deploy/office-deployment-tool ；https://learn.microsoft.com/en-us/answers/questions/5978346/steps-to-create-offline-office-365-installation-fi
  - 結論：Product ID 企業版 = `O365ProPlusRetail`；中小企業版（Apps for business）= `O365BusinessRetail`。繁中 64-bit 寫法：
    ```xml
    <Configuration>
      <Add OfficeClientEdition="64" Channel="Current">
        <Product ID="O365ProPlusRetail">
          <Language ID="zh-tw" />
        </Product>
      </Add>
    </Configuration>
    ```
    只安裝不啟用：不寫 PIDKEY，裝完由客人自行登入其微軟帳號啟用，符合已定案的合法流程。
- **Office 2024**
  - 來源：https://licencehouse.com/blogs/guide/office-product-ids-proplus2024retail-odt（其 ID 表註明源自微軟官方 ODT Product ID 清單與 LTSC 部署指南）；https://learn.microsoft.com/en-us/answers/questions/6080695/getting-error-as-volume-licensed-version-of-ltsc-i
  - 結論：Product ID 依客人授權版本擇一，零售與大量授權**不可混用**（金鑰不互通）：
    - LTSC 大量授權（MAK/KMS）：`ProPlus2024Volume`，Channel 必須 `PerpetualVL2024`
    - LTSC Standard：`Standard2024Volume`，Channel `PerpetualVL2024`
    - 零售專業版：`ProPlus2024Retail`；家用及中小企業版：`HomeBusiness2024Retail`；家用版：`Home2024Retail`（零售版 Channel 用 `Current`）
  - LTSC 繁中 64-bit 範例：
    ```xml
    <Configuration>
      <Add OfficeClientEdition="64" Channel="PerpetualVL2024">
        <Product ID="ProPlus2024Volume">
          <Language ID="zh-tw" />
        </Product>
      </Add>
      <RemoveMSI />
    </Configuration>
    ```
    PIDKEY 只填客人自己的 MAK（或不填、裝後再啟用），工具箱不預置任何金鑰、不放啟用破解工具。

## 總結

- 26 項中：winget 社群 repo 已驗證 **21 項**；ODT 已驗證 **2 項**；免安裝官方版已驗證 **1 項**（MemTest64）；開機映像已驗證 **1 項**（MemTest86+）；需人工再確認 **1 項**（LINE）。
- winget 查不到（老實列出）：**LINE**（僅 msstore 來源）、**MemTest64**（改 portable）、**MemTest86+**（開機工具、改 boot-image，屬預期）。
- 商用授權警示（免費版限個人、維修營業使用需付費授權）：**HWiNFO、WizTree、OCCT** 三項，建議選單介面上標註或由使用者評估購買。
