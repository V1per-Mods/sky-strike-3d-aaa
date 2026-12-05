@echo off
title Sky Strike 3D - AAA Vulkan Edition (Godot 4.3)
cd /d "%~dp0"
start "" "%~dp0engine\Godot_v4.3-stable_win64.exe" --path "%~dp0project" %*
