@echo off
title Rabbish API - port 8010
cd /d "%~dp0..\backend"
php artisan serve --host=0.0.0.0 --port=8010
pause
