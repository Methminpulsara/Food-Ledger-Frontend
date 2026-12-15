@echo off
setlocal EnableExtensions

set "GRADLE_VERSION=8.7"
if not defined GRADLE_USER_HOME set "GRADLE_USER_HOME=%USERPROFILE%\.gradle"
set "GRADLE_INSTALL_ROOT=%GRADLE_USER_HOME%\foodledger-wrapper"
set "GRADLE_BIN=%GRADLE_INSTALL_ROOT%\gradle-%GRADLE_VERSION%\bin\gradle.bat"

if not exist "%GRADLE_BIN%" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0download_gradle.ps1" -GradleVersion "%GRADLE_VERSION%" -InstallRoot "%GRADLE_INSTALL_ROOT%"
    if errorlevel 1 exit /b 1
)

if not exist "%GRADLE_BIN%" (
    echo Gradle could not be installed. Check your internet connection and try again.
    exit /b 1
)

pushd "%~dp0"
call "%GRADLE_BIN%" %*
set "BUILD_RESULT=%ERRORLEVEL%"
popd
exit /b %BUILD_RESULT%
