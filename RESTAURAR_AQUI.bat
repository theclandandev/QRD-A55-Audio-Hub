@echo off
setlocal
cd /d "%~dp0"

net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

if not exist "C:\Program Files\EqualizerAPO\config\config.txt" (
    echo [AVISO] Equalizer APO nao encontrado neste PC.
    if exist "%~dp0EqualizerAPO-x64-1.4.2.exe" (
        echo Abrindo instalador do Equalizer APO...
        start /wait "" "%~dp0EqualizerAPO-x64-1.4.2.exe"
    )
)

if exist "%~dp0QRD_A55_Audio_Hub.exe" (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "$d = '%~dp0'.TrimEnd('\'); $e = Join-Path $d 'QRD_A55_Audio_Hub.exe'; $u = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name; $a = New-ScheduledTaskAction -Execute $e -Argument '--tray' -WorkingDirectory $d; $t = New-ScheduledTaskTrigger -AtLogOn -User $u; $p = New-ScheduledTaskPrincipal -UserId $u -LogonType Interactive -RunLevel Highest; $s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit ([TimeSpan]::Zero); Register-ScheduledTask -TaskName 'QRD_A55_Audio_Hub_AutoStart' -Action $a -Trigger $t -Principal $p -Settings $s -Force | Out-Null; Write-Host 'Tarefa QRD_A55_Audio_Hub_AutoStart registrada.' -ForegroundColor Green"
    start "" "%~dp0QRD_A55_Audio_Hub.exe"
) else (
    echo [ERRO] QRD_A55_Audio_Hub.exe nao encontrado nesta pasta.
    pause
)
endlocal