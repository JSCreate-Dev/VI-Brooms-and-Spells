@echo off
title VI Brooms and Spells
pushd "%~dp0"
if not exist "python\python.exe" (
  echo Some files are missing. Extract the whole zip first, then start this from the extracted folder.
  echo If you did that, your antivirus may have removed python\python.exe.
  pause
  exit /b 1
)
"python\python.exe" -I -B "app\installer\install.py" uninstall %*
set "result=%errorlevel%"
popd
if /i not "%~1"=="--yes" pause
exit /b %result%
