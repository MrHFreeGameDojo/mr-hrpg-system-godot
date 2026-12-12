@echo off
chcp 65001 > nul
setlocal

echo ============================================================
echo  アプリバージョン連動スクリプト (app_version.gd を設定ファイルへ反映)
echo ============================================================
echo.

set "PS_SCRIPT=%~dp0sync_app_version.ps1"
if not exist "%PS_SCRIPT%" (
    echo [エラー] スクリプトが見つかりません:
    echo   %PS_SCRIPT%
    echo.
    pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%"
set "EXIT_CODE=%ERRORLEVEL%"

echo.
if "%EXIT_CODE%"=="0" (
    echo ============================================================
    echo  バージョン情報の連動が完了しました！
    echo ============================================================
) else (
    echo ============================================================
    echo  [エラー] バージョン情報の連動に失敗しました（終了コード: %EXIT_CODE%）
    echo ============================================================
)

echo.
pause
exit /b %EXIT_CODE%
