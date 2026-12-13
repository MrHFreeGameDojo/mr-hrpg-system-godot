# Android (arm64) 向け GDExtension ライブラリ (.so) 一括ビルドスクリプト
# 生成先:
#   bin/libmrhrpg_editor.android.template_debug.arm64.so
#   bin/libmrhrpg_editor.android.template_release.arm64.so
#   bin/libmrhrpg_runtime.android.template_debug.arm64.so
#   bin/libmrhrpg_runtime.android.template_release.arm64.so

param(
	[string]$AndroidSdkPath = "",
	[string]$NdkVersion = "",
	[ValidateSet("debug", "release", "both")]
	[string]$Target = "both", # "debug" | "release" | "both"
	[ValidateSet("editor", "runtime", "both")]
	[string]$Variant = "both", # "editor" | "runtime" | "both"
	[int]$Jobs = 8
)

$ErrorActionPreference = "Stop"

function Resolve-SConsCommand {
	$cmd = Get-Command "scons" -ErrorAction SilentlyContinue
	if ($null -ne $cmd) {
		return $cmd.Source
	}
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

$sconsExe = Resolve-SConsCommand
if ([string]::IsNullOrWhiteSpace($sconsExe)) {
	Write-Error "scons コマンドが見つかりません。"
	exit 1
}

# 1. Android SDK パスの解決
if ([string]::IsNullOrWhiteSpace($AndroidSdkPath)) {
	if (-not [string]::IsNullOrWhiteSpace($env:ANDROID_HOME)) {
		$AndroidSdkPath = $env:ANDROID_HOME
	} elseif (-not [string]::IsNullOrWhiteSpace($env:ANDROID_SDK_ROOT)) {
		$AndroidSdkPath = $env:ANDROID_SDK_ROOT
	} else {
		$AndroidSdkPath = Join-Path $env:LOCALAPPDATA "Android\Sdk"
	}
}

if (-not (Test-Path $AndroidSdkPath)) {
	Write-Error "Android SDK が見つかりません: $AndroidSdkPath"
	exit 1
}

# 2. Android NDK バージョンの自動検出
$ndkBaseDir = Join-Path $AndroidSdkPath "ndk"
if ([string]::IsNullOrWhiteSpace($NdkVersion)) {
	if (Test-Path $ndkBaseDir) {
		$preferred = Join-Path $ndkBaseDir "28.1.13356709"
		if (Test-Path $preferred) {
			$NdkVersion = "28.1.13356709"
		} else {
			$installed = Get-ChildItem -Path $ndkBaseDir -Directory | Sort-Object Name -Descending | Select-Object -First 1
			if ($null -ne $installed) {
				$NdkVersion = $installed.Name
			}
		}
	}
}

if ([string]::IsNullOrWhiteSpace($NdkVersion) -or -not (Test-Path (Join-Path $ndkBaseDir $NdkVersion))) {
	Write-Host ""
	Write-Host "[エラー] Android NDK がインストールされていません。" -ForegroundColor Red
	Write-Host "検出した Android SDK: $AndroidSdkPath"
	Write-Host ""
	Write-Host "以下の手順で Android NDK をインストールしてから、このスクリプトを再実行してください：" -ForegroundColor Yellow
	Write-Host "  1. Android Studio を起動"
	Write-Host "  2. Settings (設定) -> Languages & Frameworks -> Android SDK -> SDK Tools タブを開く"
	Write-Host "  3. 右下の 'Show Package Details' にチェックを入れる"
	Write-Host "  4. 'NDK (Side by side)' から 28.1.13356709（または最新の 28.x / 27.x）を選択して Apply でインストール"
	Write-Host "  5. インストール完了後、このスクリプトを再実行する"
	Write-Host ""
	exit 1
}

$projectRoot = Split-Path -Parent $PSScriptRoot
$gdextDir = Join-Path $projectRoot "gdextension"

Write-Host "=== Android (arm64) GDExtension ビルド開始 ===" -ForegroundColor Cyan
Write-Host "Android SDK : $AndroidSdkPath"
Write-Host "NDK Version : $NdkVersion"
Write-Host "Target      : $Target"
Write-Host "Variant     : $Variant"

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
	$variants = @(@{ Name = "editor"; EditorBuildArg = "yes" })
} elseif ($Variant -eq "runtime") {
	$variants = @(@{ Name = "runtime"; EditorBuildArg = "no" })
} else {
	$variants = @(
		@{ Name = "editor"; EditorBuildArg = "yes" },
		@{ Name = "runtime"; EditorBuildArg = "no" }
	)
}

foreach ($v in $variants) {
	foreach ($t in $targets) {
		$editorBuildArg = $v.EditorBuildArg
		Write-Host ""
		Write-Host "--- Building platform=android target=$t arch=arm64 editor_build=$editorBuildArg ---" -ForegroundColor Green
		& $sconsExe -C $gdextDir platform=android target=$t arch=arm64 "editor_build=$editorBuildArg" "ANDROID_HOME=$AndroidSdkPath" "ndk_version=$NdkVersion" "-j$Jobs"
		if ($LASTEXITCODE -ne 0) {
			Write-Error "SCons ビルドに失敗しました (variant=$($v.Name), target=$t)"
			exit $LASTEXITCODE
		}
	}
}

Write-Host ""
Write-Host "=== Android (arm64) GDExtension ビルド完了 ===" -ForegroundColor Cyan
Get-ChildItem -Path (Join-Path $projectRoot "bin") -Filter "*android*.so" | Select-Object Name, Length, LastWriteTime
