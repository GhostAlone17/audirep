# Decisiones de arquitectura — Audi Rep

## Stack tecnológico

| Componente | Elección | Justificación |
|------------|----------|---------------|
| **UI** | Flutter + Dart | Animaciones a 60fps con `CustomPainter`, un solo código para Android/iOS futuro. |
| **Estado** | Riverpod | Gestión reactiva, fácil de testear, sin boilerplate de Provider. |
| **Reproducción** | `just_audio` | Maduro, mantenido por daftapps, soporte completo de formatos. |
| **Segundo plano** | `audio_service` | Notificación, pantalla de bloqueo, auriculares, Bluetooth. |
| **Sesión de audio** | `audio_session` | Obtener `androidAudioSessionId` para compartir con puente nativo. |
| **Escaneo** | `on_audio_query` | Wrapper sobre `MediaStore` de Android; se aisló detrás de `SongRepository`. |
| **Carátulas** | `query_artwork_plugin` | Open-source, accede a carátulas reales sin lidiar con `content://`. |
| **Base de datos** | Drift (SQLite) | Fuente de verdad de la biblioteca, batch insert para escaneo masivo. |
| **Permisos** | `permission_handler` | Diálogos claros, especialmente para micrófono (Visualizer). |
| **Ecualizador** | Kotlin nativo | `Equalizer`, `BassBoost`, `Virtualizer` anexados al mismo `audioSessionId` de `just_audio`. |
| **Visualizador** | Kotlin + `EventChannel` | `Visualizer` de Android envía 32 bandas FFT a 30-60 fps. |

## Arquitectura por capas

```
core/       → tema, constantes, permisos, puente nativo
data/       → Drift (tablas, DAOs), escáner, servicios
domain/     → entidades puras (Song), sin dependencias de Flutter
features/   → UI por feature (library, player, equalizer, visualizer, settings)
```

### Principios clave

1. **UI nunca toca audio directamente**: habla con `AudioPlayerService` (Riverpod).
2. **Base de datos es la fuente de verdad**: no se lee el sistema de archivos en cada arranque.
3. **Aislar paquetes de terceros** detrás de interfaces propias (`SongRepository`).
4. **Un estilo de onda = una clase**: implementa `VisualizerStyle` con `paint(canvas, size, data)`.
5. **Puente nativo compartido**: ecualizador y visualizador usan el mismo `audioSessionId`.

## Puente nativo (Kotlin)

| Canal | Tipo | Datos |
|-------|------|-------|
| `audi_rep/audio` | MethodChannel | Configuración de efectos, sessionId, bandas |
| `audi_rep/visualizer` | EventChannel | 32 valores FFT normalizados (0.0 - 1.0) |

### Integración audioSessionId

1. `AudioPlayerService.play()` obtiene `androidAudioSessionId` de `AudioSession`.
2. Se envía a Kotlin vía `setAudioSessionId`.
3. Kotlin crea `Equalizer`, `BassBoost`, `Virtualizer`, `Visualizer` sobre esa sesión.
4. Todos los efectos actúan sobre el mismo stream de audio.

## Escaneo incremental

- Primera vez: `scanFullLibrary()` → `MediaStore.Audio` → batch insert en Drift.
- Siguientes: `scanIncremental()` → compara `size` y `dateModified` → solo inserta/actualiza cambios.
- Limpieza: `deleteMissing()` elimina canciones que ya no existen en el dispositivo.

## Carátulas

1. `on_audio_query` guarda `albumArt` (URI `content://`) en Drift.
2. `AlbumArtService` usa `query_artwork_plugin` para obtener el `File`.
3. Se copia a `documents/artwork_cache/` para caché en disco.
4. `AlbumArtWidget` muestra la imagen real o fallback a ícono.

## Visualizador

### Estilos implementados

| Estilo | Descripción |
|--------|-------------|
| **Barras** | Espectro clásico de barras verticales |
| **Radial** | Círculo alrededor de la carátula |
| **Partículas** | Partículas que reaccionan a los graves |
| **Osciloscopio** | Línea suave tipo onda sinusoidal |

### Rendimiento

- `CustomPainter` + `RepaintBoundary` para aislar repintados.
- Reutilizar objetos `Paint` y `Path`.
- Pausar con app en segundo plano o pantalla apagada.
- Enviar solo 32 valores FFT desde Kotlin (no el array completo).

## Ecualizador

- Bandas dinámicas (obtenidas de Android, típicamente 5-10).
- Rango en milibelios (mB), convertido a dB en la UI.
- Presets: Bajos, Rock, Pop, Jazz, Clásica, Personalizado.
- Bass Boost y Virtualizer con toggles y sliders.

## Sleep Timer

- Modos: 15, 30, 45, 60 minutos.
- Cuenta regresiva en tiempo real.
- Detiene la reproducción al terminar.

## Riesgos conocidos

| Riesgo | Mitigación |
|--------|------------|
| `on_audio_query` sin mantenimiento | Aislado detrás de `SongRepository`; se puede reemplazar sin tocar dominio/UI. |
| Fabricantes matan servicios en segundo plano | Guía de ajustes de batería en la app (futuro). |
| Permiso micrófono genera desconfianza | Diálogo explicativo claro antes de solicitar. |
| Rendimiento en gama baja | Modo calidad ajustable (futuro), perfilado con DevTools. |

## Pendientes (Sprint 6-7)

- Gapless/crossfade en `just_audio`.
- Persistencia de última posición (tabla `PlayerHistory` ya definida).
- Tema AMOLED confirmado (ya oscuro por defecto).
- Widgets de inicio (futuro).
- Letras `.lrc` (futuro).
- iOS (fase posterior, usar `AVAudioEngine`).

## Comandos de desarrollo

```bash
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
flutter test
flutter run
flutter pub run flutter_launcher_icons
flutter pub run flutter_native_splash:create
```
