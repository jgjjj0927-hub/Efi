@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

set "EFI_NAME=wormquiz.efi"
set "EFI_SRC=C:\Users\User\Downloads\%EFI_NAME%"
set "ESP_LETTER=S:"
set "TARGET_DIR=%ESP_LETTER%\EFI\WormQuiz"
set "TARGET_PATH=\EFI\WormQuiz\%EFI_NAME%"
set "DESC=WormQuiz"

echo ============================================
echo   WormQuiz installer
echo ============================================
echo.

:: 1. Проверка прав администратора
net session >nul 2>&1
if errorlevel 1 (
    echo [!] Запусти этот файл ОТ АДМИНИСТРАТОРА.
    pause
    exit /b 1
)

:: 2. Проверка исходного .efi
if not exist "%EFI_SRC%" (
    echo [!] Не найден %EFI_SRC%
    echo     Положи wormquiz.efi в C:\Users\User\Downloads\
    pause
    exit /b 1
)
echo [+] Найден %EFI_SRC%

:: 3. Монтирование ESP
echo [*] Монтирую ESP на %ESP_LETTER% ...
mountvol %ESP_LETTER% /s >nul 2>&1
if errorlevel 1 (
    echo [!] mountvol не сработал. Пробую diskpart...
    diskpart /s "%~dp0mount_esp.txt"
    if errorlevel 1 (
        echo [!] Не удалось смонтировать ESP.
        pause
        exit /b 1
    )
)
if not exist "%ESP_LETTER%\" (
    echo [!] ESP не смонтирована.
    pause
    exit /b 1
)
echo [+] ESP смонтирована на %ESP_LETTER%

:: 4. Копирование .efi
if not exist "%TARGET_DIR%" mkdir "%TARGET_DIR%"
copy /Y "%EFI_SRC%" "%TARGET_DIR%\%EFI_NAME%" >nul
if errorlevel 1 (
    echo [!] Не удалось скопировать %EFI_NAME%
    pause
    exit /b 1
)
echo [+] Скопирован в %TARGET_DIR%\%EFI_NAME%

:: 5. Поиск существующей записи WormQuiz
set "GUID="
for /f "tokens=1,2 delims= " %%a in ('bcdedit /enum all ^| findstr /i /c:"%DESC%"') do (
    rem description не содержит GUID — пропускаем
)
:: Ищем GUID: блок с description WormQuiz
for /f "tokens=*" %%L in ('bcdedit /enum all') do (
    set "LINE=%%L"
    echo !LINE! | findstr /i /c:"%DESC%" >nul
    if not errorlevel 1 (
        rem следующая строка — identifier
        set "FOUND_DESC=1"
    ) else (
        if defined FOUND_DESC (
            echo !LINE! | findstr /i /c:"identifier" >nul
            if not errorlevel 1 (
                for /f "tokens=2" %%G in ("!LINE!") do set "GUID=%%G"
                set "FOUND_DESC="
            )
        )
    )
)

:: 6. Если записи нет — создаём
if not defined GUID (
    echo [*] Создаю запись %DESC% ...
    for /f "tokens=*" %%L in ('bcdedit /create /d "%DESC%" /application bootapp') do (
        echo %%L | findstr /i /c:"{" >nul
        if not errorlevel 1 (
            for /f "tokens=2" %%G in ("%%L") do set "GUID=%%G"
        )
    )
)

if not defined GUID (
    echo [!] Не удалось создать/найти запись %DESC%
    pause
    exit /b 1
)
echo [+] GUID: %GUID%

:: 7. Установка path и device
bcdedit /set %GUID% path "%TARGET_PATH%" >nul
bcdedit /set %GUID% device partition=%ESP_LETTER% >nul
echo [+] path = %TARGET_PATH%

:: 8. Поставить первой в fwbootmgr
bcdedit /set {fwbootmgr} displayorder %GUID% /addfirst >nul
if errorlevel 1 (
    echo [!] Не удалось поставить в displayorder
)

:: 9. Проверка
echo.
echo ============================================
echo   Проверка
echo ============================================
bcdedit /enum %GUID%
echo.
bcdedit /enum {fwbootmgr}
echo.

echo [OK] Готово. Перезагрузись: shutdown /r /t 0
echo.
echo Чтобы удалить:
echo   bcdedit /delete %GUID%
echo   del "%TARGET_DIR%\%EFI_NAME%"
echo   rmdir "%TARGET_DIR%"
echo.
pause
endlocal
