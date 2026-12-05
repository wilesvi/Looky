@echo off
setlocal
cd /d "%~dp0"
title Build Looky.exe
if not exist Looky.ps1 (
  echo Looky.ps1 was not found next to this file.
  pause
  exit /b 1
)
echo Checking for ps2exe...
powershell -NoProfile -ExecutionPolicy Bypass -Command "if (-not (Get-Module -ListAvailable ps2exe)) { Write-Host 'Installing ps2exe...'; Install-Module ps2exe -Scope CurrentUser -Force }"
echo Building Looky.exe...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$v='1.0.0'; if ((Get-Content .\Looky.ps1 -Raw) -match \"LookyVer = '([\d.]+)'\") { $v=$Matches[1] }; Invoke-ps2exe .\Looky.ps1 .\Looky.exe -noConsole -STA -title Looky -version $v; if (Test-Path .\Looky.exe) { Write-Host ''; Write-Host ('Built Looky.exe v' + $v); Get-FileHash .\Looky.exe -Algorithm SHA256 | Format-List Hash } else { Write-Host 'BUILD FAILED' }"
echo.
pause
