@echo off
chcp 65001 > nul
setlocal

echo ============================================================
echo  Windows (x86_64) GDExtension DLL ビルドランチャー
echo ============================================================
echo.

set "PS_SCRIPT=%~dp0build_windows_gdextension.ps1"
if not exist "%PS_SCRIPT%" (
    echo [エラー] ビルドスクリプトが見つかりません:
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
    echo  ビルドが正常に完了しました！
    echo ============================================================
) else (
    echo ============================================================
    echo  [エラー] ビルドに失敗しました（終了コード: %EXIT_CODE%）
    echo ============================================================
)

echo.
pause
exit /b %EXIT_CODE%
