@echo off
echo ======================================
echo  AudiRep - Build de APK por arquitectura
echo ======================================
echo.

echo [1/4] Limpiando build anterior...
flutter clean

echo [2/4] Recuperando dependencias...
flutter pub get

echo [3/4] Generando código de Drift...
flutter pub run build_runner build --delete-conflicting-outputs

echo [4/4] Construyendo APKs por arquitectura...
echo.
echo Opciones:
echo   [1] APK por arquitectura (arm64-v8a, armeabi-v7a, x86_64)
echo   [2] APK universal (todas las arquitecturas)
echo   [3] App Bundle (.aab) para Play Store
echo   [4] Salir
echo.

set /p choice="Selecciona una opción (1-4): "

if "%choice%"=="1" goto split
if "%choice%"=="2" goto universal
if "%choice%"=="3" goto bundle
if "%choice%"=="4" goto end

:split
echo.
echo Construyendo APKs separados por arquitectura...
flutter build apk --release --split-per-abi
echo.
echo APKs generados en: build/app/outputs/flutter-apk/
dir /b build\app\outputs\flutter-apk\*.apk
goto end

:universal
echo.
echo Construyendo APK universal...
flutter build apk --release
echo.
echo APK generado en: build/app/outputs/flutter-apk/app-release.apk
goto end

:bundle
echo.
echo Construyendo App Bundle para Play Store...
flutter build appbundle --release
echo.
echo AAB generado en: build/app/outputs/bundle/release/
dir /b build\app\outputs\bundle\release\*.aab
goto end

:end
echo.
echo ¡Listo! Revisa la carpeta build/app/outputs/
pause
