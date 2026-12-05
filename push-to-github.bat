@echo off
rem Push this project to GitHub. Double-click or run: push-to-github.bat
setlocal

set /p GH_USER=GitHub username: 
if "%GH_USER%"=="" (
  echo Username is empty, aborted.
  pause
  exit /b 1
)

set /p GH_REPO=Repository name [RadStudio12-CityAds-Android]: 
if "%GH_REPO%"=="" set GH_REPO=RadStudio12-CityAds-Android

set REMOTE_URL=https://github.com/%GH_USER%/%GH_REPO%.git
echo Remote: %REMOTE_URL%

git remote get-url origin >nul 2>&1
if %errorlevel%==0 (
  git remote set-url origin %REMOTE_URL%
) else (
  git remote add origin %REMOTE_URL%
)

git branch -M main
git push -u origin main

echo.
echo Done! Open https://github.com/%GH_USER%/%GH_REPO% in your browser.
pause
