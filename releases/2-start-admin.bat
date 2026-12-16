@echo off
title Rabbish Admin - http://localhost:5180
cd /d "%~dp0..\admin-dashboard"
set "VITE_API_URL=http://localhost:8010/api/v1"
call npm run dev -- --port 5180
pause
