# Windows (x86_64) 向け GDExtension DLL (libmrhrpg_editor / libmrhrpg_runtime) ビルドスクリプト
# 生成先:
#   bin/libmrhrpg_editor.windows.template_debug.x86_64.dll
#   bin/libmrhrpg_editor.windows.template_release.x86_64.dll
#   bin/libmrhrpg_runtime.windows.template_debug.x86_64.dll
#   bin/libmrhrpg_runtime.windows.template_release.x86_64.dll

param(
	[ValidateSet("debug", "release", "both")]
	[string]$Target = "debug", # "debug" | "release" | "both"
	[ValidateSet("editor", "runtime", "both")]
	[string]$Variant = "both", # "editor" | "runtime" | "both"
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
$buildDir = Join-Path $gdextDir "b"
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

$variants = @()
if ($Variant -eq "editor") {
	$variants = @(@{ Name = "editor"; EditorBuildArg = "yes"; Prefix = "libmrhrpg_editor" })
} elseif ($Variant -eq "runtime") {
	$variants = @(@{ Name = "runtime"; EditorBuildArg = "no"; Prefix = "libmrhrpg_runtime" })
} else {
	$variants = @(
		@{ Name = "editor"; EditorBuildArg = "yes"; Prefix = "libmrhrpg_editor" },
		@{ Name = "runtime"; EditorBuildArg = "no"; Prefix = "libmrhrpg_runtime" }
	)
}

Write-Host "=== Windows (x86_64) GDExtension DLL ビルド開始 ===" -ForegroundColor Cyan
Write-Host "SCons      : $sconsExe"
Write-Host "Target     : $($targets -join ', ')"
Write-Host "Variant    : $Variant"
Write-Host "Jobs       : $Jobs"
Write-Host "Clean Obj  : $Clean"

foreach ($v in $variants) {
	foreach ($t in $targets) {
		$vName = $v.Name
		$editorBuildArg = $v.EditorBuildArg
		$libPrefix = $v.Prefix

		if ($Clean) {
			Write-Host ""
			Write-Host "--- Cleaning objects & DLL for variant=$vName target=$t ---" -ForegroundColor Yellow
			$vSub = if ($vName -eq "editor") { "e" } else { "r" }
			$variantObjDir = Join-Path $buildDir $vSub
			if (Test-Path $variantObjDir) {
				Get-ChildItem -Path $variantObjDir -Filter "*.windows.$t.x86_64.obj" -ErrorAction SilentlyContinue | Remove-Item -Force
				Get-ChildItem -Path $variantObjDir -Filter "*.windows.$t.x86_64.o" -ErrorAction SilentlyContinue | Remove-Item -Force
			}
			if (Test-Path $binDir) {
				Get-ChildItem -Path $binDir -Filter "$libPrefix.windows.$t.x86_64.*" -ErrorAction SilentlyContinue | Remove-Item -Force
			}
		}

		Write-Host ""
		Write-Host "--- Building platform=windows target=$t arch=x86_64 editor_build=$editorBuildArg ($libPrefix) ---" -ForegroundColor Green
		& $sconsExe -C $gdextDir platform=windows target=$t arch=x86_64 "editor_build=$editorBuildArg" "-j$Jobs"
		if ($LASTEXITCODE -ne 0) {
			Write-Host ""
			Write-Host "[エラー] SCons ビルドに失敗しました (variant=$vName, target=$t, 終了コード=$LASTEXITCODE)" -ForegroundColor Red
			Write-Host "確認事項:" -ForegroundColor Yellow
			Write-Host "  - Godot エディタや実行中プロセスが DLL をロックしている場合は、一度終了してから再実行してください。"
			Write-Host "  - Visual Studio (C++ ビルドツール / MSVC) がインストールされているか確認してください。"
			exit $LASTEXITCODE
		}

		$expectedDll = Join-Path $binDir "$libPrefix.windows.$t.x86_64.dll"
		if (-not (Test-Path $expectedDll)) {
			Write-Host "[エラー] ビルド後の DLL が見つかりません: $expectedDll" -ForegroundColor Red
			exit 1
		}
	}
}

Write-Host ""
Write-Host "=== Windows (x86_64) GDExtension DLL ビルド完了 ===" -ForegroundColor Cyan
Get-ChildItem -Path $binDir -Filter "*windows*.dll" | Select-Object Name, Length, LastWriteTime
