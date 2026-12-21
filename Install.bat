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

:: 1. Права администратора
net session >nul 2>&1
if errorlevel 1 (
    echo [!] Запусти ОТ АДМИНИСТРАТОРА.
    pause
    exit /b 1
)

:: 2. Проверка .efi
if not exist "%EFI_SRC%" (
    echo [!] Нет %EFI_SRC%
    pause
    exit /b 1
)
echo [+] Найден %EFI_SRC%

:: 3. Монтирование ESP
echo [*] Монтирую ESP на %ESP_LETTER% ...
mountvol %ESP_LETTER% /s >nul 2>&1
if not exist "%ESP_LETTER%\" (
    echo [!] ESP не смонтирована. Запусти mountvol S: /s вручную.
    pause
    exit /b 1
)
echo [+] ESP на %ESP_LETTER%

:: 4. Копирование
if not exist "%TARGET_DIR%" mkdir "%TARGET_DIR%"
copy /Y "%EFI_SRC%" "%TARGET_DIR%\%EFI_NAME%" >nul
if errorlevel 1 (
    echo [!] Не скопировалось.
    pause
    exit /b 1
)
echo [+] Скопирован в %TARGET_DIR%\%EFI_NAME%

:: 5. Создание записи (без парсинга — берём GUID из вывода)
echo [*] Создаю запись %DESC% ...
set "GUID="
for /f "tokens=2 delims={}" %%G in ('bcdedit /create /d "%DESC%" /application bootapp') do (
    set "GUID={%%G}"
    goto :got_guid
)
:got_guid
if not defined GUID (
    echo [!] Не удалось создать запись.
    pause
    exit /b 1
)
echo [+] GUID: %GUID%

:: 6. path и device
bcdedit /set %GUID% path "%TARGET_PATH%" >nul
bcdedit /set %GUID% device partition=%ESP_LETTER% >nul
echo [+] path = %TARGET_PATH%

:: 7. Первой в fwbootmgr
bcdedit /set {fwbootmgr} displayorder %GUID% /addfirst >nul
if errorlevel 1 (
    echo [!] displayorder не сработал.
)

:: 8. Проверка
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
echo Удалить:
echo   bcdedit /delete %GUID%
echo   del "%TARGET_DIR%\%EFI_NAME%"
echo   rmdir "%TARGET_DIR%"
pause
endlocal
