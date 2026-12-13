@echo off
echo ======================================
echo  AudiRep - Instalación completa
echo ======================================
echo.

echo [1/8] Creando estructura Flutter...
flutter create .

echo [2/8] Instalando dependencias...
flutter pub get

echo [3/8] Generando código de Drift...
flutter pub run build_runner build --delete-conflicting-outputs

echo [4/8] Creando carpetas de assets...
if not exist "assets\audio" mkdir "assets\audio"
if not exist "assets\images" mkdir "assets\images"

echo [5/8] Listo para íconos y splash.
echo.
echo NOTA: Necesitas crear estos archivos de imagen:
echo   - assets/images/icon.png (512x512)
echo   - assets/images/icon_foreground.png (1024x1024 para Android adaptive)
echo   - assets/images/splash.png (1024x1024)
echo   - assets/images/default_album_art.png (placeholder)
echo.
echo Luego ejecuta:
echo   flutter pub run flutter_launcher_icons
echo   flutter pub run flutter_native_splash:create
echo.

echo [6/8] Ejecutando pruebas de Dart...
flutter test

echo [7/8] Verificando estructura...
echo.
echo Estructura creada:
dir /s /b lib\*.dart | findstr /v ".g.dart"
echo.

echo [8/8] Listo.
echo.
echo PASOS PARA PROBAR EN MÓVIL:
echo   1. Copia un archivo MP3 en assets\audio\example.mp3
echo   2. Conecta un Android con depuración USB
echo   3. Ejecuta: flutter run
echo   4. Concede permisos cuando se solicite
echo   5. Toca "Escanear" en la app
echo   6. Toca una canción para abrir el visualizador
echo   7. Toca "Ecualizador" en la barra inferior
echo   8. Toca "Ajustes" para configurar tema y sleep timer
echo.
pause
