@echo off
cd /d "%~dp0"
if not defined GODOT set "GODOT=godot"
"%GODOT%" --path . --rendering-method mobile --rendering-driver vulkan --xr-mode on -- --pcvr
