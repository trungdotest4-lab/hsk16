@echo off
rem Khoi chay tro ly dich CAD (chay ngam duoi khay he thong, bieu tuong chu "dich").
rem Go "start-assistant.bat debug" de hien cua so PowerShell khi can xem loi.
set "APP=%~dp0app\cad-dich-app.ps1"
if /i "%~1"=="debug" (
  powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -NoExit -File "%APP%"
) else (
  start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0app\run-assistant.ps1"
)
