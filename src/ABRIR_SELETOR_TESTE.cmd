@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0Conselho_PTBR_Seletor.ps1"
if errorlevel 1 (
  echo.
  echo O seletor terminou com erro. Veja a mensagem acima.
  pause
)
