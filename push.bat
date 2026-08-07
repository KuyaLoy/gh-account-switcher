@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Push to GitHub
cd /d "%~dp0"

set "OWNER=KuyaLoy"
set "REPO=https://github.com/KuyaLoy/gh-account-switcher.git"

echo.
echo   ==========================================================
echo     PUSH TO GITHUB
echo   ==========================================================
echo.
echo     repo   : %REPO%
echo     folder : %~dp0
echo.

where git >nul 2>&1
if errorlevel 1 (
    echo   ERROR: git is not on your PATH.
    echo.
    pause
    goto :END
)

:: ---------- which account is git set to right now? ----------
set "CU=" & set "CN=" & set "CE="
for /f "delims=" %%i in ('git config --global "credential.https://github.com.username" 2^>nul') do set "CU=%%i"
for /f "delims=" %%i in ('git config --global user.name 2^>nul') do set "CN=%%i"
for /f "delims=" %%i in ('git config --global user.email 2^>nul') do set "CE=%%i"
if not defined CU set "CU=- not set -"

echo     commits authored as : !CN!  ^<!CE!^>
echo     github account      : !CU!
echo.
if /i "!CU!"=="%OWNER%" goto :GO

echo   ----------------------------------------------------------
echo   WARNING - this repo belongs to %OWNER%, but git is currently
echo   set to !CU!. Run switch.bat first and pick your personal
echo   account, or the commit lands under the wrong identity.
echo   ----------------------------------------------------------
echo.
set "YN="
set /p "YN=  Push anyway? [Y/N] : "
if /i not "!YN!"=="Y" goto :END
echo.

:GO
if exist "%~dp0.git" goto :HAVEREPO
echo   [1/5] git init
git init
goto :ADD

:HAVEREPO
echo   [1/5] already a git repo - skipping init

:ADD
echo.
echo   [2/5] staging
git add -A
echo.
echo         files to be pushed:
git diff --cached --name-only
echo.

echo   [3/5] commit
git commit -m "GitHub account switcher for Windows"
echo.

echo   [4/5] branch and remote
git branch -M main
git remote remove origin >nul 2>&1
git remote add origin %REPO%
echo.

echo   [5/5] push
git push -u origin main
set "RC=!ERRORLEVEL!"
echo.
if not "!RC!"=="0" goto :FAIL

echo   ==========================================================
echo     DONE
echo     https://github.com/KuyaLoy/gh-account-switcher
echo   ==========================================================
goto :FIN

:FAIL
echo   ----------------------------------------------------------
echo   Push failed ^(exit !RC!^).
echo.
echo   If a login window appeared and you signed in as the wrong
echo   account: run switch.bat, press L then 2 to clear the saved
echo   Windows credential, then run this file again.
echo   ----------------------------------------------------------

:FIN
echo.
pause

:END
endlocal
exit /b 0
