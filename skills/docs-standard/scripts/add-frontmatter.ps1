#Requires -Version 5.1
<#
.SYNOPSIS
    为 Markdown 文档注入 Front-matter（默认不覆盖已有）。

.DESCRIPTION
    在文件头部插入符合文档规范 §6 的 Front-matter 块。
    必填：Title / Module / Type / Status。
    可选字段留空则**整行不写**——规范要求 Front-matter 不留空值。

    last_reviewed 按 Type 自动判定：**只有活文档**才写。
    活文档 = architecture / design / api / guide；
    其余（requirement / adr / release / prompt / meta）一律不写（规范 §6 + 术语表）。

    批量补 Front-matter 时逐篇调用本脚本即可，无需 read_file + 手工编辑。

.PARAMETER Target
    项目根目录。默认当前工作目录。

.PARAMETER Path
    文档路径，相对 Target，如 docs/03-design/订单导出.md

.PARAMETER Title
    标题（必填，须与正文 H1 一致）。

.PARAMETER Module
    模块 slug（必填，对齐代码包 / 类名）。

.PARAMETER Type
    文档类型（必填），与所在目录一致。决定是否写入 last_reviewed。

.PARAMETER Status
    状态（必填）：draft / active / deprecated / archived。

.PARAMETER Since
    可选，首次引入的迭代，YYYY-MM。

.PARAMETER LastReviewed
    可选。**不传时按 Type 自动判定**（活文档=今天，其余不写）。
    显式传入则以其为准；传 none 表示强制不写。

.PARAMETER Requirement
    可选，需求追溯相对路径。

.PARAMETER RelatedCode
    可选，代码路径，逗号分隔或多次传入。

.PARAMETER SupersededBy
    可选，取代者的相对路径。

.PARAMETER Force
    已存在 Front-matter 时覆盖，而不是跳过。

.EXAMPLE
    .\add-frontmatter.ps1 -Target . -Path docs/04-api/订单导出.md `
        -Title "订单导出" -Module order-export -Type api -Status active
    # api 是活文档 → 自动写入 last_reviewed = 今天

.EXAMPLE
    .\add-frontmatter.ps1 -Target . -Path docs/06-decisions/0001-xxx.md `
        -Title "xxx" -Module order-export -Type adr -Status active
    # adr 非活文档 → 不写 last_reviewed

.NOTES
    请用 `& <脚本>` 或 `powershell -File <脚本>` 调用；**不要点源**（`. <脚本>`），
    脚本内含 exit，点源会一并终止当前 PowerShell 会话。
    含中文字面量，必须保存为 UTF-8 with BOM。
#>
[CmdletBinding()]
param(
    [string]$Target = (Get-Location).Path,
    [Parameter(Mandatory = $true)][string]$Path,
    [Parameter(Mandatory = $true)][string]$Title,
    [Parameter(Mandatory = $true)][string]$Module,
    [Parameter(Mandatory = $true)]
    [ValidateSet('architecture', 'requirement', 'design', 'api', 'guide', 'adr', 'release', 'prompt', 'meta')]
    [string]$Type,
    [Parameter(Mandatory = $true)]
    [ValidateSet('draft', 'active', 'deprecated', 'archived')]
    [string]$Status,
    [string]$Since,
    [string]$LastReviewed,
    [string]$Requirement,
    [string[]]$RelatedCode,
    [string]$SupersededBy,
    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# 活文档范围，与规范 §6 / 术语表一致：只有这些 type 才写 last_reviewed
$LivingTypes = @('architecture', 'design', 'api', 'guide')

$abs = Join-Path $Target $Path
if (-not (Test-Path $abs -PathType Leaf)) {
    Write-Host "找不到文件：$abs" -ForegroundColor Red
    exit 1
}
$abs = (Resolve-Path $abs).Path

# 保留原文件的 BOM 状态
$bytes = [System.IO.File]::ReadAllBytes($abs)
$hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
$encRead = New-Object System.Text.UTF8Encoding $false
$text = [System.IO.File]::ReadAllText($abs, $encRead)

$nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = $text -split "`r?`n"

# 定位已有 Front-matter（若存在）
$endIdx = -1
if ($lines.Count -gt 0 -and $lines[0].Trim() -eq '---') {
    for ($i = 1; $i -lt $lines.Count; $i++) {
        if ($lines[$i].Trim() -eq '---') { $endIdx = $i; break }
    }
}
$hasFm = ($endIdx -ge 0)

if ($hasFm -and -not $Force) {
    Write-Host "已有 Front-matter，跳过（需覆盖请加 -Force）：$Path" -ForegroundColor Yellow
    exit 0
}

# last_reviewed：显式传参优先；未传时按 type 判定（非活文档不写）
if (-not $PSBoundParameters.ContainsKey('LastReviewed')) {
    if ($LivingTypes -contains $Type) { $LastReviewed = (Get-Date -Format 'yyyy-MM-dd') }
    else { $LastReviewed = 'none' }
}
if ($LastReviewed -eq 'none') { $LastReviewed = '' }

# 构造 Front-matter 块（可选字段无值时不写）
$block = New-Object System.Collections.ArrayList
[void]$block.Add('---')
[void]$block.Add("title: $Title")
[void]$block.Add("module: $Module")
[void]$block.Add("type: $Type")
[void]$block.Add("status: $Status")
if ($Since) { [void]$block.Add("since: $Since") }
if ($LastReviewed) { [void]$block.Add("last_reviewed: $LastReviewed") }
if ($Requirement) { [void]$block.Add("requirement: $Requirement") }

if ($RelatedCode -and $RelatedCode.Count -gt 0) {
    $codes = @()
    foreach ($c in $RelatedCode) {
        $codes += @(($c -split ',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    }
    if ($codes.Count -gt 0) {
        [void]$block.Add('related_code:')
        foreach ($c in $codes) { [void]$block.Add("  - $c") }
    }
}

if ($SupersededBy) { [void]$block.Add("superseded_by: $SupersededBy") }
[void]$block.Add('---')

# 正文：已有 Front-matter 时替换旧块，否则整体保留
if ($hasFm) {
    if ($endIdx + 1 -lt $lines.Count) {
        $body = ($lines[($endIdx + 1)..($lines.Count - 1)] -join $nl)
    }
    else {
        $body = ''
    }
}
else {
    $body = $text
}

$body = $body.TrimStart("`r", "`n")
$newText = (($block -join $nl) + $nl + $nl + $body)

if ($body.Length -gt 0 -and -not $newText.EndsWith($nl)) { $newText += $nl }

$encWrite = New-Object System.Text.UTF8Encoding $hasBom
[System.IO.File]::WriteAllText($abs, $newText, $encWrite)

$action = if ($hasFm) { '已覆盖' } else { '已注入' }
Write-Host "$action Front-matter：$Path" -ForegroundColor Green
Write-Host ("  title={0}  module={1}  type={2}  status={3}" -f $Title, $Module, $Type, $Status) -ForegroundColor DarkGray
if ($LastReviewed) {
    Write-Host "  last_reviewed=$LastReviewed（$Type 属活文档）" -ForegroundColor DarkGray
}
else {
    Write-Host "  last_reviewed 未写入（$Type 非活文档，符合规范 §6）" -ForegroundColor DarkGray
}
