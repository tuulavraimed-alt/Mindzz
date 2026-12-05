@echo off
chcp 65001 >nul
title MindZZ expo demo
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve_demo.ps1"
if errorlevel 1 pause
