@echo off
chcp 65001 > nul
setlocal

cd /d "%~dp0"

echo ============================================================
echo  Source Control Cleanup Script
echo  Target: %CD%
echo ============================================================
echo.
echo The following folders and files will be deleted (.git is excluded):
echo   - .godot\
echo   - android\
echo   - gdextension\b\
echo   - *.TMP, *.tmp, ~*
echo   - .sconsign.dblite
echo   - *.a, *.obj, *.o, *.os, *.pdb, *.ilk, *.exp, *.lib
echo   - Thumbs.db, .DS_Store
echo.

set /p CONFIRM="Delete these files? (Y/N): "
if /i not "%CONFIRM%"=="Y" (
    echo Cancelled.
    exit /b 0
)

echo.
echo Deleting...

if exist ".godot\" (
    echo [DELETE] .godot\
    rmdir /s /q ".godot"
)

if exist "android\" (
    echo [DELETE] android\
    rmdir /s /q "android"
)

if exist "gdextension\b\" (
    echo [DELETE] gdextension\b\
    rmdir /s /q "gdextension\b"
)

powershell -NoProfile -ExecutionPolicy Bypass -Command "$targets = @('*.TMP','*.tmp','~*','.sconsign.dblite','*.a','*.obj','*.o','*.os','*.pdb','*.ilk','*.exp','*.lib','Thumbs.db','.DS_Store'); $files = Get-ChildItem -Path . -Recurse -Force -File -Include $targets -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\\.git(\\|$)' }; $count = ($files | Measure-Object).Count; if ($count -gt 0) { $files | Remove-Item -Force -ErrorAction SilentlyContinue }; Write-Host ('[DONE] Deleted ' + $count + ' file(s).')"

echo.
echo Completed.
pause
endlocal