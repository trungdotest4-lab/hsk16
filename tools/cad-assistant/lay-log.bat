@echo off
rem Gom nhat ky tro ly va su kien Windows vao test-results. Chi doc, khong sua gi.
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0app\lay-log.ps1"
echo.
echo Bam phim bat ky de dong cua so.
pause >nul
