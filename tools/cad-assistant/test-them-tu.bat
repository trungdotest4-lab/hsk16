@echo off
rem Kiem khung them tu tren ban chep tam. Bam dup de chay, khong can go gi.
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0app\test-them-tu.ps1"
echo.
echo Bam phim bat ky de dong cua so.
pause >nul
