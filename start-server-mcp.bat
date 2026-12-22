@echo off
setlocal
if not defined RESIDE_WEB_TOKEN (
  >&2 echo Set RESIDE_WEB_TOKEN in this terminal before starting MCP.
  exit /b 1
)
set "RESIDE_MCP_ENABLED=true"
call "%~dp0start-server.bat" %*
exit /b %ERRORLEVEL%
