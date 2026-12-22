@echo off
setlocal EnableDelayedExpansion

title PrintAll

echo ============================================
echo   PrintAll - print all DOCX from folder
echo ============================================
echo.

:: --- 1. Printers: USB first, then all ---
echo [*] Finding printers...
echo.

set "PRINT_COUNT=0"

:: USB-принтеры (PortName LIKE USB%)
for /f "tokens=1,* delims=:" %%A in ('powershell -NoProfile -Command "Get-Printer ^| Where-Object { $_.PortName -like 'USB*' } ^| ForEach-Object { $_.Name + ':' + $_.PortName }" 2^>nul') do (
    set "PNAME=%%A"
    set "PPORT=%%B"
    if not "!PNAME!"=="" (
        set /a PRINT_COUNT+=1
        set "PRINTER_!PRINT_COUNT!=!PNAME!"
        set "PORT_!PRINT_COUNT!=!PPORT!"
        echo   !PRINT_COUNT!. [USB] !PNAME!  ^(!PPORT!^)
    )
)

set "USB_COUNT=!PRINT_COUNT!"

:: Остальные принтеры
for /f "tokens=1,* delims=:" %%A in ('powershell -NoProfile -Command "Get-Printer ^| Where-Object { $_.PortName -notlike 'USB*' } ^| ForEach-Object { $_.Name + ':' + $_.PortName }" 2^>nul') do (
    set "PNAME=%%A"
    set "PPORT=%%B"
    if not "!PNAME!"=="" (
        set /a PRINT_COUNT+=1
        set "PRINTER_!PRINT_COUNT!=!PNAME!"
        set "PORT_!PRINT_COUNT!=!PPORT!"
        echo   !PRINT_COUNT!. !PNAME!  ^(!PPORT!^)
    )
)

if !PRINT_COUNT! EQU 0 (
    echo [!] No printers found.
    pause
    exit /b 1
)

echo.
set /p "CHOICE=Printer number: "
if not defined PRINTER_!CHOICE! (
    echo [!] Invalid number.
    pause
    exit /b 1
)

for /f "tokens=*" %%A in ("!PRINTER_%CHOICE%!") do set "SELECTED=%%A"
for /f "tokens=*" %%A in ("!PORT_%CHOICE%!") do set "SELECTED_PORT=%%A"

echo.
echo [+] Selected: !SELECTED!  ^(!SELECTED_PORT!^)
echo.

:: --- 2. Folder ---
set /p "FOLDER=Folder with DOCX: "
if not exist "!FOLDER!" (
    echo [!] Folder not found: !FOLDER!
    pause
    exit /b 1
)

:: --- 3. Find DOCX ---
set "COUNT=0"
for /r "!FOLDER!" %%F in (*.docx) do (
    set /a COUNT+=1
    set "FILE_!COUNT!=%%F"
)

if !COUNT! EQU 0 (
    echo [!] No DOCX files.
    pause
    exit /b 1
)

echo [+] Files found: !COUNT!
echo.

:: --- 4. Print ---
set "FAIL=0"
for /l %%I in (1,1,!COUNT!) do (
    call set "CUR=%%FILE_%%I%%"
    echo [*] Printing %%I/!COUNT!: "!CUR!"
    start "" /wait winword.exe /q "!CUR!" /mFilePrintDefault /mFileExit
    if errorlevel 1 (
        echo [!] Print failed: "!CUR!"
        set /a FAIL+=1
    )
)

echo.
echo ============================================
if !FAIL! EQU 0 (
    echo   Print complete
) else (
    echo   Print complete with errors: !FAIL!
)
echo ============================================
echo.
pause
endlocal
