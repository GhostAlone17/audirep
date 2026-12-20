# AudiRep — Reproductor de música móvil

AudiRep es un reproductor de música para Android construido con **Flutter + Dart**, diseñado para ser **moderno, simple y optimizado**.

## Características implementadas

- **Biblioteca automática**: escanea canciones del dispositivo con `on_audio_query` y guarda en SQLite (Drift).
- **Carátulas reales**: muestra miniaturas de álbumes con caché en disco.
- **Pestañas**: Canciones, Álbumes, Artistas.
- **Reproducción en segundo plano**: notificación, pantalla de bloqueo, auriculares/Bluetooth con `audio_service`.
- **Cola de reproducción**: siguiente/anterior, modos de orden.
- **Visualizador de ondas**: 4 estilos (Barras, Radial, Partículas, Osciloscopio) con datos FFT reales desde Android.
- **Ecualizador nativo**: sliders por banda, Bass Boost, Virtualizer, presets (Bajos, Rock, Pop, Jazz, Clásica).
- **Sleep Timer**: 15/30/45/60 minutos con cuenta regresiva.
- **Ajustes**: tema oscuro/claro, información de la app.
- **Permisos claros**: diálogo explicativo para micrófono (Visualizer).

## Arquitectura

```
lib/
├── core/
│   ├── theme/          # Material 3, oscuro por defecto (AMOLED)
│   ├── constants/      # Valores mágicos centralizados
│   ├── providers/      # Proveedor de tema
│   ├── permissions/    # Servicio de permisos con diálogos
│   └── native/         # Puente Kotlin (MethodChannel + EventChannel)
├── data/
│   ├── local/          # Drift (SQLite), DAOs, servicios de carátulas
│   │   ├── tables/     # Tablas AudioTracks, PlayerHistory
│   │   ├── dao/        # SongDao, PlayerHistoryDao
│   │   └── ...
│   └── scanner/
│       ├── interfaces/ # SongRepository (interfaz propia)
│       └── implementation/ # OnAudioQuerySongRepository, AudioScannerService
├── domain/
│   └── entities/       # Song (entidad de dominio pura)
└── features/
    ├── library/        # Biblioteca con pestañas, búsqueda, carátulas
    ├── player/         # AudioPlayerService, AudioServiceHandler (segundo plano)
    ├── equalizer/      # Ecualizador con sliders y presets
    ├── visualizer/     # Pantalla de ondas con 4 estilos
    │   └── styles/     # bars, radial, particles, oscilloscope
    └── settings/       # Ajustes, sleep timer
```

## Instalación

### Requisitos
- Flutter SDK 3.19+
- Android Studio o VS Code
- Móvil Android con depuración USB activada

### Pasos

```bash
cd C:\dev\audi_rep

# 1. Crear proyecto nativo (Android, iOS, etc.)
flutter create .

# 2. Instalar dependencias
flutter pub get

# 3. Generar código de Drift (obligatorio)
flutter pub run build_runner build --delete-conflicting-outputs

# 4. Crear carpetas de assets
mkdir -p assets/audio assets/images

# 5. Copiar un archivo MP3 de prueba
# Copia tu MP3 a: assets/audio/example.mp3

# 6. Ejecutar pruebas
flutter test

# 7. Ejecutar en móvil
flutter run
```

### Configuración de íconos y splash (opcional)

1. Crea estas imágenes en `assets/images/`:
   - `icon.png` (512x512) — ícono de la app
   - `icon_foreground.png` (1024x1024) — foreground para Android adaptive
   - `splash.png` (1024x1024) — pantalla de inicio

2. Genera:
```bash
flutter pub run flutter_launcher_icons
flutter pub run flutter_native_splash:create
```

## Permisos

La app solicita automáticamente:
- **READ_MEDIA_AUDIO** (Android 13+) o **READ_EXTERNAL_STORAGE** (anteriores) — para escanear biblioteca.
- **RECORD_AUDIO** — para el Visualizer (no graba; solo captura FFT del audio en reproducción).
- **FOREGROUND_SERVICE** — para reproducción en segundo plano.
- **POST_NOTIFICATIONS** — para notificación de reproducción.

## Estructura de canales nativos

| Canal | Tipo | Propósito |
|-------|------|-----------|
| `audi_rep/audio` | MethodChannel | Configuración de ecualizador, BassBoost, Virtualizer, Visualizer |
| `audi_rep/visualizer` | EventChannel | Stream de 32 bandas FFT normalizadas (0.0 - 1.0) a 30-60 fps |

## Pruebas

```bash
flutter test
```

Incluye:
- `test/song_test.dart` — entidad Song
- `test/player_controller_test.dart` — cola, modos, play/pause
- `test/visualizer_bars_test.dart` — pintura de estilos
- `test/widget_test.dart` — renderizado de biblioteca

## Próximos pasos (Sprint 6-7)

- **Gapless/crossfade**: configurar en `just_audio`.
- **Tema AMOLED confirmado**: ya oscuro por defecto.
- **Caché de carátulas**: ya implementado.
- **Sleep timer**: ya implementado.
- **Permisos en tiempo de ejecución**: ya implementado con diálogos claros.
- **Publicación Play Store**: íconos, capturas, política de privacidad.

## Documentación

| Documento | Qué contiene |
|---|---|
| `DECISIONES.md` | Por qué cada paquete y enfoque técnico. |
| `docs/LECCIONES_ERRORES.md` | Errores con causa raíz y lección aprendida, para no recaer (incluye los fallos de entorno del SDK/NDK). |
| `docs/VERIFICACION_POST_BUILD.md` | **Pasos después del build**: pipeline (analyze → test → APK → inspección → dispositivo → archivar), comandos exactos, tamaño esperado y triage de fallos. |
| `test/variantes_visuales/README.md` | Bocetos, decisiones de UI y fases (incluye los widgets de pantalla de inicio y cómo probarlos). |

## Licencia

Proyecto privado. Todos los derechos reservados.
