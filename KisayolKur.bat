@echo off
powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'powershell.exe' -and $_.CommandLine -like '*printscreen.ps1*' -and $_.ProcessId -ne $PID } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v ErdagiPrintScreen /t REG_SZ /d "wscript.exe \"%~dp0Baslat.vbs\"" /f
wscript.exe "%~dp0Baslat.vbs"
echo.
echo Kuruldu. PrtSc: Masaustu\EkranGoruntuleri
pause
