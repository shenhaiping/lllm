@echo off

setlocal EnableExtensions

set "ROOT=%~dp0"

set "ROOT=%ROOT:~0,-1%"

set "AIAPI=%ROOT%\full-stack-deepagents\ai-api"

set "REQ=%AIAPI%\requirements.txt"

set "VENVPY=%AIAPI%\venv\Scripts\python.exe"



if not exist "%REQ%" (

  echo ERROR: requirements.txt not found:

  echo   %REQ%

  exit /b 1

)



if exist "%VENVPY%" (

  echo Using existing venv: %AIAPI%\venv

  "%VENVPY%" -m pip install -r "%REQ%"

  if errorlevel 1 exit /b 1

  goto :done

)



REM ## Use only repo-local Python under %ROOT%\.tools ^(setup-tools.bat; no admin, not shared with other projects^)

if not exist "%ROOT%\.tools\python\python.exe" (

  echo [install] Project tools missing. Running setup-tools.bat ^(downloads Python/Node into .tools; needs internet once^)...

  call "%ROOT%\setup-tools.bat"

  if errorlevel 1 exit /b 1

)

set "PYEXE=%ROOT%\.tools\python\python.exe"

"%PYEXE%" --version >nul 2>&1

if errorlevel 1 (

  echo ERROR: Broken Python at "%PYEXE%". Delete the folder .tools\python and run setup-tools.bat again.

  exit /b 1

)

:pip_install

echo Using project-local Python: %PYEXE%

echo No venv at ai-api\venv — installing into the current Python environment.

echo Tip: run  "%PYEXE%" -m venv "%AIAPI%\venv"  then re-run this script to use an isolated env ^(matches start-all.bat^).

"%PYEXE%" -m pip install -r "%REQ%"

if errorlevel 1 exit /b 1



:done

echo.

echo Finished installing full-stack-deepagents\ai-api\requirements.txt

endlocal

exit /b 0
