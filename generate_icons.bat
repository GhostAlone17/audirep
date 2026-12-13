@echo off
echo ======================================
echo  AudiRep - Generar iconos PNG desde SVG
echo ======================================
echo.
echo Opcion 1: Usar Inkscape (si esta instalado)
echo Opcion 2: Usar ImageMagick (si esta instalado)
echo Opcion 3: Instrucciones manuales
echo.
set /p choice="Selecciona (1-3): "

if "%choice%"=="1" goto inkscape
if "%choice%"=="2" goto imagemagick
if "%choice%"=="3" goto manual
goto end

:inkscape
echo.
echo Generando PNGs con Inkscape...
inkscape "assets\images\icon.svg" --export-type=png --export-filename="assets\images\icon.png" -w 512 -h 512
inkscape "assets\images\icon.svg" --export-type=png --export-filename="assets\images\icon_foreground.png" -w 1024 -h 1024
inkscape "assets\images\icon.svg" --export-type=png --export-filename="assets\images\splash.png" -w 1024 -h 1024
echo Listo. Ahora ejecuta: flutter pub run flutter_launcher_icons
goto end

:imagemagick
echo.
echo Generando PNGs con ImageMagick...
magick -background none -resize 512x512 "assets\images\icon.svg" "assets\images\icon.png"
magick -background none -resize 1024x1024 "assets\images\icon.svg" "assets\images\icon_foreground.png"
magick -background none -resize 1024x1024 "assets\images\icon.svg" "assets\images\splash.png"
echo Listo. Ahora ejecuta: flutter pub run flutter_launcher_icons
goto end

:manual
echo.
echo INSTRUCCIONES MANUALES:
echo.
echo 1. Abre assets\images\icon.svg en tu navegador
echo 2. Usa una herramienta online para convertir SVG a PNG:
echo    - https://svgtopng.com/
echo    - https://cloudconvert.com/svg-to-png
echo.
echo 3. Genera estos archivos:
echo    - assets\images\icon.png (512x512)
echo    - assets\images\icon_foreground.png (1024x1024)
echo    - assets\images\splash.png (1024x1024)
echo.
echo 4. Luego ejecuta:
echo    flutter pub run flutter_launcher_icons
echo    flutter pub run flutter_native_splash:create
goto end

:end
echo.
pause
