param(
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$AppVersionPath = Join-Path $ProjectRoot "core\scripts\common\app_version.gd"
$ProjectGodotPath = Join-Path $ProjectRoot "project.godot"
$ExportPresetsPath = Join-Path $ProjectRoot "export_presets.cfg"

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

function Read-Utf8Text {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        throw "ファイルが見つかりません: $Path"
    }
    return [System.IO.File]::ReadAllText($Path, $Utf8NoBom)
}

function Write-Utf8Text {
    param(
        [string]$Path,
        [string]$Content
    )
    [System.IO.File]::WriteAllText($Path, $Content, $Utf8NoBom)
}

function Detect-NewLine {
    param([string]$Text)
    if ($Text.Contains("`r`n")) {
        return "`r`n"
    }
    return "`n"
}

function Set-IniKeyInSection {
    param(
        [string]$Content,
        [string]$SectionHeader,
        [string]$Key,
        [string]$FormattedValue
    )

    $nl = Detect-NewLine -Text $Content
    $lines = $Content -split "\r?\n", -1
    $inSection = $false
    $sectionFound = $false
    $updated = $false
    $escapedKey = [regex]::Escape($Key)

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        $trimmed = $line.Trim()

        if ($trimmed -match '^\[.*\]$') {
            if ($trimmed -eq $SectionHeader) {
                $inSection = $true
                $sectionFound = $true
            }
            elseif ($inSection) {
                $inSection = $false
            }
            continue
        }

        if ($inSection -and $line -match "^$escapedKey\s*=") {
            $lines[$i] = "$Key=$FormattedValue"
            $updated = $true
            break
        }
    }

    if (-not $sectionFound) {
        throw "セクションが見つかりません: $SectionHeader"
    }
    if (-not $updated) {
        throw "セクション $SectionHeader 内にキーが見つかりません: $Key"
    }

    return ($lines -join $nl)
}

# 1. app_version.gd の読み込みとバージョン抽出
$appVersionText = Read-Utf8Text -Path $AppVersionPath

$displayMatch = [regex]::Match($appVersionText, '(?m)^const\s+DISPLAY_VERSION\s*(?::\s*String)?\s*:?=\s*"([^"]+)"')
$identifierMatch = [regex]::Match($appVersionText, '(?m)^const\s+IDENTIFIER_VERSION\s*(?::\s*String)?\s*:?=\s*"([^"]+)"')

if (-not $displayMatch.Success) {
    throw "app_version.gd から DISPLAY_VERSION を読み取れませんでした。"
}
if (-not $identifierMatch.Success) {
    throw "app_version.gd から IDENTIFIER_VERSION を読み取れませんでした。"
}

$displayVersion = $displayMatch.Groups[1].Value.Trim()
$identifierVersion = $identifierMatch.Groups[1].Value.Trim()

# 表示用バージョンから接頭辞 ("Ver.", "v" など) を除いた製品バージョン文字列を生成
$productVersion = ($displayVersion -replace '^(?i)(?:ver\.?|v)\s*', '').Trim()
if ([string]::IsNullOrWhiteSpace($productVersion)) {
    $productVersion = $identifierVersion
}

# IDENTIFIER_VERSION (major.minor.patch.build) を検証して 4要素と Android versionCode を算出
$rawParts = $identifierVersion.Split('.')
if ($rawParts.Count -lt 1 -or $rawParts.Count -gt 4) {
    throw "IDENTIFIER_VERSION の形式が不正です (1〜4個の整数をドット区切りで指定してください): $identifierVersion"
}

$numParts = @(0, 0, 0, 0)
for ($i = 0; $i -lt $rawParts.Count; $i++) {
    $parsed = 0
    if (-not [int]::TryParse($rawParts[$i].Trim(), [ref]$parsed) -or $parsed -lt 0) {
        throw "IDENTIFIER_VERSION に負数または非数値が含まれています: $identifierVersion"
    }
    if ($i -gt 0 -and $parsed -ge 100) {
        throw "Android versionCode 算出のため、2番目以降の各数値は 0〜99 の範囲にしてください: $identifierVersion"
    }
    $numParts[$i] = $parsed
}

$fileVersion = ($numParts -join '.')
[long]$androidVersionCodeLong = ([long]$numParts[0] * 1000000) + ([long]$numParts[1] * 10000) + ([long]$numParts[2] * 100) + [long]$numParts[3]
if ($androidVersionCodeLong -lt 1 -or $androidVersionCodeLong -gt 2100000000) {
    throw "算出された Android versionCode が有効範囲 (1〜2100000000) 外です: $androidVersionCodeLong"
}
$androidVersionCode = [int]$androidVersionCodeLong

Write-Host "読み取ったバージョン情報 (app_version.gd):"
Write-Host "  DISPLAY_VERSION    : $displayVersion"
Write-Host "  IDENTIFIER_VERSION : $identifierVersion"
Write-Host ""
Write-Host "反映する設定値:"
Write-Host "  project.godot       config/version            = `"$identifierVersion`""
Write-Host "  Windows Desktop     application/file_version  = `"$fileVersion`""
Write-Host "  Windows Desktop     application/product_version = `"$productVersion`""
Write-Host "  Android             version/code              = $androidVersionCode"
Write-Host "  Android             version/name              = `"$productVersion`""

# 2. project.godot の更新
$projectText = Read-Utf8Text -Path $ProjectGodotPath
$newProjectText = Set-IniKeyInSection -Content $projectText -SectionHeader "[application]" -Key "config/version" -FormattedValue "`"$identifierVersion`""

# 3. export_presets.cfg の更新
$exportText = Read-Utf8Text -Path $ExportPresetsPath

# 現在の Android version/code が新しく算出された値より大きい場合は警告
$currentCodeMatch = [regex]::Match($exportText, '(?ms)\[preset\.1\.options\].*?^version/code\s*=\s*(\d+)')
if ($currentCodeMatch.Success) {
    $currentCode = [int]$currentCodeMatch.Groups[1].Value
    if ($androidVersionCode -lt $currentCode) {
        Write-Warning "Android の version/code が現在値 ($currentCode) より小さい値 ($androidVersionCode) になります。ストア提出時は単調増加が必要です。"
    }
}

$newExportText = $exportText
foreach ($winSection in @("[preset.0.options]", "[preset.2.options]")) {
    if ($newExportText.Contains($winSection)) {
        $newExportText = Set-IniKeyInSection -Content $newExportText -SectionHeader $winSection -Key "application/file_version" -FormattedValue "`"$fileVersion`""
        $newExportText = Set-IniKeyInSection -Content $newExportText -SectionHeader $winSection -Key "application/product_version" -FormattedValue "`"$productVersion`""
    }
}
foreach ($andSection in @("[preset.1.options]", "[preset.3.options]")) {
    if ($newExportText.Contains($andSection)) {
        $newExportText = Set-IniKeyInSection -Content $newExportText -SectionHeader $andSection -Key "version/code" -FormattedValue "$androidVersionCode"
        $newExportText = Set-IniKeyInSection -Content $newExportText -SectionHeader $andSection -Key "version/name" -FormattedValue "`"$productVersion`""
    }
}

if ($DryRun) {
    Write-Host ""
    Write-Host "[DryRun] ファイルへの書き込みはスキップしました。"
    exit 0
}

if ($newProjectText -ne $projectText) {
    Write-Utf8Text -Path $ProjectGodotPath -Content $newProjectText
    Write-Host ""
    Write-Host "[更新] project.godot を更新しました。"
}
else {
    Write-Host ""
    Write-Host "[変更なし] project.godot はすでに最新です。"
}

if ($newExportText -ne $exportText) {
    Write-Utf8Text -Path $ExportPresetsPath -Content $newExportText
    Write-Host "[更新] export_presets.cfg を更新しました。"
}
else {
    Write-Host "[変更なし] export_presets.cfg はすでに最新です。"
}
