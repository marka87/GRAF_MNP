@echo off
rem Flasht die GRAF-MNP-Firmware ueber J-Link (SWD) und startet das Board per Hardware-Reset neu.
setlocal
cd /d "%~dp0"
set "ELF=Firmware\GRAF_MNPA_v1.2.2.elf"

rem STM32_Programmer_CLI suchen: erst Einzelinstallation des CubeProgrammers, dann CubeIDE unter C:\ST
set "CLI=%ProgramFiles%\STMicroelectronics\STM32Cube\STM32CubeProgrammer\bin\STM32_Programmer_CLI.exe"
if not exist "%CLI%" (
    set "CLI="
    if exist "C:\ST" for /r "C:\ST" %%F in (STM32_Programmer_CLI.exe) do if exist "%%F" set "CLI=%%F"
)
if not defined CLI (
    echo STM32_Programmer_CLI.exe nicht gefunden.
    echo Bitte STM32CubeIDE nach C:\ST installieren oder den STM32CubeProgrammer installieren.
    pause
    exit /b 1
)

echo Programmer: %CLI%
echo Firmware:   %ELF%
echo.
"%CLI%" -c port=JLINK index=0 -d "%ELF%" -v
if errorlevel 1 goto fehler
rem Reset als eigener Aufruf: im selben Aufruf wie -d bleibt der Kern ueber J-Link angehalten
"%CLI%" -c port=JLINK index=0 -hardRst
if errorlevel 1 goto fehler
echo.
echo Firmware erfolgreich geflasht, Board wurde neu gestartet.
pause
exit /b 0

:fehler
echo.
echo *** FEHLER beim Flashen. J-Link angeschlossen? Board versorgt? ***
pause
exit /b 1
