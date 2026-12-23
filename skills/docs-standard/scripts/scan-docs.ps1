#Requires -Version 5.1
<#
.SYNOPSIS
    盘点 docs/ 存量文档，输出分类决策表（只读）。

.DESCRIPTION
    逐个扫描 *.md，输出【相对路径 / 行数 / Front-matter 有无 / module / type / status】，
    以及每个文件的「首个 H1 标题」——标题足以判断内容归属，无需通读正文。
    供 AI 或人做「原文件 → 目标位置」的分类决策，避免把全文读进上下文。

    默认跳过 00-meta/ 与 README.md（骨架文件）；用 -IncludeStandard 全量输出。

.PARAMETER Target
    项目根目录。默认当前工作目录。

.PARAMETER Path
    相对 Target 的文档根目录，默认 docs。

.PARAMETER Csv
    以 CSV 输出，便于程序处理；默认输出 Markdown 友好的文本表。

.PARAMETER IncludeStandard
    连 00-meta/ 与 README.md 一起输出。

.EXAMPLE
    .\scan-docs.ps1 -Target .

.EXAMPLE
    .\scan-docs.ps1 -Target . -Csv

.NOTES
    只读脚本，不修改任何文件。
    请用 `& <脚本>` 或 `powershell -File <脚本>` 调用；**不要点源**（`. <脚本>`），
    脚本内含 exit，点源会一并终止当前 PowerShell 会话。
    含中文字面量，必须保存为 UTF-8 with BOM。
#>
[CmdletBinding()]
param(
    [string]$Target = (Get-Location).Path,
    [string]$Path = 'docs',
    [switch]$Csv,
    [switch]$IncludeStandard
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding $false

$root = Join-Path $Target $Path
if (-not (Test-Path $root)) {
    Write-Host "找不到文档目录：$root" -ForegroundColor Red
    exit 1
}
$rootFull = (Resolve-Path $root).Path

function Get-FrontMatterMap([string[]]$lines) {
    $map = @{}
    if ($lines.Count -lt 2) { return $map }
    if ($lines[0].Trim() -ne '---') { return $map }
    for ($i = 1; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        if ($line.Trim() -eq '---') { break }
        if ($line -match '^([A-Za-z_][A-Za-z0-9_]*):\s*(.*)$') {
            $map[$Matches[1]] = $Matches[2].Trim().Trim('"').Trim("'")
        }
    }
    return $map
}

$rows = New-Object System.Collections.ArrayList

Get-ChildItem -Recurse -File -Filter *.md $root | Sort-Object FullName | ForEach-Object {
    $rel = ($_.FullName.Substring($rootFull.Length).TrimStart('\', '/')) -replace '\\', '/'

    if (-not $IncludeStandard) {
        if ($rel -like '00-meta/*' -or $_.Name -eq 'README.md') { return }
    }

    $lines = [System.IO.File]::ReadAllLines($_.FullName, $utf8)

    $h1 = ''
    foreach ($l in $lines) {
        if ($l -match '^#\s+(.+?)\s*$') { $h1 = $Matches[1]; break }
    }

    $hasFm = ($lines.Count -gt 0 -and $lines[0].Trim() -eq '---')
    $fm = Get-FrontMatterMap $lines

    [void]$rows.Add([PSCustomObject]@{
            Path   = $rel
            Lines  = $lines.Count
            FM     = $(if ($hasFm) { 'OK' } else { 'MISS' })
            Module = $(if ($fm.ContainsKey('module')) { $fm['module'] } else { '' })
            Type   = $(if ($fm.ContainsKey('type')) { $fm['type'] } else { '' })
            Status = $(if ($fm.ContainsKey('status')) { $fm['status'] } else { '' })
            Title  = $h1
        })
}

if ($rows.Count -eq 0) {
    Write-Host '未找到文档。' -ForegroundColor Yellow
    exit 0
}

if ($Csv) {
    $rows | ConvertTo-Csv -NoTypeInformation
    exit 0
}

Write-Host ''
Write-Host "== docs 盘点：$rootFull（共 $($rows.Count) 篇）" -ForegroundColor Cyan
Write-Host ''
$rows | Format-Table -AutoSize Path, Lines, FM, Module, Type, Status

Write-Host '首行标题（用于判断内容类型，无需读正文）：' -ForegroundColor DarkGray
foreach ($r in $rows) {
    Write-Host ("  {0}{1}  →  {2}" -f $r.Path, (' ' * [Math]::Max(1, 44 - $r.Path.Length)), $r.Title)
}
Write-Host ''
Write-Host '下一步：按规范 §10 决策树与 references/落地与迁移参考.md 的映射表，' -ForegroundColor DarkGray
Write-Host '       给出「原文件 → 目标目录 + module + type」的决策表，再用 git mv 批量归位。' -ForegroundColor DarkGray
