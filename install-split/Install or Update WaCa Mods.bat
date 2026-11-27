@echo off
rem One click: installs or updates the WaCa mods from the NEWEST WaCa-mods-play-<date> build in this folder.
rem (tools/publish_play_bundle.sh puts each new build here; nothing old is deleted.) Your settings are kept.
setlocal
set NEWEST=
for /f "delims=" %%d in ('dir /b /ad /o-n "%~dp0WaCa-mods-play-*" 2^>nul') do if not defined NEWEST set NEWEST=%%d
if not defined NEWEST (
  echo No WaCa-mods-play-* build found next to this file.
  pause
  exit /b 1
)
echo Newest build: %NEWEST%
call "%~dp0%NEWEST%\install-all.bat" %*
