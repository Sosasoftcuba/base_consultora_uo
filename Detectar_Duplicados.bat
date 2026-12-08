@echo off
setlocal enabledelayedexpansion
title Mover PDFs Duplicados

set "CARPETA_PDFS=%~dp0Base_Tesis\Tesis"
set "CARPETA_DUPLICADAS=%~dp0Base_Tesis\Duplicadas"

echo ====================================================
echo   DETECTOR DE PDFs DUPLICADOS
echo ====================================================
echo.

if not exist "%CARPETA_PDFS%\" (
    echo [ERROR] No existe: %CARPETA_PDFS%
    pause & exit /b 1
)

if not exist "%CARPETA_DUPLICADAS%\" mkdir "%CARPETA_DUPLICADAS%"

:: Archivo temporal: HASH|NOMBRE
set "TMP=%TEMP%\pdf_hash_%RANDOM%.txt"
if exist "%TMP%" del "%TMP%"

echo [1/2] Calculando hashes MD5...
echo.

set /a total=0
for %%F in ("%CARPETA_PDFS%\*.pdf") do (
    set /a total+=1
    set "hash="
    for /f "delims=" %%H in ('certutil -hashfile "%%F" MD5 2^>nul ^| findstr /r "^[0-9a-f][0-9a-f ]*$"') do (
        if not defined hash (
            set "hash=%%H"
            set "hash=!hash: =!"
        )
    )
    if defined hash (
        echo !hash!^|%%~nxF>>"%TMP%"
    ) else (
        echo    [AVISO] Sin hash: %%~nxF
    )
)

echo [OK] %total% archivos procesados.
echo.

if not exist "%TMP%" (
    echo [i] No se pudo calcular ningun hash.
    goto FIN
)

echo [2/2] Detectando duplicados...
echo.

:: Ordenar por hash. Los duplicados quedan juntos.
sort "%TMP%" > "%TMP%.sorted"

set "hash_prev="
set "nombre_prev="
set /a num_dups=0

for /f "usebackq tokens=1,* delims=|" %%A in ("%TMP%.sorted") do (
    if "%%A"=="!hash_prev!" (
        echo [!] DUPLICADO: %%B  ^(igual a: !nombre_prev!^)
        echo %%B>>"%TMP%.dups"
        set /a num_dups+=1
    ) else (
        set "hash_prev=%%A"
        set "nombre_prev=%%B"
    )
)

echo.
if %num_dups% equ 0 (
    echo [OK] No hay duplicados.
    goto FIN
)

echo ====================================================
echo   Se encontraron %num_dups% duplicado^(s^).
echo ====================================================
echo.

choice /C SN /M "Mover los duplicados a Duplicadas"
if errorlevel 2 goto NO_MOVER

echo.
echo Moviendo archivos...
set /a movidos=0

for /f "usebackq delims=" %%F in ("%TMP%.dups") do (
    set "origen=%CARPETA_PDFS%\%%F"
    set "destino=%CARPETA_DUPLICADAS%\%%F"

    if exist "!destino!" (
        set /a contador=1
        set "base=%%~nF"
        set "ext=%%~xF"
        call :renombrar
    )

    move /Y "!origen!" "!destino!" >nul 2>&1
    if !errorlevel! equ 0 (
        echo    [OK] %%F
        set /a movidos+=1
    ) else (
        echo    [AVISO] No se pudo mover: %%F
    )
)

echo.
echo [OK] Se movieron %movidos% archivo(s).
goto FIN

:renombrar
set "destino=%CARPETA_DUPLICADAS%\!base!_!contador!!ext!"
if exist "!destino!" (
    set /a contador+=1
    goto renombrar
)
goto :eof

:NO_MOVER
echo.
echo [i] No se movio nada.

:FIN
if exist "%TMP%" del "%TMP%" 2>nul
if exist "%TMP%.sorted" del "%TMP%.sorted" 2>nul
if exist "%TMP%.dups" del "%TMP%.dups" 2>nul
echo.
pause
endlocal