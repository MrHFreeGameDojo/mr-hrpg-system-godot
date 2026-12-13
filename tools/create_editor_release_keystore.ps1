# Editor - Android 用リリースキーストア (.keystore) 対話作成スクリプト
# 既定の出力先: %USERPROFILE%\.android\mrhrpgsystem_editor_release.keystore
# 識別情報      : CN=MrHRPGSystem, O=com.mrhfreegame.mrhrpgsystem.editor
# Alias         : mrhrpgsystem_editor

param(
	[string]$KeystorePath = "",
	[string]$Alias = "mrhrpgsystem_editor",
	[string]$StorePass = "",
	[int]$ValidityDays = 10000,
	[switch]$ForceOverwrite,
	[switch]$CheckOnly
)

$ErrorActionPreference = "Stop"

try {
	[Console]::InputEncoding = [System.Text.Encoding]::UTF8
	[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
	$OutputEncoding = [System.Text.Encoding]::UTF8
} catch {
}

function Resolve-KeytoolExecutable {
	$cmd = Get-Command "keytool" -ErrorAction SilentlyContinue
	if ($null -ne $cmd -and (Test-Path -LiteralPath $cmd.Source)) {
		return $cmd.Source
	}

	$candidates = @()
	if (-not [string]::IsNullOrWhiteSpace($env:JAVA_HOME)) {
		$candidates += (Join-Path $env:JAVA_HOME "bin\keytool.exe")
	}

	$adoptiumRoot = "C:\Program Files\Eclipse Adoptium"
	if (Test-Path -LiteralPath $adoptiumRoot) {
		Get-ChildItem -Path $adoptiumRoot -Filter "keytool.exe" -Recurse -ErrorAction SilentlyContinue |
			Sort-Object FullName -Descending |
			ForEach-Object { $candidates += $_.FullName }
	}

	$programFilesCandidates = @(
		"C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe",
		"C:\Program Files\Java"
	)
	foreach ($p in $programFilesCandidates) {
		if ($p.EndsWith(".exe")) {
			$candidates += $p
		} elseif (Test-Path -LiteralPath $p) {
			Get-ChildItem -Path $p -Filter "keytool.exe" -Recurse -ErrorAction SilentlyContinue |
				Sort-Object FullName -Descending |
				ForEach-Object { $candidates += $_.FullName }
		}
	}

	foreach ($cand in $candidates) {
		if (-not [string]::IsNullOrWhiteSpace($cand) -and (Test-Path -LiteralPath $cand)) {
			return $cand
		}
	}
	return $null
}

function Convert-SecureStringToPlain {
	param([System.Security.SecureString]$SecureValue)
	$bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecureValue)
	try {
		return [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
	} finally {
		if ($bstr -ne [IntPtr]::Zero) {
			[System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
		}
	}
}

$keytoolExe = Resolve-KeytoolExecutable
if ([string]::IsNullOrWhiteSpace($keytoolExe)) {
	Write-Host ""
	Write-Host "[エラー] keytool.exe (JDK) が見つかりませんでした。" -ForegroundColor Red
	Write-Host "Godot のエディタ設定 (export/android/java_sdk_path) に設定した JDK の bin\keytool.exe があるか確認してください。" -ForegroundColor Yellow
	exit 1
}

if ([string]::IsNullOrWhiteSpace($KeystorePath)) {
	$androidUserDir = Join-Path $env:USERPROFILE ".android"
	$KeystorePath = Join-Path $androidUserDir "mrhrpgsystem_editor_release.keystore"
}

Write-Host "=== Editor - Android リリースキーストア作成ツール ===" -ForegroundColor Cyan
Write-Host "keytool    : $keytoolExe"
Write-Host "出力先     : $KeystorePath"
Write-Host "Alias      : $Alias"
Write-Host "識別名     : CN=MrHRPGSystem, O=com.mrhfreegame.mrhrpgsystem.editor"
Write-Host "有効日数   : $ValidityDays 日"
Write-Host ""

if ($CheckOnly) {
	Write-Host "[CheckOnly] keytool.exe の検出に成功しました。" -ForegroundColor Green
	exit 0
}

if (Test-Path -LiteralPath $KeystorePath) {
	if (-not $ForceOverwrite) {
		Write-Host "[警告] すでに同名のキーストアファイルが存在します:" -ForegroundColor Yellow
		Write-Host "  $KeystorePath"
		$ans = Read-Host "上書きして新しく作り直しますか？既存の鍵は失われます (Y/N)"
		if ($ans -notin @("Y", "y")) {
			Write-Host "中止しました。既存のキーストアは変更されていません。" -ForegroundColor Yellow
			exit 0
		}
	}
	Remove-Item -LiteralPath $KeystorePath -Force
}

$parentDir = Split-Path -Parent $KeystorePath
if (-not [string]::IsNullOrWhiteSpace($parentDir) -and -not (Test-Path -LiteralPath $parentDir)) {
	New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
}

$plainPass = $StorePass
if ([string]::IsNullOrEmpty($plainPass)) {
	while ($true) {
		Write-Host "キーストアに設定するパスワードを入力してください（半角英数字・記号で 6 文字以上推奨、画面には表示されません）。" -ForegroundColor Yellow
		$sec1 = Read-Host "パスワード入力" -AsSecureString
		$sec2 = Read-Host "パスワード確認（再入力）" -AsSecureString

		$p1 = Convert-SecureStringToPlain -SecureValue $sec1
		$p2 = Convert-SecureStringToPlain -SecureValue $sec2

		if ($p1 -ne $p2) {
			Write-Host "[エラー] 2回の入力が一致しません。もう一度入力してください。" -ForegroundColor Red
			Write-Host ""
			continue
		}
		if ($p1.Length -lt 6) {
			Write-Host "[エラー] パスワードは 6 文字以上で指定してください。" -ForegroundColor Red
			Write-Host ""
			continue
		}
		$plainPass = $p1
		break
	}
} else {
	if ($plainPass.Length -lt 6) {
		Write-Host "[エラー] パスワードは 6 文字以上で指定してください。" -ForegroundColor Red
		exit 1
	}
}

Write-Host ""
Write-Host "キーストアを生成しています..." -ForegroundColor Green

$dname = "CN=MrHRPGSystem, O=com.mrhfreegame.mrhrpgsystem.editor"
$keytoolArgs = @(
	"-J-Dsun.stdout.encoding=UTF-8",
	"-J-Dsun.stderr.encoding=UTF-8",
	"-genkeypair",
	"-v",
	"-storetype", "PKCS12",
	"-keystore", $KeystorePath,
	"-alias", $Alias,
	"-keyalg", "RSA",
	"-keysize", "2048",
	"-validity", "$ValidityDays",
	"-dname", $dname,
	"-storepass", $plainPass,
	"-keypass", $plainPass
)

try {
	& $keytoolExe @keytoolArgs
	$genExit = $LASTEXITCODE
} finally {
	$plainPass = $null
}

if ($genExit -ne 0 -or -not (Test-Path -LiteralPath $KeystorePath)) {
	Write-Host ""
	Write-Host "[エラー] キーストアの生成に失敗しました (終了コード=$genExit)。" -ForegroundColor Red
	exit 1
}

$godotPathDisplay = $KeystorePath.Replace("\", "/")
Write-Host ""
Write-Host "=== キーストア生成完了 ===" -ForegroundColor Cyan
Write-Host "生成ファイル: $KeystorePath" -ForegroundColor Green
Write-Host ""
Write-Host "Godot エクスポート画面（プロジェクト -> エクスポート -> Editor - Android -> Keystore）に以下を設定してください:" -ForegroundColor Yellow
Write-Host "  Release          : $godotPathDisplay"
Write-Host "  Release User     : $Alias"
Write-Host "  Release Password : （今入力したパスワード）"
Write-Host ""
Write-Host "※ このキーストアファイルとパスワードは公開・紛失しないよう大切に保管してください。" -ForegroundColor Gray
