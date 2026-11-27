@echo off
rem Installs OR updates every WaCa mod in this folder, in order (Core first) - run it again for each new build.
rem Removes the old all-in-one WaCa ModKit first if it is there; installs UE4SS (ue4ss-base) if the game has none.
rem Your settings are kept on an update (see install.ps1).
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp00-Uninstall-old-WaCaModKit\uninstall-old.ps1" %*
if errorlevel 1 goto end
for /f "delims=" %%d in ('dir /b /ad /on "%~dp0?-*"') do (
  if exist "%~dp0%%d\install.ps1" (
    echo.
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0%%d\install.ps1" %*
    if errorlevel 1 goto end
  )
)
echo.
echo All done. Start the game from Steam as usual.
:end
pause
