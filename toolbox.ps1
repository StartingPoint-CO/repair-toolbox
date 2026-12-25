#requires -Version 5.1
# ============================================================
#  起點維修工具箱 v2（StartingPoint Repair Toolbox）
#  用途：在客人電腦上一行指令叫出選單，勾選後自動下載 / 安裝維修工具。
#  用法（短網址）：irm https://startingpoint-co.github.io/toolbox.ps1 | iex
#  注意：本檔案必須以 UTF-8 with BOM 儲存，繁中訊息才不會在 PS 5.1 亂碼。
# ============================================================

# ===== 設定區（上線前要改的地方都在這）=====
$ManifestUrl  = "https://raw.githubusercontent.com/StartingPoint-CO/repair-toolbox/main/tools.json"   # 工具清單網址
$ToolboxUrl   = "https://raw.githubusercontent.com/StartingPoint-CO/repair-toolbox/main/toolbox.ps1"  # 本腳本網址（管理員重啟時用）
$PortableRoot = "$env:ProgramData\RepairToolbox"   # 免安裝工具、開機映像、log 的存放根目錄

# 讓舊系統也能用 TLS 1.2 抓 HTTPS
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }

# ===== 管理員權限檢查 =====
function Test-IsAdmin {
    $identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Restart-AsAdmin {
    # 非管理員時，以 RunAs 重新啟動自己：
    #  1) 本機檔案直接執行（有 $PSCommandPath）→ 用 -File 重新開啟該檔案。
    #  2) irm | iex 情境（沒有檔案路徑）→ 開新的管理員 PowerShell，
    #     改從 $ToolboxUrl 重新抓取腳本執行，所以改版只要更新 repo 即可。
    try {
        if ($PSCommandPath) {
            Start-Process powershell.exe -Verb RunAs -ArgumentList @(
                '-NoExit', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`""
            )
        } else {
            $cmd = "irm '$ToolboxUrl' | iex"
            Start-Process powershell.exe -Verb RunAs -ArgumentList @(
                '-NoExit', '-STA', '-ExecutionPolicy', 'Bypass', '-Command', $cmd
            )
        }
    } catch {
        Write-Host "無法取得管理員權限：$($_.Exception.Message)" -ForegroundColor Red
    }
}

if (-not (Test-IsAdmin)) {
    Write-Host "起點維修工具箱需要管理員權限，已嘗試以管理員身分重新開啟，請在跳出的視窗按「是」。" -ForegroundColor Yellow
    Restart-AsAdmin
    return
}

# ===== 目錄與 Log =====
$LogDir = Join-Path $PortableRoot "logs"
foreach ($d in @($PortableRoot, $LogDir, (Join-Path $PortableRoot "BootImages"), (Join-Path $PortableRoot "Downloads"))) {
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
}
$script:LogFile = Join-Path $LogDir ("toolbox-{0}.log" -f (Get-Date -Format "yyyyMMdd-HHmm"))
$script:LogTextBox = $null   # GUI 建好後會指過來

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $line = "[{0}] [{1}] {2}" -f (Get-Date -Format "HH:mm:ss"), $Level, $Message
    try { Add-Content -Path $script:LogFile -Value $line -Encoding UTF8 } catch { }
    if ($script:LogTextBox) {
        $script:LogTextBox.AppendText($line + "`r`n")
        [System.Windows.Forms.Application]::DoEvents()
    }
    Write-Host $line
}

function Get-SafeName {
    # 把工具名稱轉成安全的資料夾名稱（去掉路徑非法字元）
    param([string]$Name)
    $invalid = [IO.Path]::GetInvalidFileNameChars()
    $safe = -join ($Name.ToCharArray() | Where-Object { $invalid -notcontains $_ })
    return $safe.Trim()
}

function Get-Prop {
    # 安全讀取 JSON 物件屬性，沒有就回傳 $null
    param($Obj, [string]$Name)
    if ($null -eq $Obj) { return $null }
    if ($Obj.PSObject.Properties.Name -contains $Name) { return $Obj.$Name }
    return $null
}

# ===== 抓工具清單 =====
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Write-Host "正在下載工具清單：$ManifestUrl"
try {
    $Tools = Invoke-RestMethod -Uri $ManifestUrl -UseBasicParsing -ErrorAction Stop
} catch {
    [System.Windows.Forms.MessageBox]::Show(
        "下載工具清單失敗，請確認網路連線。`r`n`r`n網址：$ManifestUrl`r`n錯誤：$($_.Exception.Message)",
        "起點維修工具箱", "OK", "Error") | Out-Null
    return
}
if (-not $Tools -or $Tools.Count -eq 0) {
    [System.Windows.Forms.MessageBox]::Show("工具清單是空的，請檢查 tools.json。", "起點維修工具箱", "OK", "Error") | Out-Null
    return
}

# method 顯示標籤
$MethodLabel = @{
    'winget'     = 'winget'
    'portable'   = '免安裝'
    'installer'  = '安裝檔'
    'odt'        = 'ODT 部署'
    'boot-image' = '開機映像'
}

function Test-HasNote {
    # licenseNote 不是單純「免費」、或 avNote 不是單純「無」時，視為有備註要標 *
    param($Tool)
    $lic = Get-Prop $Tool 'licenseNote'
    $av  = Get-Prop $Tool 'avNote'
    if ($lic -and $lic -ne '免費') { return $true }
    if ($av -and $av -ne '無') { return $true }
    return $false
}

# ============================================================
#  安裝函數區
# ============================================================
function Download-File {
    param([string]$Url, [string]$OutFile)
    Write-Log "下載：$Url"
    try {
        Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing -ErrorAction Stop
        return $true
    } catch {
        Write-Log "下載失敗：$($_.Exception.Message)" "ERROR"
        return $false
    }
}

function Test-FileHashOk {
    # manifest 有給 sha256 才驗；沒給（$null/空）直接視為通過，不報錯
    param([string]$Path, $Expected)
    if (-not $Expected) { return $true }
    $actual = (Get-FileHash -Path $Path -Algorithm SHA256).Hash
    if ($actual -ieq $Expected) {
        Write-Log "SHA256 驗證通過：$Path"
        return $true
    }
    Write-Log "SHA256 驗證失敗（預期 $Expected，實際 $actual），已刪除檔案。" "ERROR"
    Remove-Item $Path -Force -ErrorAction SilentlyContinue
    return $false
}

function Get-DownloadUrl {
    # 優先用 tools.json 的 downloadUrl（直連/自有上傳）；沒填就退回 officialUrl
    param($Tool)
    $u = Get-Prop $Tool 'downloadUrl'
    if ($u) { return $u }
    return (Get-Prop $Tool 'officialUrl')
}

function Install-WingetTool {
    param($Tool)
    $id = Get-Prop $Tool 'wingetId'
    if (-not $id) { Write-Log "wingetId 未設定，跳過。" "ERROR"; return $false }
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Log "找不到 winget。請先從 Microsoft Store 更新「App Installer」後再重試，本項跳過。" "WARN"
        return $false
    }
    $args = @('install', '--id', $id, '-e', '--accept-source-agreements', '--accept-package-agreements', '--silent')
    $src = Get-Prop $Tool 'source'
    if ($src) { $args += @('--source', $src) }   # 例：LINE 走 msstore 來源
    Write-Log "winget 安裝：$id"
    $p = Start-Process winget -ArgumentList $args -Wait -PassThru -NoNewWindow
    if ($p.ExitCode -eq 0) {
        Write-Log "winget 安裝完成：$($Tool.name)（ExitCode 0）"
        return $true
    }
    Write-Log "winget 安裝失敗：$($Tool.name)（ExitCode $($p.ExitCode)）" "ERROR"
    return $false
}

function Install-PortableTool {
    param($Tool)
    $dir = Join-Path $PortableRoot (Get-SafeName $Tool.name)
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $url = Get-DownloadUrl $Tool
    $fileName = [IO.Path]::GetFileName(([Uri]$url).AbsolutePath)
    $ext = [IO.Path]::GetExtension($fileName).ToLower()
    if ($ext -notin @('.zip', '.exe')) {
        Write-Log "此項尚無直連下載網址（tools.json 的 downloadUrl 未填，officialUrl 不是檔案），請先補上直連或自有上傳網址。" "ERROR"
        return $false
    }
    $dest = Join-Path $dir $fileName
    if (-not (Download-File $url $dest)) { return $false }
    if (-not (Test-FileHashOk $dest (Get-Prop $Tool 'sha256'))) { return $false }
    if ($ext -eq '.zip') {
        try {
            Expand-Archive -Path $dest -DestinationPath $dir -Force -ErrorAction Stop
            Write-Log "已解壓到：$dir"
        } catch {
            Write-Log "解壓失敗：$($_.Exception.Message)" "ERROR"
            return $false
        }
    } else {
        Write-Log "免安裝程式已就緒：$dest"
    }
    return $true
}

function Install-InstallerTool {
    param($Tool)
    $dir = Join-Path (Join-Path $PortableRoot "Downloads") (Get-SafeName $Tool.name)
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $url = Get-DownloadUrl $Tool
    $fileName = [IO.Path]::GetFileName(([Uri]$url).AbsolutePath)
    $dest = Join-Path $dir $fileName
    if (-not (Download-File $url $dest)) { return $false }
    if (-not (Test-FileHashOk $dest (Get-Prop $Tool 'sha256'))) { return $false }
    $silent = Get-Prop $Tool 'silentArgs'
    if (-not $silent) { $silent = '/S' }
    Write-Log "執行安裝程式：$fileName $silent"
    $p = Start-Process $dest -ArgumentList $silent -Wait -PassThru
    if ($p.ExitCode -eq 0 -or $p.ExitCode -eq 3010) {
        if ($p.ExitCode -eq 3010) { Write-Log "安裝完成，但需要重新開機才生效。" "WARN" }
        return $true
    }
    Write-Log "安裝程式結束，ExitCode $($p.ExitCode)" "ERROR"
    return $false
}

function Get-OdtSetup {
    # 取得 ODT 的 setup.exe（共用一份，放在 $PortableRoot\ODT\）
    # 下載順序：tools.json 的 odtDownloadUrl → 從微軟官方下載頁解析直連 exe 連結
    param($Tool)
    $odtDir = Join-Path $PortableRoot "ODT"
    if (-not (Test-Path $odtDir)) { New-Item -ItemType Directory -Path $odtDir -Force | Out-Null }
    $setupPath = Join-Path $odtDir "setup.exe"
    if (Test-Path $setupPath) { return $setupPath }

    $url = Get-Prop $Tool 'odtDownloadUrl'
    if (-not $url) {
        try {
            $page = Invoke-WebRequest -Uri "https://www.microsoft.com/en-us/download/details.aspx?id=49117" -UseBasicParsing -ErrorAction Stop
            $m = [regex]::Match($page.Content, 'https://download\.microsoft\.com/download/[^"'']*officedeploymenttool[^"'']*\.exe')
            if ($m.Success) { $url = $m.Value }
        } catch { }
    }
    if (-not $url) {
        Write-Log "無法取得 ODT 下載網址，請在 tools.json 補上 odtDownloadUrl。" "ERROR"
        return $null
    }
    $odtExe = Join-Path $odtDir "officedeploymenttool.exe"
    if (-not (Download-File $url $odtExe)) { return $null }
    # ODT 下載檔是自解壓 exe，用 /extract 解出 setup.exe
    $p = Start-Process $odtExe -ArgumentList @('/quiet', "/extract:$odtDir") -Wait -PassThru
    if (-not (Test-Path $setupPath)) {
        Write-Log "ODT 解壓後找不到 setup.exe（ExitCode $($p.ExitCode)）。" "ERROR"
        return $null
    }
    return $setupPath
}

function Install-OdtTool {
    param($Tool)
    $setup = Get-OdtSetup $Tool
    if (-not $setup) { return $false }
    $productId = Get-Prop $Tool 'odtProductId'
    $channel   = Get-Prop $Tool 'odtChannel'
    if (-not $productId -or -not $channel) {
        Write-Log "tools.json 缺少 odtProductId / odtChannel，跳過。" "ERROR"
        return $false
    }
    # 產生 configuration.xml：繁中、64-bit、只安裝不啟用（不寫 PIDKEY）
    $removeMsi = ""
    if ($channel -eq 'PerpetualVL2024') { $removeMsi = "`r`n  <RemoveMSI />" }
    $xml = @"
<Configuration>
  <Add OfficeClientEdition="64" Channel="$channel">
    <Product ID="$productId">
      <Language ID="zh-tw" />
    </Product>
  </Add>$removeMsi
</Configuration>
"@
    $workDir = Join-Path (Join-Path $PortableRoot "ODT") (Get-SafeName $Tool.name)
    if (-not (Test-Path $workDir)) { New-Item -ItemType Directory -Path $workDir -Force | Out-Null }
    $configPath = Join-Path $workDir "configuration.xml"
    Set-Content -Path $configPath -Value $xml -Encoding UTF8
    Write-Log "ODT 部署：Product=$productId Channel=$channel（只安裝，啟用由客人自行登入/輸入金鑰）"
    $p = Start-Process $setup -ArgumentList @('/configure', "`"$configPath`"") -Wait -PassThru
    if ($p.ExitCode -eq 0) { return $true }
    Write-Log "ODT 部署失敗，ExitCode $($p.ExitCode)" "ERROR"
    return $false
}

function Install-BootImage {
    param($Tool)
    $dir = Join-Path $PortableRoot "BootImages"
    $url = Get-DownloadUrl $Tool
    $fileName = [IO.Path]::GetFileName(([Uri]$url).AbsolutePath)
    $ext = [IO.Path]::GetExtension($fileName).ToLower()
    if ($ext -notin @('.iso', '.img', '.zip')) {
        Write-Log "此項尚無直連映像網址（tools.json 的 downloadUrl 未填），請先補上官方 ISO 直連或自有上傳網址。" "ERROR"
        return $false
    }
    $dest = Join-Path $dir $fileName
    if (-not (Download-File $url $dest)) { return $false }
    if (-not (Test-FileHashOk $dest (Get-Prop $Tool 'sha256'))) { return $false }
    Write-Log "開機映像已下載到：$dest" "WARN"
    Write-Log "請自行用 Rufus 或 Ventoy 把映像寫入隨身碟後再開機使用（本工具不會自動寫入任何磁碟）。" "WARN"
    $av = Get-Prop $Tool 'avNote'
    if ($av -and $av -ne '無') { Write-Log "注意：$av" "WARN" }
    return $true
}

# ============================================================
#  GUI 區（起點維修工具箱 v2：深色主題＋金色標題，分類大標題分區）
# ============================================================
$CBack    = [System.Drawing.Color]::FromArgb(11, 13, 16)      # 深炭黑（與其他起點工具一致）
$CPanel   = [System.Drawing.Color]::FromArgb(23, 27, 33)      # 分類標題列底色
$CGold    = [System.Drawing.Color]::FromArgb(245, 179, 1)     # 琥珀金
$CWhite   = [System.Drawing.Color]::FromArgb(240, 242, 245)
$CGray    = [System.Drawing.Color]::FromArgb(154, 163, 173)
$CInput   = [System.Drawing.Color]::FromArgb(18, 21, 26)
$FontUI   = "Microsoft JhengHei UI"

$form = New-Object System.Windows.Forms.Form
$form.Text = "起點維修工具箱"
$form.Size = New-Object System.Drawing.Size(920, 780)
$form.MinimumSize = New-Object System.Drawing.Size(760, 620)
$form.StartPosition = "CenterScreen"
$form.BackColor = $CBack
$form.ForeColor = $CWhite
$form.Font = New-Object System.Drawing.Font($FontUI, 10)

# ===== 頂部標題區 =====
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = "起點維修工具箱"
$lblTitle.Font = New-Object System.Drawing.Font($FontUI, 21, [System.Drawing.FontStyle]::Bold)
$lblTitle.ForeColor = $CGold
$lblTitle.Location = New-Object System.Drawing.Point(18, 10)
$lblTitle.Size = New-Object System.Drawing.Size(500, 40)
$form.Controls.Add($lblTitle)

$lblSub = New-Object System.Windows.Forms.Label
$lblSub.Text = "勾選要安裝的工具，按「開始安裝」逐項處理（單項失敗不會中斷全部）。共 $($Tools.Count) 項工具。"
$lblSub.Font = New-Object System.Drawing.Font($FontUI, 9.5)
$lblSub.ForeColor = $CGray
$lblSub.Location = New-Object System.Drawing.Point(20, 54)
$lblSub.Size = New-Object System.Drawing.Size(700, 20)
$form.Controls.Add($lblSub)

$lblSearch = New-Object System.Windows.Forms.Label
$lblSearch.Text = "搜尋："
$lblSearch.ForeColor = $CGray
$lblSearch.Font = New-Object System.Drawing.Font($FontUI, 10)
$lblSearch.Location = New-Object System.Drawing.Point(20, 84)
$lblSearch.Size = New-Object System.Drawing.Size(46, 24)
$form.Controls.Add($lblSearch)

$txtSearch = New-Object System.Windows.Forms.TextBox
$txtSearch.Location = New-Object System.Drawing.Point(68, 82)
$txtSearch.Size = New-Object System.Drawing.Size(300, 26)
$txtSearch.BackColor = $CInput
$txtSearch.ForeColor = $CWhite
$txtSearch.BorderStyle = "FixedSingle"
$form.Controls.Add($txtSearch)

# ===== 捲動工具區 =====
$scroll = New-Object System.Windows.Forms.Panel
$scroll.Location = New-Object System.Drawing.Point(12, 116)
$scroll.Size = New-Object System.Drawing.Size(880, 380)
$scroll.Anchor = "Top,Bottom,Left,Right"
$scroll.AutoScroll = $true
$scroll.BackColor = $CBack
$form.Controls.Add($scroll)

# 依 category 分組，維持清單原始順序
$catOrder = @()
$catTools = @{}
foreach ($tool in $Tools) {
    $cat = Get-Prop $tool 'category'
    if (-not $catTools.ContainsKey($cat)) { $catTools[$cat] = @(); $catOrder += $cat }
    $catTools[$cat] += $tool
}

$script:Sections = @()   # 每個分類：@{ Panel; Rows = @(@{ Panel; Check; Tool }) }

function Get-NoteText {
    param($Tool)
    $parts = @()
    $lic = Get-Prop $Tool 'licenseNote'
    if ($lic -and $lic -ne '免費') { $parts += "授權：$lic" }
    $av = Get-Prop $Tool 'avNote'
    if ($av -and $av -ne '無') { $parts += "注意：$av" }
    $nt = Get-Prop $Tool 'notes'
    if ($nt) { $parts += $nt }
    return ($parts -join "　｜　")
}

foreach ($cat in $catOrder) {
    $sec = New-Object System.Windows.Forms.Panel
    $sec.BackColor = $CBack
    $sec.Dock = "Top"

    $hdr = New-Object System.Windows.Forms.Panel
    $hdr.Location = New-Object System.Drawing.Point(0, 6)
    $hdr.Size = New-Object System.Drawing.Size(860, 42)
    $hdr.BackColor = $CPanel
    $sec.Controls.Add($hdr)

    $lblCat = New-Object System.Windows.Forms.Label
    $lblCat.Text = $cat
    $lblCat.Font = New-Object System.Drawing.Font($FontUI, 14, [System.Drawing.FontStyle]::Bold)
    $lblCat.ForeColor = $CGold
    $lblCat.Location = New-Object System.Drawing.Point(14, 7)
    $lblCat.Size = New-Object System.Drawing.Size(420, 30)
    $hdr.Controls.Add($lblCat)

    $lblCnt = New-Object System.Windows.Forms.Label
    $lblCnt.Text = "$($catTools[$cat].Count) 項"
    $lblCnt.Font = New-Object System.Drawing.Font($FontUI, 9.5)
    $lblCnt.ForeColor = $CGray
    $lblCnt.Location = New-Object System.Drawing.Point(440, 12)
    $lblCnt.Size = New-Object System.Drawing.Size(80, 22)
    $hdr.Controls.Add($lblCnt)

    $btnCat = New-Object System.Windows.Forms.Button
    $btnCat.Text = "全選本類"
    $btnCat.Font = New-Object System.Drawing.Font($FontUI, 9)
    $btnCat.FlatStyle = "Flat"
    $btnCat.FlatAppearance.BorderColor = $CGold
    $btnCat.ForeColor = $CGold
    $btnCat.BackColor = $CPanel
    $btnCat.Size = New-Object System.Drawing.Size(96, 28)
    $btnCat.Location = New-Object System.Drawing.Point(748, 7)
    $btnCat.Anchor = "Top,Right"
    $hdr.Controls.Add($btnCat)

    $rows = @()
    foreach ($tool in $catTools[$cat]) {
        $row = New-Object System.Windows.Forms.Panel
        $row.BackColor = $CBack

        $chk = New-Object System.Windows.Forms.CheckBox
        $chk.Text = $tool.name
        $chk.Font = New-Object System.Drawing.Font($FontUI, 11.5)
        $chk.ForeColor = $CWhite
        $chk.Location = New-Object System.Drawing.Point(18, 5)
        $chk.Size = New-Object System.Drawing.Size(560, 26)
        $chk.Tag = $tool
        $row.Controls.Add($chk)

        $method = Get-Prop $tool 'method'
        $mlabel = $MethodLabel[$method]
        if (-not $mlabel) { $mlabel = $method }
        $lblM = New-Object System.Windows.Forms.Label
        $lblM.Text = $mlabel
        $lblM.Font = New-Object System.Drawing.Font($FontUI, 9)
        $lblM.ForeColor = $CGray
        $lblM.TextAlign = "MiddleRight"
        $lblM.Size = New-Object System.Drawing.Size(120, 22)
        $lblM.Location = New-Object System.Drawing.Point(724, 7)
        $lblM.Anchor = "Top,Right"
        $row.Controls.Add($lblM)

        $note = Get-NoteText $tool
        $rowH = 36
        if ($note) {
            $lines = [Math]::Ceiling($note.Length / 78.0)
            if ($lines -lt 1) { $lines = 1 }
            $lblN = New-Object System.Windows.Forms.Label
            $lblN.Text = $note
            $lblN.Font = New-Object System.Drawing.Font($FontUI, 8.5)
            $lblN.ForeColor = $CGray
            $lblN.Location = New-Object System.Drawing.Point(40, 31)
            $lblN.Size = New-Object System.Drawing.Size(680, (16 * $lines + 4))
            $row.Controls.Add($lblN)
            $rowH = 36 + 16 * $lines
        }
        $row.Height = $rowH
        $sec.Controls.Add($row)
        $rows += @{ Panel = $row; Check = $chk; Tool = $tool }
    }

    $secObj = @{ Panel = $sec; Rows = $rows }
    $script:Sections += $secObj

    # 全選本類：本類全勾時改為全取消，否則全勾
    $btnCat.Tag = $secObj
    $btnCat.Add_Click({
        $s = $this.Tag
        $allChecked = $true
        foreach ($r in $s.Rows) { if (-not $r.Check.Checked) { $allChecked = $false } }
        foreach ($r in $s.Rows) { $r.Check.Checked = (-not $allChecked) }
    })
}

# 分類區塊以 Dock=Top 堆疊：反向加入，畫面順序才會與清單一致
for ($i = $script:Sections.Count - 1; $i -ge 0; $i--) {
    [void]$scroll.Controls.Add($script:Sections[$i].Panel)
}

function Layout-Sections {
    $w = $scroll.ClientSize.Width - 26
    if ($w -lt 400) { $w = 400 }
    foreach ($s in $script:Sections) {
        $s.Panel.Width = $w
        $y = 54
        foreach ($r in $s.Rows) {
            if ($r.Panel.Visible) {
                $r.Panel.Location = New-Object System.Drawing.Point(0, $y)
                $r.Panel.Width = $w
                $y += $r.Panel.Height
            }
        }
        $s.Panel.Height = $y + 8
    }
}
Layout-Sections
$scroll.Add_Resize({ Layout-Sections })

$txtSearch.Add_TextChanged({
    $q = $txtSearch.Text.Trim()
    foreach ($s in $script:Sections) {
        $anyVisible = $false
        foreach ($r in $s.Rows) {
            $vis = ($q -eq "" -or $r.Tool.name -like "*$q*")
            $r.Panel.Visible = $vis
            if ($vis) { $anyVisible = $true }
        }
        $s.Panel.Visible = $anyVisible
    }
    Layout-Sections
})

# ===== 按鈕列 =====
$btnBar = New-Object System.Windows.Forms.Panel
$btnBar.Location = New-Object System.Drawing.Point(12, 504)
$btnBar.Size = New-Object System.Drawing.Size(880, 48)
$btnBar.Anchor = "Bottom,Left,Right"
$btnBar.BackColor = $CBack
$form.Controls.Add($btnBar)

function New-BarButton {
    param([string]$Text, [int]$X, [int]$W, [bool]$Accent = $false)
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $Text
    $b.Location = New-Object System.Drawing.Point($X, 6)
    $b.Size = New-Object System.Drawing.Size($W, 36)
    $b.Font = New-Object System.Drawing.Font($FontUI, 10.5, [System.Drawing.FontStyle]::Bold)
    $b.FlatStyle = "Flat"
    if ($Accent) {
        $b.BackColor = $CGold
        $b.ForeColor = [System.Drawing.Color]::FromArgb(11, 13, 16)
        $b.FlatAppearance.BorderColor = $CGold
    } else {
        $b.BackColor = $CPanel
        $b.ForeColor = $CWhite
        $b.FlatAppearance.BorderColor = $CGray
    }
    $btnBar.Controls.Add($b)
    return $b
}

$btnAll     = New-BarButton "全選" 0 84
$btnNone    = New-BarButton "全不選" 94 84
$btnInstall = New-BarButton "開始安裝" 188 140 $true
$btnFolder  = New-BarButton "開啟免安裝工具資料夾" 338 190

$btnAll.Add_Click({ foreach ($s in $script:Sections) { foreach ($r in $s.Rows) { $r.Check.Checked = $true } } })
$btnNone.Add_Click({ foreach ($s in $script:Sections) { foreach ($r in $s.Rows) { $r.Check.Checked = $false } } })
$btnFolder.Add_Click({
    if (-not (Test-Path $PortableRoot)) { New-Item -ItemType Directory -Path $PortableRoot -Force | Out-Null }
    Start-Process explorer.exe $PortableRoot
})

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = "就緒"
$lblStatus.ForeColor = $CGray
$lblStatus.Font = New-Object System.Drawing.Font($FontUI, 10)
$lblStatus.Location = New-Object System.Drawing.Point(548, 14)
$lblStatus.Size = New-Object System.Drawing.Size(320, 24)
$lblStatus.Anchor = "Top,Right"
$btnBar.Controls.Add($lblStatus)

# ===== Log 區 =====
$logBox = New-Object System.Windows.Forms.TextBox
$logBox.Location = New-Object System.Drawing.Point(12, 560)
$logBox.Size = New-Object System.Drawing.Size(880, 168)
$logBox.Anchor = "Bottom,Left,Right"
$logBox.Multiline = $true
$logBox.ReadOnly = $true
$logBox.ScrollBars = "Vertical"
$logBox.BackColor = $CInput
$logBox.ForeColor = [System.Drawing.Color]::FromArgb(207, 212, 218)
$logBox.BorderStyle = "FixedSingle"
$logBox.Font = New-Object System.Drawing.Font("Consolas", 9)
$form.Controls.Add($logBox)
$script:LogTextBox = $logBox

# ===== 開始安裝 =====
$btnInstall.Add_Click({
    $checked = @()
    foreach ($s in $script:Sections) { foreach ($r in $s.Rows) { if ($r.Check.Checked) { $checked += $r } } }
    if ($checked.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show("尚未勾選任何工具。", "起點維修工具箱", "OK", "Information") | Out-Null
        return
    }
    $btnInstall.Enabled = $false
    $btnAll.Enabled = $false
    $btnNone.Enabled = $false
    $okList = @()
    $failList = @()
    $idx = 0
    foreach ($r in $checked) {
        $idx++
        $tool = $r.Tool
        $lblStatus.Text = "進度 $idx / $($checked.Count)：$($tool.name)"
        Write-Log "===== ($idx/$($checked.Count)) 開始處理：$($tool.name) [$(Get-Prop $tool 'method')] ====="
        $result = $false
        try {
            switch (Get-Prop $tool 'method') {
                'winget'     { $result = Install-WingetTool $tool }
                'portable'   { $result = Install-PortableTool $tool }
                'installer'  { $result = Install-InstallerTool $tool }
                'odt'        { $result = Install-OdtTool $tool }
                'boot-image' { $result = Install-BootImage $tool }
                default      { Write-Log "未知的 method：$(Get-Prop $tool 'method')" "ERROR" }
            }
        } catch {
            Write-Log "處理時發生例外：$($_.Exception.Message)" "ERROR"
            $result = $false
        }
        if ($result) {
            $okList += $tool.name
            Write-Log "結果：成功 — $($tool.name)"
        } else {
            $failList += $tool.name
            Write-Log "結果：失敗 — $($tool.name)" "ERROR"
        }
        $r.Check.Checked = $false
    }
    $lblStatus.Text = "完成：成功 $($okList.Count)、失敗 $($failList.Count)"
    Write-Log "===== 彙總：成功 $($okList.Count) 項、失敗 $($failList.Count) 項 ====="
    $summary = "成功 $($okList.Count) 項、失敗 $($failList.Count) 項。"
    if ($failList.Count -gt 0) { $summary += "`r`n失敗項目：`r`n- " + ($failList -join "`r`n- ") }
    $summary += "`r`n`r`nLog 檔案：$($script:LogFile)"
    [System.Windows.Forms.MessageBox]::Show($summary, "起點維修工具箱 — 執行結果", "OK", "Information") | Out-Null
    $btnInstall.Enabled = $true
    $btnAll.Enabled = $true
    $btnNone.Enabled = $true
})

Write-Log "起點維修工具箱啟動，共載入 $($Tools.Count) 項工具。Log：$($script:LogFile)"
[void]$form.ShowDialog()
