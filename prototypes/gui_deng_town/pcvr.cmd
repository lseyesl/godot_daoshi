@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if defined GODOT goto launch

rem Steam App 404790 records the actual library, including secondary drives.
for /f "tokens=2,*" %%A in ('reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 404790" /v InstallLocation /reg:64 2^>nul') do if /i "%%A"=="REG_SZ" set "GODOT=%%B\godot.windows.opt.tools.64.exe"
if defined GODOT if exist "%GODOT%" goto launch
set "GODOT=%ProgramFiles(x86)%\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
if exist "%GODOT%" goto launch
set "GODOT=godot"
where.exe /q godot.exe || goto missing

:launch
"%GODOT%" --path . --rendering-method mobile --rendering-driver vulkan --xr-mode on %* -- --pcvr
if not errorlevel 1 exit /b 0
echo PCVR launch failed using "%GODOT%".
goto help

:missing
echo Godot was not found in Steam or PATH.
:help
echo Set GODOT to the full path of your Godot executable and retry.
pause
exit /b 1
