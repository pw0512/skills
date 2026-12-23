#Requires -Version 5.1
<#
.SYNOPSIS
    为目标项目生成 / 校验文档目录骨架（文档规范）。

.DESCRIPTION
    幂等操作：目标项目中已存在且内容一致的文件一律跳过，不覆盖任何现有内容。
    重复执行只会补齐缺失项，因此可以安全地反复运行。

    骨架源取自本技能包内的：
      assets/skeleton  —— 规范类文件，逐字节复制，项目不应改动
      assets/seeds     —— 含项目专属内容的种子，按占位符生成

.PARAMETER Target
    目标项目根目录。默认当前工作目录。

.PARAMETER ProjectName
    目标项目名称，用于替换种子文件中的 {{PROJECT_NAME}}。默认取目标目录名。

.PARAMETER Check
    只校验不写入。逐项比对骨架源与目标项目：文件是否存在、内容是否被改动。
    有缺失或内容差异时返回退出码 2。供发版前或定期手工执行。

.PARAMETER Force
    覆盖已存在的规范类文件（assets/skeleton 内的文件）。**不影响种子文件。**

.PARAMETER ForceSeeds
    连种子文件 docs/README.md 一并覆盖。
    它承载项目专属内容（模块清单与交叉视图），**覆盖即丢失**，
    仅在确认不需要其中内容时使用。

.OUTPUTS
    退出码 0 = 成功 / 一致
    退出码 1 = 生成时存在冲突（已存在的文件内容有差异，未覆盖）
    退出码 2 = 校验不通过（-Check）

.NOTES
    跨平台：需要 PowerShell。Windows 自带 5.1+；Linux / macOS 需自行安装 PowerShell 7+（命令为 pwsh）。
    脚本内路径一律用正斜杠，两个平台通用。

    脚本含中文字面量，必须保存为 UTF-8 with BOM——Windows PowerShell 5.1 在无 BOM 时会按 GBK
    解析导致乱码报错；PowerShell 7 默认按 UTF-8 解析，不受此影响。

.EXAMPLE
    # 在目标项目根目录补全骨架
    .\init-docs.ps1

.EXAMPLE
    # 指定目标项目与项目名
    .\init-docs.ps1 -Target . -ProjectName "订单服务"

.EXAMPLE
    # 只校验不写入（发版前或定期手工执行，不改动任何文件）
    .\init-docs.ps1 -Target . -Check
#>
[CmdletBinding()]
param(
    [string]$Target = (Get-Location).Path,
    [string]$ProjectName,
    [switch]$Check,
    [switch]$Force,
    [switch]$ForceSeeds
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding $false

function Write-Head($t) { Write-Host ''; Write-Host "== $t" -ForegroundColor Cyan }
function Write-Item($tag, $t, $color) { Write-Host ("  [{0}] {1}" -f $tag, $t) -ForegroundColor $color }
# 路径一律使用正斜杠：Windows 上 PowerShell 会自动规范化，Linux/macOS 上本就是分隔符。

# ---------------------------------------------------------------------------
# 1. 定位骨架源（技能包布局：<skill>/scripts/ 与 <skill>/assets/）
# ---------------------------------------------------------------------------
$skillRoot = Split-Path $PSScriptRoot -Parent
$skeletonRoot = Join-Path $skillRoot 'assets/skeleton'
$seedsRoot = Join-Path $skillRoot 'assets/seeds'

$specInSkeleton = Join-Path $skeletonRoot 'docs/00-meta/文档规范.md'
if (-not (Test-Path $specInSkeleton)) {
    throw "骨架源无效：'$skeletonRoot' 下找不到 docs/00-meta/文档规范.md。请确认技能包完整。"
}

# 骨架文件清单 = 全量扫描。不做白名单维护：skeleton 目录里有什么就分发什么，
# 避免"新增骨架文件忘了改清单"导致新项目静默拿不到该文件。
function Get-SkeletonFiles([string]$root) {
    $prefix = (Resolve-Path $root).Path.TrimEnd('\', '/')
    Get-ChildItem -Recurse -File -Force $root |
        ForEach-Object { ($_.FullName.Substring($prefix.Length).TrimStart('\', '/')) -replace '\\', '/' } |
        Sort-Object
}

# 种子文件：目标路径 → assets/seeds 下的文件名（目标路径 ≠ 源文件名，故需显式映射）
$SeedMap = [ordered]@{
    'docs/README.md' = 'docs-README.md'
}

function Get-StandardVersion([string]$path) {
    if (-not (Test-Path $path)) { return '?' }
    $m = [regex]::Match([System.IO.File]::ReadAllText($path), '\*\*规范版本\*\*：v([0-9.]+)')
    if ($m.Success) { return $m.Groups[1].Value }
    return '?'
}

function Test-SameContent([string]$a, [string]$b) {
    if (-not (Test-Path $a) -or -not (Test-Path $b)) { return $false }
    return (Get-FileHash -Path $a -Algorithm SHA256).Hash -eq (Get-FileHash -Path $b -Algorithm SHA256).Hash
}

function Assert-IsProjectRoot([string]$t) {
    $isRepo = $false
    try {
        $topLevel = & git -C $t rev-parse --show-toplevel 2>$null
        if ($LASTEXITCODE -eq 0 -and $topLevel) { $isRepo = $true }
    } catch { }
    if (-not $isRepo) {
        Write-Host "注意：'$t' 不在 git 仓库内，请确认这是项目根目录。" -ForegroundColor Yellow
    }
}

# ---------------------------------------------------------------------------
# 2. 目标校验
# ---------------------------------------------------------------------------
$Target = (Resolve-Path $Target).Path
Assert-IsProjectRoot $Target
if (-not $ProjectName) { $ProjectName = Split-Path $Target -Leaf }

$skeletonFiles = @(Get-SkeletonFiles $skeletonRoot)

# ---------------------------------------------------------------------------
# 3. 校验模式：只读
# ---------------------------------------------------------------------------
if ($Check) {
    Write-Head "校验目标：$Target"
    $missing = New-Object System.Collections.ArrayList
    $differed = New-Object System.Collections.ArrayList
    $untouched = 0

    foreach ($rel in $skeletonFiles) {
        $src = Join-Path $skeletonRoot $rel
        $dst = Join-Path $Target $rel

        if (-not (Test-Path $dst)) {
            [void]$missing.Add($rel)
        } elseif (-not (Test-SameContent $src $dst)) {
            [void]$differed.Add($rel)
        } else {
            $untouched++
        }
    }

    $seedMissing = @()
    foreach ($dstRel in $SeedMap.Keys) {
        if (-not (Test-Path (Join-Path $Target $dstRel))) { $seedMissing += $dstRel }
    }

    $verSrc = Get-StandardVersion $specInSkeleton
    $verDst = Get-StandardVersion (Join-Path $Target 'docs/00-meta/文档规范.md')

    foreach ($rel in $missing) { Write-Item '缺失' $rel 'Red' }
    foreach ($rel in $differed) { Write-Item '内容不一致' $rel 'Yellow' }
    foreach ($rel in $seedMissing) { Write-Item '缺失' $rel 'Red' }
    if ($missing.Count -eq 0 -and $differed.Count -eq 0 -and $seedMissing.Count -eq 0) {
        Write-Item 'ok' "骨架文件 $untouched 项全部一致" 'DarkGray'
    }

    Write-Head "规范版本：本地 v$verDst / 源 v$verSrc"
    if ($verDst -ne '?' -and $verSrc -ne '?' -and $verDst -ne $verSrc) {
        Write-Item '注意' "本地规范落后于源，建议同步（各项目不得私自修改规范）" 'Yellow'
    }

    $problems = $missing.Count + $differed.Count + $seedMissing.Count
    if ($problems -gt 0) {
        Write-Host ''
        Write-Host "不合格：$problems 项待处理。" -ForegroundColor Red
        if ($differed.Count -gt 0) {
            Write-Host "  内容不一致的 $($differed.Count) 项，说明它们被改动过——规范类文件应由规范统一提供，请勿就地修改。" -ForegroundColor DarkGray
        }
        Write-Host "  执行不带 -Check 的同一命令即可补齐缺失项（不会覆盖已存在的文件）。" -ForegroundColor DarkGray
        exit 2
    }
    Write-Host ''
    Write-Host '通过：骨架完整且内容一致。' -ForegroundColor Green
    exit 0
}

# ---------------------------------------------------------------------------
# 4. 生成模式
# ---------------------------------------------------------------------------
Write-Head "生成骨架 → $Target"
Write-Host "  项目名称：$ProjectName" -ForegroundColor DarkGray
Write-Host "  规范版本：v$(Get-StandardVersion $specInSkeleton)" -ForegroundColor DarkGray

$created = New-Object System.Collections.ArrayList
$skipped = New-Object System.Collections.ArrayList
$overwritten = New-Object System.Collections.ArrayList
$conflicts = New-Object System.Collections.ArrayList
$protected = New-Object System.Collections.ArrayList

foreach ($rel in $skeletonFiles) {
    $src = Join-Path $skeletonRoot $rel
    $dst = Join-Path $Target $rel

    if (-not (Test-Path $dst)) {
        New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
        Copy-Item -Path $src -Destination $dst -Force
        [void]$created.Add($rel)
        continue
    }
    if (Test-SameContent $src $dst) {
        [void]$skipped.Add($rel)
        continue
    }
    if (-not $Force) {
        # 已存在但内容不同：不覆盖，交给人决策
        [void]$conflicts.Add($rel)
        continue
    }
    Copy-Item -Path $src -Destination $dst -Force
    [void]$overwritten.Add($rel)
}

foreach ($dstRel in $SeedMap.Keys) {
    $seed = Join-Path $seedsRoot $SeedMap[$dstRel]
    $dst = Join-Path $Target $dstRel

    if (-not (Test-Path $seed)) {
        Write-Item '警告' "骨架源缺少种子 $($SeedMap[$dstRel])" 'Yellow'
        [void]$conflicts.Add($dstRel)
        continue
    }

    if (Test-Path $dst) {
        if ($ForceSeeds) {
            $text = [System.IO.File]::ReadAllText($seed)
            $text = $text.Replace('{{PROJECT_NAME}}', $ProjectName).Replace('{{DATE}}', (Get-Date -Format 'yyyy-MM-dd'))
            [System.IO.File]::WriteAllText($dst, $text, $utf8)
            [void]$overwritten.Add($dstRel)
        } else {
            # 含项目专属内容，-Force 也不覆盖，必须显式 -ForceSeeds
            [void]$protected.Add($dstRel)
        }
        continue
    }

    $text = [System.IO.File]::ReadAllText($seed)
    $text = $text.Replace('{{PROJECT_NAME}}', $ProjectName).Replace('{{DATE}}', (Get-Date -Format 'yyyy-MM-dd'))
    New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
    [System.IO.File]::WriteAllText($dst, $text, $utf8)
    [void]$created.Add($dstRel)
}

# ---------------------------------------------------------------------------
# 5. 汇总
# ---------------------------------------------------------------------------
Write-Head '结果'
foreach ($f in $created) { Write-Item '新增' $f 'Green' }
foreach ($f in $overwritten) { Write-Item '覆盖' $f 'Yellow' }
foreach ($f in $conflicts) { Write-Item '冲突' $f 'Red' }
foreach ($f in $skipped) { Write-Item '跳过' $f 'DarkGray' }
foreach ($f in $protected) { Write-Item '受保护' $f 'Yellow' }

Write-Host ''
Write-Host ("新增 {0} / 跳过 {1} / 覆盖 {2} / 冲突 {3} / 受保护 {4}" -f $created.Count, $skipped.Count, $overwritten.Count, $conflicts.Count, $protected.Count) -ForegroundColor Cyan

if ($protected.Count -gt 0) {
    Write-Host ''
    Write-Host '受保护的文件含项目专属内容（模块清单与交叉视图），未做任何改动。' -ForegroundColor Yellow
    Write-Host '如需让规范提供的空白模板覆盖它们，请显式加 -ForceSeeds（会丢失现有内容）。' -ForegroundColor DarkGray
}

if ($conflicts.Count -gt 0) {
    Write-Host ''
    Write-Host '冲突：以下文件已存在但内容与规范不一致，未做改动。' -ForegroundColor Red
    Write-Host '  · 若属于项目的合理补充 → 保持现状，无需处理' -ForegroundColor DarkGray
    Write-Host '  · 若确认应同步为规范版本 → 用 -Force 覆盖' -ForegroundColor DarkGray
}

if ($created.Count -gt 0) {
    Write-Host ''
    Write-Host '后续两步：' -ForegroundColor Cyan
    Write-Host '  1. 填充 docs/README.md §3 的模块清单与交叉视图'
    Write-Host '  2. 按 docs/00-meta/文档规范.md §10 决策树，把已有文档归位'
}

if ($conflicts.Count -gt 0) { exit 1 }
exit 0
