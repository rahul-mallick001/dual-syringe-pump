@echo off
setlocal EnableDelayedExpansion
title Dual Syringe Pump - Setup
cd /d "%~dp0"

echo ============================================================
echo   Dual Syringe Pump Controller - One-Click Setup
echo ============================================================
echo.

REM 1. Find Python 3.10+ (ignoring Microsoft Store app alias stub)
set "PYTHON_EXE="
call :find_python

REM 2. If Python is missing, install Python 3.12 automatically
if "!PYTHON_EXE!"=="" (
    echo [0/4] Python 3.10+ was not found on this PC.
    echo       Installing Python 3.12 automatically ^(no admin required^)...
    echo.

    where winget >nul 2>nul
    if !ERRORLEVEL! EQU 0 (
        echo       Installing via Windows Package Manager ^(winget^)...
        winget install -e --id Python.Python.3.12 --scope user --silent --accept-package-agreements --accept-source-agreements >nul 2>nul
        call :find_python
    )

    if "!PYTHON_EXE!"=="" (
        echo       Downloading official Python 3.12.8 installer from python.org...
        set "PY_INSTALLER=%TEMP%\python-3.12.8-amd64.exe"
        powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri 'https://www.python.org/ftp/python/3.12.8/python-3.12.8-amd64.exe' -OutFile '%TEMP%\python-3.12.8-amd64.exe'"
        if exist "!PY_INSTALLER!" (
            echo       Installing Python 3.12.8 silently ^(please wait 1-2 minutes^)...
            start /wait "" "!PY_INSTALLER!" /quiet InstallAllUsers=0 PrependPath=1 Include_test=0
            del /q "!PY_INSTALLER!" >nul 2>nul
            call :find_python
        )
    )
)

if "!PYTHON_EXE!"=="" (
    echo [ERROR] Could not find or automatically install Python 3.10+.
    echo.
    echo   Please check your internet connection or install Python manually:
    echo     https://www.python.org/downloads/
    echo   Make sure to check "Add Python to PATH" during installation.
    echo.
    pause
    exit /b 1
)

echo [OK] Found Python:
!PYTHON_EXE! --version
echo.

REM 3. Create or verify virtual environment (.venv)
if not exist ".venv\Scripts\python.exe" (
    echo [1/5] Creating virtual environment in .venv ...
    !PYTHON_EXE! -m venv .venv
    if !ERRORLEVEL! NEQ 0 (
        echo [ERROR] Failed to create virtual environment.
        pause
        exit /b 1
    )
    echo       Virtual environment created successfully.
) else (
    echo [1/5] Existing virtual environment found in .venv.
)
echo.

REM 4. Upgrade pip & Install requirements
echo [2/5] Installing / updating dependencies from requirements.txt ...
.venv\Scripts\python.exe -m pip install --upgrade pip --quiet
.venv\Scripts\python.exe -m pip install -r requirements.txt --quiet
if !ERRORLEVEL! NEQ 0 (
    echo [WARNING] Retrying install with verbose output...
    .venv\Scripts\python.exe -m pip install -r requirements.txt
    if !ERRORLEVEL! NEQ 0 (
        echo [ERROR] Failed to install dependencies.
        pause
        exit /b 1
    )
)
echo       All Python dependencies installed successfully.
echo.

REM 5. Self-test validation
echo [3/5] Verifying installation...
.venv\Scripts\python.exe -c "import fastapi, uvicorn, serial, pydantic; print('      Verification passed: all core libraries load correctly.')"
if !ERRORLEVEL! NEQ 0 (
    echo [ERROR] Verification failed.
    pause
    exit /b 1
)
echo.

REM 6. FTDI USB-to-Serial Driver Installation
echo [4/5] Checking FTDI USB-to-Serial Driver...
set "FORCE_DRIVER=0"
if /i "%~1"=="--driver" set "FORCE_DRIVER=1"
if exist "%SystemRoot%\System32\drivers\ftser2k.sys" if "!FORCE_DRIVER!"=="0" (
    echo       FTDI USB Serial Driver is already installed.
) else (
    if exist "drivers\CDM212364_Setup_Win_11.exe" (
        echo       Installing FTDI USB-to-Serial Driver ^(accept UAC prompt if shown^)...
        start /wait "" "drivers\CDM212364_Setup_Win_11.exe"
        echo       Driver installer finished.
    ) else if exist "drivers\CDM v2.12.00 WHQL Certified.exe" (
        echo       Installing FTDI USB-to-Serial Driver ^(accept UAC prompt if shown^)...
        start /wait "" "drivers\CDM v2.12.00 WHQL Certified.exe"
        echo       Driver installer finished.
    ) else (
        echo [WARNING] Driver installer not found in drivers\ folder.
    )
)
echo.

REM 7. Desktop Shortcut Creation
echo [5/5] Creating Desktop Shortcut...
powershell -NoProfile -Command "$lnk = [System.IO.Path]::Combine([Environment]::GetFolderPath('Desktop'), 'Dual Syringe Pump.lnk'); if (Test-Path $lnk) { Remove-Item $lnk -Force }; $ws = New-Object -ComObject WScript.Shell; $s = $ws.CreateShortcut($lnk); $s.TargetPath = [System.IO.Path]::Combine('%~dp0', 'start.bat'); $s.WorkingDirectory = '%~dp0'; $s.Description = 'Dual Syringe Pump Controller'; $s.Save()" >nul 2>nul
if !ERRORLEVEL! EQU 0 (
    echo       Desktop shortcut 'Dual Syringe Pump' created!
) else (
    echo       Desktop shortcut skipped.
)
echo.

echo ============================================================
echo   Setup Complete! Everything is installed and ready.
echo ============================================================
echo.
echo   To launch the application at any time:
echo     - Double-click 'start.bat' in this folder
echo     - Or use the 'Dual Syringe Pump' shortcut on your Desktop
echo.
if "%NO_LAUNCH_PROMPT%"=="1" goto :eof
set /p LAUNCH_NOW="Would you like to launch the application now? [Y/N, default Y]: "
if /i "!LAUNCH_NOW!"=="" set "LAUNCH_NOW=Y"
if /i "!LAUNCH_NOW!"=="Y" (
    echo.
    echo Starting Dual Syringe Pump...
    start "" "%~dp0start.bat"
)
goto :eof

:find_python
where py >nul 2>nul
if !ERRORLEVEL! EQU 0 (
    py -3 -c "import sys; assert sys.version_info >= (3,10)" >nul 2>nul
    if !ERRORLEVEL! EQU 0 (
        set "PYTHON_EXE=py -3"
        goto :eof
    )
)
where python >nul 2>nul
if !ERRORLEVEL! EQU 0 (
    python -c "import sys; assert sys.version_info >= (3,10)" >nul 2>nul
    if !ERRORLEVEL! EQU 0 (
        set "PYTHON_EXE=python"
        goto :eof
    )
)
for %%V in (314 313 312 311 310) do (
    if exist "%LocalAppData%\Programs\Python\Python%%V\python.exe" (
        set "PYTHON_EXE="%LocalAppData%\Programs\Python\Python%%V\python.exe""
        goto :eof
    )
    if exist "%ProgramFiles%\Python%%V\python.exe" (
        set "PYTHON_EXE="%ProgramFiles%\Python%%V\python.exe""
        goto :eof
    )
)
goto :eof
