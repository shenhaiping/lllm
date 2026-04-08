@echo off
setlocal EnableExtensions

REM ## Bootstrap Python + Node.js under %REPO%\.tools (no admin, per-repo only).
REM ## Pin versions below; requires internet once per machine per fresh .tools folder.

set "REPO=%~dp0"
set "REPO=%REPO:~0,-1%"
set "TOOLS=%REPO%\.tools"
set "PY_DIR=%TOOLS%\python"
set "NODE_DIR=%TOOLS%\nodejs"
REM ## CPython install_only from astral-sh/python-build-standalone ^(full stdlib + venv; unzip only, no admin^)
set "CPY_VER=3.12.13"
set "CPY_REL=20260325"
set "NODE_VER=20.18.1"

if not exist "%TOOLS%" mkdir "%TOOLS%"

if exist "%PY_DIR%\python.exe" (
  "%PY_DIR%\python.exe" -m venv "%TOOLS%\_venv_smoke_chk" 2>nul
  if errorlevel 1 (
    echo [setup-tools] Existing .tools\python cannot create venv; replacing with standalone build...
    rmdir /s /q "%PY_DIR%" 2>nul
  ) else (
    rmdir /s /q "%TOOLS%\_venv_smoke_chk" 2>nul
    echo [setup-tools] Python already present: %PY_DIR%\python.exe
    goto :have_python
  )
)

echo [setup-tools] Downloading CPython %CPY_VER% install_only ^(github.com/astral-sh/python-build-standalone^)...
set "PY_TGZ=%TEMP%\cpython-%CPY_VER%-%RANDOM%.tar.gz"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls13; $u=('https://github.com/astral-sh/python-build-standalone/releases/download/{0}/cpython-{1}%%2B{2}-x86_64-pc-windows-msvc-install_only.tar.gz' -f '%CPY_REL%','%CPY_VER%','%CPY_REL%'); Invoke-WebRequest -Uri $u -OutFile '%PY_TGZ%' -UseBasicParsing -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'"
if errorlevel 1 (
  where curl >nul 2>&1
  if not errorlevel 1 (
    echo [setup-tools] Retrying download with curl.exe ...
    curl.exe -fsSL -o "%PY_TGZ%" "https://github.com/astral-sh/python-build-standalone/releases/download/20260325/cpython-3.12.13%%2B20260325-x86_64-pc-windows-msvc-install_only.tar.gz"
  )
)
if not exist "%PY_TGZ%" goto :py_dl_fail

set "PY_EXTRACT=%TOOLS%\_py_extract"
if exist "%PY_EXTRACT%" rmdir /s /q "%PY_EXTRACT%" 2>nul
mkdir "%PY_EXTRACT%" 2>nul
tar -xzf "%PY_TGZ%" -C "%PY_EXTRACT%"
if errorlevel 1 (
  del "%PY_TGZ%" 2>nul
  goto :py_expand_fail
)
del "%PY_TGZ%" 2>nul

if exist "%PY_DIR%" rmdir /s /q "%PY_DIR%" 2>nul
mkdir "%PY_DIR%" 2>nul

for /d %%D in ("%PY_EXTRACT%\*") do (
  xcopy /E /I /Y "%%D\*" "%PY_DIR%\" >nul
  goto :py_xcopy_done
)

:py_xcopy_done
rmdir /s /q "%PY_EXTRACT%" 2>nul

if not exist "%PY_DIR%\python.exe" goto :py_layout_fail

"%PY_DIR%\python.exe" -m pip --version >nul 2>&1
if errorlevel 1 (
  echo [setup-tools] Bootstrapping pip ^(ensurepip^)...
  "%PY_DIR%\python.exe" -m ensurepip --default-pip
  if errorlevel 1 goto :py_pip_fail
)

"%PY_DIR%\python.exe" -m venv "%TOOLS%\_venv_smoke"
if errorlevel 1 (
  echo ERROR: Standalone Python could not create a venv. Delete .tools\python and re-run setup-tools.bat
  goto :py_fail
)
rmdir /s /q "%TOOLS%\_venv_smoke" 2>nul

echo [setup-tools] Python ready: %PY_DIR%\python.exe

:have_python

if exist "%NODE_DIR%\node.exe" (
  echo [setup-tools] Node.js already present: %NODE_DIR%\node.exe
  goto :have_node
)

echo [setup-tools] Downloading Node.js v%NODE_VER% win-x64 zip ^(no admin^)...
set "NODE_ZIP=%TEMP%\node-%NODE_VER%-%RANDOM%.zip"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri 'https://nodejs.org/dist/v%NODE_VER%/node-v%NODE_VER%-win-x64.zip' -OutFile '%NODE_ZIP%' -UseBasicParsing"
if errorlevel 1 goto :node_dl_fail
if not exist "%NODE_ZIP%" goto :node_dl_fail

set "NODE_STAGE=%TOOLS%\_node_stage"
if exist "%NODE_STAGE%" rmdir /s /q "%NODE_STAGE%" 2>nul
mkdir "%NODE_STAGE%" 2>nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -LiteralPath '%NODE_ZIP%' -DestinationPath '%NODE_STAGE%' -Force"
if errorlevel 1 goto :node_expand_fail
del "%NODE_ZIP%" 2>nul

if exist "%NODE_DIR%" rmdir /s /q "%NODE_DIR%" 2>nul
mkdir "%NODE_DIR%" 2>nul
if not exist "%NODE_STAGE%\node-v%NODE_VER%-win-x64\node.exe" goto :node_layout_fail
xcopy /E /I /Y "%NODE_STAGE%\node-v%NODE_VER%-win-x64\*" "%NODE_DIR%\" >nul
rmdir /s /q "%NODE_STAGE%" 2>nul

if not exist "%NODE_DIR%\node.exe" goto :node_layout_fail
if not exist "%NODE_DIR%\npm.cmd" goto :node_layout_fail

echo [setup-tools] Node.js ready: %NODE_DIR%\node.exe

:have_node

echo [setup-tools] Done. Tools live under: %TOOLS%
endlocal
exit /b 0

:py_dl_fail
echo ERROR: Could not download CPython install_only tarball. Check network / firewall.
endlocal
exit /b 1

:py_expand_fail
echo ERROR: Could not extract Python tarball ^(tar -xzf failed^).
endlocal
exit /b 1

:py_layout_fail
echo ERROR: Python tarball had unexpected layout ^(no python.exe after extract^).
endlocal
exit /b 1

:py_pip_fail
echo ERROR: ensurepip failed; pip is required.
endlocal
exit /b 1

:py_fail
endlocal
exit /b 1

:node_dl_fail
echo ERROR: Could not download Node.js v%NODE_VER% zip. Check network / firewall.
endlocal
exit /b 1

:node_expand_fail
echo ERROR: Could not extract Node.js zip.
del "%NODE_ZIP%" 2>nul
endlocal
exit /b 1

:node_layout_fail
echo ERROR: Node.js zip layout unexpected ^(missing node.exe or npm.cmd^).
endlocal
exit /b 1
