@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist "reside-server.exe" (
  >&2 echo Put reside-server.exe next to this script.
  popd
  exit /b 1
)
".\reside-server.exe" --headless --listen 127.0.0.1:8080 %*
set "status=%ERRORLEVEL%"
popd
exit /b %status%
