# Windows (x86_64) 向け GDExtension DLL (libbattle_core) ビルドスクリプト
# 生成先:
#   bin/libbattle_core.windows.template_debug.x86_64.dll
#   bin/libbattle_core.windows.template_release.x86_64.dll

param(
	[ValidateSet("debug", "release", "both")]
	[string]$Target = "debug", # "debug" | "release" | "both"
	[int]$Jobs = 8,
	[switch]$Clean
)

$ErrorActionPreference = "Stop"

function Resolve-SConsCommand {
	$cmd = Get-Command "scons" -ErrorAction SilentlyContinue
	if ($null -ne $cmd) {
		return $cmd.Source
	}

	# PATH に無い場合は標準的な Python インストール配下の Scripts\scons.exe を探索
	$pythonBase = Join-Path $env:LOCALAPPDATA "Python"
	if (Test-Path $pythonBase) {
		$found = Get-ChildItem -Path $pythonBase -Filter "scons.exe" -Recurse -ErrorAction SilentlyContinue |
			Sort-Object FullName -Descending |
			Select-Object -First 1
		if ($null -ne $found) {
			return $found.FullName
		}
	}

	return $null
}

$projectRoot = Split-Path -Parent $PSScriptRoot
$gdextDir = Join-Path $projectRoot "gdextension"
$srcDir = Join-Path $gdextDir "src"
$binDir = Join-Path $projectRoot "bin"
$sconstructPath = Join-Path $gdextDir "SConstruct"

if (-not (Test-Path $sconstructPath)) {
	Write-Host "[エラー] SConstruct が見つかりません: $sconstructPath" -ForegroundColor Red
	exit 1
}

$sconsExe = Resolve-SConsCommand
if ([string]::IsNullOrWhiteSpace($sconsExe)) {
	Write-Host ""
	Write-Host "[エラー] scons コマンドが見つかりません。" -ForegroundColor Red
	Write-Host "Python 環境で SCons をインストールし、PATH が通っているか確認してください（例: pip install scons）。" -ForegroundColor Yellow
	Write-Host ""
	exit 1
}

if ($Jobs -lt 1) {
	$Jobs = 1
}

$targets = @()
if ($Target -eq "debug") {
	$targets = @("template_debug")
} elseif ($Target -eq "release") {
	$targets = @("template_release")
} else {
	$targets = @("template_debug", "template_release")
}

Write-Host "=== Windows (x86_64) GDExtension DLL ビルド開始 ===" -ForegroundColor Cyan
Write-Host "SCons      : $sconsExe"
Write-Host "Target     : $($targets -join ', ')"
Write-Host "Jobs       : $Jobs"
Write-Host "Clean Src  : $Clean"

foreach ($t in $targets) {
	if ($Clean) {
		Write-Host ""
		Write-Host "--- Cleaning src objects & DLL for target=$t ---" -ForegroundColor Yellow
		if (Test-Path $srcDir) {
			Get-ChildItem -Path $srcDir -Filter "*.windows.$t.x86_64.obj" -ErrorAction SilentlyContinue | Remove-Item -Force
			Get-ChildItem -Path $srcDir -Filter "*.windows.$t.x86_64.o" -ErrorAction SilentlyContinue | Remove-Item -Force
		}
		if (Test-Path $binDir) {
			Get-ChildItem -Path $binDir -Filter "libbattle_core.windows.$t.x86_64.*" -ErrorAction SilentlyContinue | Remove-Item -Force
		}
	}

	Write-Host ""
	Write-Host "--- Building platform=windows target=$t arch=x86_64 ---" -ForegroundColor Green
	& $sconsExe -C $gdextDir platform=windows target=$t arch=x86_64 "-j$Jobs"
	if ($LASTEXITCODE -ne 0) {
		Write-Host ""
		Write-Host "[エラー] SCons ビルドに失敗しました (target=$t, 終了コード=$LASTEXITCODE)" -ForegroundColor Red
		Write-Host "確認事項:" -ForegroundColor Yellow
		Write-Host "  - Godot エディタや実行中プロセスが DLL をロックしている場合は、一度終了してから再実行してください。"
		Write-Host "  - Visual Studio (C++ ビルドツール / MSVC) がインストールされているか確認してください。"
		exit $LASTEXITCODE
	}

	$expectedDll = Join-Path $binDir "libbattle_core.windows.$t.x86_64.dll"
	if (-not (Test-Path $expectedDll)) {
		Write-Host "[エラー] ビルド後の DLL が見つかりません: $expectedDll" -ForegroundColor Red
		exit 1
	}
}

Write-Host ""
Write-Host "=== Windows (x86_64) GDExtension DLL ビルド完了 ===" -ForegroundColor Cyan
Get-ChildItem -Path $binDir -Filter "*windows*.dll" | Select-Object Name, Length, LastWriteTime
