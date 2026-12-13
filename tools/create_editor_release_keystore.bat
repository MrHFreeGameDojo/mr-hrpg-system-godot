@echo off
chcp 65001 > nul
setlocal

echo ============================================================
echo  Editor - Android リリースキーストア作成ランチャー
echo ============================================================
echo.

set "PS_SCRIPT=%~dp0create_editor_release_keystore.ps1"
if not exist "%PS_SCRIPT%" (
    echo [エラー] スクリプトが見つかりません:
    echo   %PS_SCRIPT%
    echo.
    pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%" %*
set "EXIT_CODE=%ERRORLEVEL%"

echo.
if "%EXIT_CODE%"=="0" (
    echo ============================================================
    echo  処理が完了しました！
    echo ============================================================
) else (
    echo ============================================================
    echo  [エラー] 処理に失敗しました（終了コード: %EXIT_CODE%）
    echo ============================================================
)

echo.
pause
exit /b %EXIT_CODE%
