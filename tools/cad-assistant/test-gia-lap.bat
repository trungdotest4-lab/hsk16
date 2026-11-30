@echo off
rem Kiem phan loi cua tro ly va gia lap lenh DC: ghi chu phon the vao C:\Temp\cad_dich_input.txt.
rem Go "test-gia-lap.bat -NoFlow" de chi chay phep kiem, khong gia lap.
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0app\test-gia-lap.ps1" %*
echo.
echo Bam phim bat ky de dong cua so.
pause >nul
