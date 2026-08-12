@echo off
setlocal EnableExtensions EnableDelayedExpansion
title GitHub Account Switcher
cd /d "%~dp0"

:: this file re-launches itself with /installgh when it needs admin rights
if /i "%~1"=="/installgh" goto :DO_INSTALL

set "ACCTFILE=%~dp0accounts.ini"
set "CREDKEY=credential.https://github.com.username"

where git >nul 2>&1
if errorlevel 1 (
    echo.
    echo   ERROR: git was not found on your PATH.
    echo   Install Git for Windows, then run this file again.
    echo.
    pause
    goto :END
)

if not exist "%ACCTFILE%" call :FIRSTRUN


:MENU
call :LOAD
call :FINDGH
cls
echo.
echo   ==========================================================
echo     GITHUB ACCOUNT SWITCHER
echo   ==========================================================
echo.
call :CURRENT
echo.
echo   ----------------------------------------------------------
echo     SAVED ACCOUNTS
echo   ----------------------------------------------------------
if "%COUNT%"=="0" (
    echo     none saved yet - press A to add your first one
) else (
    call :LIST
)
echo.
echo   ----------------------------------------------------------
echo     1..9  switch to that account      A  add an account
echo     G     github cli - check/install  D  delete an account
echo     S     status + save report        L  log in / sign out
echo     Q     quit
echo   ----------------------------------------------------------
echo.
set "PICK="
set /p "PICK=  Choice: "
if not defined PICK goto :MENU
if /i "%PICK%"=="Q" goto :END
if /i "%PICK%"=="A" goto :ADD
if /i "%PICK%"=="D" goto :DELETE
if /i "%PICK%"=="S" goto :STATUS
if /i "%PICK%"=="G" goto :GHMENU
if /i "%PICK%"=="L" goto :LOGIN
set "VALID="
for /l %%i in (1,1,%COUNT%) do if "%PICK%"=="%%i" set "VALID=1"
if not defined VALID goto :BADPICK
goto :SWITCH


:BADPICK
echo.
echo   That is not one of the choices.
timeout /t 2 /nobreak >nul
goto :MENU


:: ==============================================================
::  APPLY AN ACCOUNT
:: ==============================================================
:SWITCH
set "LINE=!ACC_%PICK%!"
set "SL=" & set "SU=" & set "SN=" & set "SM=" & set "SK=" & set "VERIFIED="
for /f "eol=# tokens=1-5 delims=|" %%a in ("!LINE!") do (
    set "SL=%%a"
    set "SU=%%b"
    set "SN=%%c"
    set "SM=%%d"
    set "SK=%%e"
)
if not defined SL goto :BADLINE
if not defined SU goto :BADLINE
if not defined SN goto :BADLINE
if not defined SM goto :BADLINE
if not defined SK goto :BADLINE
cls
echo.
echo   ==========================================================
echo     SWITCH TO:  !SL!
echo   ==========================================================
echo.
echo   Step 1 - verifying the GitHub login before changing anything
echo   ----------------------------------------------------------

if not defined GHEXE goto :SW_NOGH

"!GHEXE!" auth switch --hostname github.com --user "!SU!" >nul 2>&1
if not errorlevel 1 goto :SW_APICHECK

echo     gh has no saved login for !SU! yet.
echo.
set "YN="
set /p "YN=  Sign in as !SU! in the browser now? [Y/N] : "
if /i not "!YN!"=="Y" goto :SW_ASKANYWAY
echo.
"!GHEXE!" auth login --hostname github.com --git-protocol https --web
echo.
"!GHEXE!" auth switch --hostname github.com --user "!SU!" >nul 2>&1
if errorlevel 1 goto :SW_LOGINFAIL

:SW_APICHECK
set "WHOF=%TEMP%\gas_who_%RANDOM%%RANDOM%.txt"
"!GHEXE!" api user --jq .login >"!WHOF!" 2>nul
set "RC=!ERRORLEVEL!"
set "WHO="
for /f "usebackq delims=" %%i in ("!WHOF!") do set "WHO=%%i"
del "!WHOF!" >nul 2>&1
if not "!RC!"=="0" goto :SW_OFFLINE
if not defined WHO goto :SW_OFFLINE
if /i "!WHO!"=="!SU!" goto :SW_VERIFIED

echo.
echo     WARNING - the live token belongs to !WHO!, not !SU!.
echo     Fix the username in accounts.ini, or sign in again with L.
goto :SW_ASKANYWAY

:SW_VERIFIED
set "VERIFIED=1"
echo     OK - github.com confirms this token is !WHO!
echo.
goto :SW_APPLY

:SW_LOGINFAIL
echo.
echo     Sign-in did not complete for !SU!.
goto :SW_ASKANYWAY

:SW_OFFLINE
echo.
echo     Could not reach github.com to verify the token.
echo     You may be offline, or behind a proxy.
goto :SW_ASKANYWAY

:SW_NOGH
echo     GitHub CLI is not installed, so the login cannot be
echo     verified. Press G on the menu to install it.
goto :SW_ASKANYWAY

:SW_ASKANYWAY
echo.
set "YN="
set /p "YN=  Change git config anyway? [Y/N] : "
if /i not "!YN!"=="Y" goto :MENU
echo.

:SW_APPLY
echo   Step 2 - applying
echo   ----------------------------------------------------------
git config --global user.name "!SN!"
git config --global user.email "!SM!"
git config --global "%CREDKEY%" "!SU!"
echo     commit name  : !SN!
echo     commit email : !SM!
echo     github user  : !SU!

if "!SK!"=="-" goto :SW_NOSSH
if not exist "!SK!" goto :SW_BADKEY
set "SKF=!SK:\=/!"
git config --global core.sshCommand "ssh -i \"!SKF!\" -o IdentitiesOnly=yes"
echo     ssh key      : !SK!
goto :SW_GH

:SW_BADKEY
git config --global --unset core.sshCommand >nul 2>&1
echo     ssh key      : NOT FOUND - !SK!
echo                    cleared core.sshCommand rather than set a bad one
goto :SW_GH

:SW_NOSSH
git config --global --unset core.sshCommand >nul 2>&1
echo     ssh key      : none - using HTTPS

:SW_GH
if defined VERIFIED echo     gh cli       : verified session for !SU!
if not defined VERIFIED echo     gh cli       : NOT verified - see the warning above
echo.
if defined VERIFIED echo   Done. Every repo now commits and pushes as !SU!.
if not defined VERIFIED echo   Config changed, but the login was never confirmed.
if not defined VERIFIED echo   Your next push may still use the old account.
echo.
pause
goto :MENU

:BADLINE
echo.
echo   That account entry is incomplete, so nothing was changed.
echo   Open accounts.ini and check the line, or delete and re-add it.
echo.
pause
goto :MENU


:: ==============================================================
::  ADD AN ACCOUNT
:: ==============================================================
:ADD
cls
echo.
echo   ==========================================================
echo     ADD AN ACCOUNT
echo   ==========================================================
echo.
echo   Leave any line blank to cancel and go back.
echo.
set "NL="
set /p "NL=  Label - e.g. Work AIIMS or Personal : "
if not defined NL goto :MENU
set "NU="
set /p "NU=  GitHub username : "
if not defined NU goto :MENU
set "NN="
set /p "NN=  Name to show on commits : "
if not defined NN goto :MENU
set "NM="
set /p "NM=  Email to show on commits : "
if not defined NM goto :MENU
echo.
echo   SSH key is optional. Leave it blank if you clone with https.
set "NK="
set /p "NK=  Full path to SSH private key : "
if not defined NK goto :ADD_NOKEY
set NK=%NK:"=%
if defined NK goto :ADD_VALIDATE
:ADD_NOKEY
set "NK=-"
:ADD_VALIDATE

set "BAD="
if not "!NL!"=="!NL:|=!" set "BAD=1"
if not "!NU!"=="!NU:|=!" set "BAD=1"
if not "!NN!"=="!NN:|=!" set "BAD=1"
if not "!NM!"=="!NM:|=!" set "BAD=1"
if not "!NK!"=="!NK:|=!" set "BAD=1"
if defined BAD (
    echo.
    echo   The pipe character cannot be used. Nothing was saved.
    pause
    goto :MENU
)

>>"%ACCTFILE%" echo !NL!^|!NU!^|!NN!^|!NM!^|!NK!
echo.
echo   Saved.
echo.
set "YN="
set /p "YN=  Switch to this account right now? [Y/N] : "
if /i not "!YN!"=="Y" goto :MENU
call :LOAD
set "PICK=!COUNT!"
goto :SWITCH


:: ==============================================================
::  DELETE AN ACCOUNT
:: ==============================================================
:DELETE
if "%COUNT%"=="0" goto :MENU
echo.
set "DN="
set /p "DN=  Number to delete - blank to cancel : "
if not defined DN goto :MENU
set "VALID="
for /l %%i in (1,1,%COUNT%) do if "!DN!"=="%%i" set "VALID=1"
if not defined VALID goto :MENU
set "TMPF=%TEMP%\gas_%RANDOM%%RANDOM%.tmp"
>"%TMPF%" echo # label^|github_user^|commit_name^|commit_email^|ssh_key_or_dash
set "N=0"
for /f "usebackq eol=# delims=" %%L in ("%ACCTFILE%") do (
    set /a N+=1
    if not "!N!"=="!DN!" >>"%TMPF%" echo %%L
)
move /y "%TMPF%" "%ACCTFILE%" >nul
goto :MENU


:: ==============================================================
::  GITHUB CLI - CHECK AND INSTALL
:: ==============================================================
:GHMENU
call :FINDGH
cls
echo.
echo   ==========================================================
echo     GITHUB CLI
echo   ==========================================================
echo.
if defined GHEXE goto :GH_PRESENT

echo     Status : NOT INSTALLED
echo.
echo     Checked your PATH and these folders:
echo       %ProgramFiles%\GitHub CLI\
echo       %LOCALAPPDATA%\Programs\GitHub CLI\
echo.
echo     gh is optional - switching already works without it through
echo     Windows Credential Manager. It just makes token handling
echo     cleaner when you have two accounts.
echo.
set "YN="
set /p "YN=  Install it now? Windows will ask for admin. [Y/N] : "
if /i not "!YN!"=="Y" goto :MENU
goto :GH_ELEVATE

:GH_PRESENT
echo     Status : INSTALLED
echo     Path   : !GHEXE!
echo.
"!GHEXE!" --version
echo.
echo     Signed-in accounts:
echo.
"!GHEXE!" auth status 2>&1
echo.
echo   ----------------------------------------------------------
echo     1  sign in another account in the browser
echo     2  back to the menu
echo   ----------------------------------------------------------
echo.
set "GC="
set /p "GC=  Choice: "
if "!GC!"=="1" goto :LOGIN_GH
goto :MENU

:GH_ELEVATE
echo.
echo   Approve the User Account Control prompt that appears.
echo   A second window will do the install - wait for it to finish.
echo.
set "SELF=%~f0"
powershell -NoProfile -Command "Start-Process -FilePath $env:SELF -ArgumentList '/installgh' -Verb RunAs -Wait" 2>nul
call :FINDGH
echo.
if defined GHEXE goto :GH_OK
echo   Still not detected. Most likely causes:
echo     - the UAC prompt was cancelled
echo     - your work machine blocks admin installs by policy
echo.
echo   You can install it by hand from:
echo     https://github.com/cli/cli/releases/latest
echo.
echo   Or just skip it - switching works fine without gh.
echo.
pause
goto :MENU

:GH_OK
echo   Installed:
"!GHEXE!" --version
echo.
set "YN="
set /p "YN=  Sign in to GitHub now in the browser? [Y/N] : "
if /i "!YN!"=="Y" goto :LOGIN_GH
goto :MENU


:: ==============================================================
::  ELEVATED HALF - runs as admin, installs gh, then closes
:: ==============================================================
:DO_INSTALL
cd /d "%~dp0"
title Installing GitHub CLI
echo.
echo   ==========================================================
echo     INSTALLING GITHUB CLI  ^(administrator^)
echo   ==========================================================
echo.

fltmc >nul 2>&1
if errorlevel 1 (
    echo   This window is not running as administrator. Stopping.
    echo.
    pause
    goto :END
)

where winget >nul 2>&1
if errorlevel 1 goto :DI_MSI

echo   Trying winget...
echo.
winget install --id GitHub.cli --source winget --exact --silent --accept-package-agreements --accept-source-agreements
echo.
call :FINDGH
if defined GHEXE goto :DI_DONE
echo   winget did not complete. Falling back to the official MSI.
echo.

:DI_MSI
set "ARCHPAT=*windows_amd64.msi"
if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" set "ARCHPAT=*windows_arm64.msi"
if /i "%PROCESSOR_ARCHITECTURE%"=="x86" set "ARCHPAT=*windows_386.msi"

set "PS1=%TEMP%\gh_install_%RANDOM%%RANDOM%.ps1"
>"%PS1%"  echo $ErrorActionPreference = 'Stop'
>>"%PS1%" echo [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
>>"%PS1%" echo Write-Host '  Looking up the latest release...'
>>"%PS1%" echo $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/cli/cli/releases/latest' -Headers @{ 'User-Agent' = 'gh-installer' }
>>"%PS1%" echo $asset = $rel.assets ^| Where-Object { $_.name -like '%ARCHPAT%' } ^| Select-Object -First 1
>>"%PS1%" echo if ($asset -eq $null) { throw 'No matching MSI in the latest release.' }
>>"%PS1%" echo $out = Join-Path $env:TEMP $asset.name
>>"%PS1%" echo Write-Host "  Downloading $($asset.name)"
>>"%PS1%" echo Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $out
>>"%PS1%" echo Write-Host '  Running the installer...'
>>"%PS1%" echo $p = Start-Process msiexec.exe -ArgumentList '/i',"`"$out`"",'/qn','/norestart' -Wait -PassThru
>>"%PS1%" echo Remove-Item $out -Force -ErrorAction SilentlyContinue
>>"%PS1%" echo if ($p.ExitCode -ne 0) { throw "msiexec exited with $($p.ExitCode)" }

powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%"
del "%PS1%" >nul 2>&1
call :FINDGH

:DI_DONE
echo.
if defined GHEXE echo   SUCCESS - installed at !GHEXE!
if defined GHEXE "!GHEXE!" --version
if not defined GHEXE echo   FAILED - see the messages above.
echo.
echo   This window closes when you press a key.
echo.
pause
goto :END


:: ==============================================================
::  STATUS  (also writes diagnostic.txt)
:: ==============================================================
:STATUS
call :FINDGH
set "OUT=%~dp0diagnostic.txt"
>"%OUT%"  echo ==== DIAGNOSTIC ====
>>"%OUT%" echo generated %DATE% %TIME%
>>"%OUT%" echo arch %PROCESSOR_ARCHITECTURE%
>>"%OUT%" echo.
>>"%OUT%" echo [git]
where git >>"%OUT%" 2>&1
git --version >>"%OUT%" 2>&1
>>"%OUT%" echo.
>>"%OUT%" echo [gh]
if not defined GHEXE >>"%OUT%" echo   gh.exe not found on PATH or in the standard folders
if defined GHEXE >>"%OUT%" echo   found at !GHEXE!
if defined GHEXE "!GHEXE!" --version >>"%OUT%" 2>&1
if defined GHEXE "!GHEXE!" auth status >>"%OUT%" 2>&1
>>"%OUT%" echo.
>>"%OUT%" echo [winget]
where winget >>"%OUT%" 2>&1
>>"%OUT%" echo.
>>"%OUT%" echo [global git config]
git config --global --list >>"%OUT%" 2>&1
>>"%OUT%" echo.
>>"%OUT%" echo [accounts.ini]
if not exist "%ACCTFILE%" >>"%OUT%" echo   does not exist yet
if exist "%ACCTFILE%" type "%ACCTFILE%" >>"%OUT%" 2>&1
>>"%OUT%" echo ==== END ====

cls
echo.
echo   ==========================================================
echo     STATUS
echo   ==========================================================
echo.
echo   [ global git config ]
git config --global --get-regexp "^user\."
git config --global --get-regexp "^credential\."
git config --global --get core.sshCommand
echo.
echo   [ github cli ]
if not defined GHEXE echo   not installed - press G on the menu to install it
if defined GHEXE "!GHEXE!" auth status 2>&1
echo.
echo   ----------------------------------------------------------
echo   A copy of all this was saved to:
echo     %OUT%
echo   ----------------------------------------------------------
echo.
pause
goto :MENU


:: ==============================================================
::  LOG IN / SIGN OUT
:: ==============================================================
:LOGIN
cls
echo.
echo   ==========================================================
echo     LOG IN / RE-AUTHENTICATE
echo   ==========================================================
echo.
echo     1  Sign in with GitHub CLI - opens your browser
echo     2  Forget the saved Windows credential for github.com
echo        so your next push asks you to sign in again
echo     3  Back
echo.
set "LC="
set /p "LC=  Choice: "
if "%LC%"=="1" goto :LOGIN_GH
if "%LC%"=="2" goto :LOGIN_CLEAR
goto :MENU

:LOGIN_GH
call :FINDGH
if defined GHEXE goto :LOGIN_GH_RUN
echo.
echo   GitHub CLI is not installed. Press G on the main menu to
echo   install it, or use option 2 here instead - it works without gh.
echo.
pause
goto :MENU

:LOGIN_GH_RUN
echo.
"!GHEXE!" auth login --hostname github.com --git-protocol https --web
echo.
pause
goto :MENU

:LOGIN_CLEAR
set "CU="
for /f "delims=" %%i in ('git config --global "%CREDKEY%" 2^>nul') do set "CU=%%i"
set "CREDF=%TEMP%\gas_cred_%RANDOM%.txt"
>"%CREDF%" echo protocol=https
>>"%CREDF%" echo host=github.com
if defined CU >>"%CREDF%" echo username=!CU!
>>"%CREDF%" echo.
git credential reject < "%CREDF%"
del "%CREDF%" >nul 2>&1
echo.
echo   Cleared. Your next git push or pull will ask you to sign in.
echo.
pause
goto :MENU


:: ==============================================================
::  HELPERS
:: ==============================================================
:FINDGH
set "GHEXE="
for /f "delims=" %%i in ('where gh 2^>nul') do if not defined GHEXE set "GHEXE=%%i"
if not defined GHEXE if exist "%ProgramFiles%\GitHub CLI\gh.exe" set "GHEXE=%ProgramFiles%\GitHub CLI\gh.exe"
if not defined GHEXE if exist "%ProgramFiles(x86)%\GitHub CLI\gh.exe" set "GHEXE=%ProgramFiles(x86)%\GitHub CLI\gh.exe"
if not defined GHEXE if exist "%LOCALAPPDATA%\Programs\GitHub CLI\gh.exe" set "GHEXE=%LOCALAPPDATA%\Programs\GitHub CLI\gh.exe"
goto :eof

:CURRENT
set "CN=" & set "CE=" & set "CU=" & set "CS="
for /f "delims=" %%i in ('git config --global user.name 2^>nul') do set "CN=%%i"
for /f "delims=" %%i in ('git config --global user.email 2^>nul') do set "CE=%%i"
for /f "delims=" %%i in ('git config --global "%CREDKEY%" 2^>nul') do set "CU=%%i"
for /f "delims=" %%i in ('git config --global core.sshCommand 2^>nul') do set "CS=%%i"
if not defined CN set "CN=- not set -"
if not defined CE set "CE=- not set -"
if not defined CU set "CU=- not set -"
echo     ACTIVE NOW
echo       name   : !CN!
echo       email  : !CE!
echo       github : !CU!
if defined CS echo       ssh    : !CS!
if not defined GHEXE echo       gh cli : not installed - press G
goto :eof

:LOAD
for /f "delims==" %%v in ('set ACC_ 2^>nul') do set "%%v="
set "COUNT=0"
if not exist "%ACCTFILE%" goto :eof
for /f "usebackq eol=# delims=" %%L in ("%ACCTFILE%") do (
    set /a COUNT+=1
    set "ACC_!COUNT!=%%L"
)
goto :eof

:LIST
set "N=0"
for /f "usebackq eol=# tokens=1-5 delims=|" %%a in ("%ACCTFILE%") do (
    set /a N+=1
    echo     [!N!]  %%a
    echo            %%c  -  %%d  -  gh:%%b
)
goto :eof


:: ==============================================================
::  FIRST RUN - import whatever git is already set to
:: ==============================================================
:FIRSTRUN
cls
echo.
echo   ==========================================================
echo     FIRST RUN
echo   ==========================================================
echo.
>"%ACCTFILE%" echo # label^|github_user^|commit_name^|commit_email^|ssh_key_or_dash
set "CN=" & set "CE="
for /f "delims=" %%i in ('git config --global user.name 2^>nul') do set "CN=%%i"
for /f "delims=" %%i in ('git config --global user.email 2^>nul') do set "CE=%%i"
if not defined CN goto :FRDONE
if not defined CE goto :FRDONE
echo   Git is currently set up as:
echo.
echo       !CN!
echo       !CE!
echo.
set "YN="
set /p "YN=  Save that as your first account? [Y/N] : "
if /i not "%YN%"=="Y" goto :FRDONE
set "FU="
set /p "FU=  GitHub username for it : "
if not defined FU set "FU=!CN!"
set "FL="
set /p "FL=  Label for it - e.g. Work AIIMS : "
if not defined FL set "FL=Account 1"
if not "!FL!"=="!FL:|=!" goto :FRBAD
if not "!FU!"=="!FU:|=!" goto :FRBAD
if not "!CN!"=="!CN:|=!" goto :FRBAD
if not "!CE!"=="!CE:|=!" goto :FRBAD
>>"%ACCTFILE%" echo !FL!^|!FU!^|!CN!^|!CE!^|-
echo.
echo   Saved. Opening the menu.
timeout /t 2 /nobreak >nul
goto :FRDONE

:FRBAD
echo.
echo   The pipe character cannot be used, so nothing was saved.
echo   You can add the account from the menu with A.
timeout /t 3 /nobreak >nul

:FRDONE
goto :eof


:END
endlocal
exit /b 0
