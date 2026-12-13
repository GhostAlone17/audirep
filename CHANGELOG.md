# Changelog — Audi Rep

## [0.1.0] - Sprint 0-6 (Prototipo completo)

### Sprint 0: Fundamentos
- Estructura de carpetas (core, data, domain, features)
- Tema Material 3 oscuro por defecto (AMOLED friendly)
- Entidad `Song` de dominio
- Interfaz `SongRepository`
- Controlador `PlayerController` con cola y modos
- Estilo `BarsStyle` para visualizador
- Puente Kotlin `AudioPlugin` con `MethodChannel` + `EventChannel`
- `MainActivity.kt` que registra el puente
- `AndroidManifest.xml` con permisos y servicio `audio_service`

### Sprint 1: Escaneo y biblioteca
- Base de datos Drift (SQLite) con tabla `AudioTracks`
- DAO `SongDao` con batch insert y búsqueda
- `OnAudioQuerySongRepository` aislado detrás de `SongRepository`
- Escaneo incremental (compara `size` y `dateModified`)
- Servicio `AudioScannerService` como orquestador
- Providers de Riverpod para biblioteca
- Pantalla de biblioteca con datos reales
- Carátulas reales con `query_artwork_plugin` y caché en disco
- Widget `AlbumArtWidget` con fallback a ícono

### Sprint 2: Reproducción
- `AudioPlayerService` con `just_audio`
- Integración `audio_session` para obtener `androidAudioSessionId`
- `AudioServiceHandler` para `audio_service` (segundo plano, notificación)
- Cola de reproducción con siguiente/anterior
- Persistencia de última canción (tabla `PlayerHistory` definida)

### Sprint 3: Ecualizador
- `EqualizerScreen` con sliders por banda
- Bass Boost con toggle y slider de fuerza
- Virtualizer (audio espacial) con toggle
- Presets: Bajos, Rock, Pop, Jazz, Clásica, Personalizado
- Integración con puente Kotlin (`AudioNativeBridge`)

### Sprint 4-5: Visualizador
- Pantalla a pantalla completa con `CustomPainter`
- 4 estilos implementados:
  - Barras (espectro clásico)
  - Radial (círculo alrededor de la carátula)
  - Partículas (reaccionan a los graves)
  - Osciloscopio (línea suave)
- Selector de estilo con `DropdownButton`
- Datos FFT reales desde Kotlin vía `EventChannel`
- Controles de reproducción integrados

### Sprint 6: Pulido
- Sleep Timer (15/30/45/60 minutos) con cuenta regresiva
- Pantalla de ajustes con tema oscuro/claro e información
- Permisos en tiempo de ejecución con diálogos explicativos
- Configuración de íconos (`flutter_launcher_icons`)
- Configuración de splash (`flutter_native_splash`)
- Script de instalación `install.bat`
- Pruebas unitarias para entidades, controlador, estilos y sleep timer
- Documentación completa (`README.md`, `DECISIONES.md`)

### Dependencias instaladas
- `just_audio`, `audio_service`, `audio_session`
- `on_audio_query`, `query_artwork_plugin`
- `drift`, `sqlite3_flutter_libs`, `path_provider`, `path`
- `cached_network_image`, `flutter_cache_manager`
- `permission_handler`, `wakelock_plus`
- `flutter_riverpod`, `uuid`, `intl`, `share_plus`
- `flutter_launcher_icons`, `flutter_native_splash` (dev)

## [Próximos pasos - Sprint 7: Lanzamiento]

- Gapless/crossfade en `just_audio`
- Persistencia de última posición en tiempo real
- Widgets de inicio (Android home screen)
- Letras sincronizadas `.lrc`
- Más estilos con shaders (FragmentShader)
- Soporte iOS (`AVAudioEngine`)
- Publicación en Play Store (íconos, capturas, política de privacidad)
