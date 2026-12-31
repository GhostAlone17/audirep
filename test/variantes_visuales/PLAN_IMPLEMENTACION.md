# Plan de implementación — Ajustes A · Ecualizador A · Ondas (11 estilos)

Plan para pasar los bocetos elegidos a código Flutter. **No se toca `lib/` hasta que se dé el visto bueno.**

> **Estado (2026-12-19): IMPLEMENTADO.** Las 5 fases están ejecutadas:
> Fase 1 (11 estilos + registro + tests), Fase 2 (selector agrupado), Fase 3
> (Ajustes Variante A), Fase 4 (Ecualizador Variante A con fader propio) y
> Fase 5–6 (verificación + `test/screens_redesign_test.dart`).
> Validación: `flutter analyze` 0 errores / 0 warnings; `flutter test` en verde.
>
> **Actualización (2026-12-20):** «VU clásico» y «Tablero clásico» conviven como
> **dos variantes**: el VU original con 2 agujas (L/R) y una petición posterior
> con **clúster de tablero de 4 medidores** (L/R + graves/agudos, escala de
> 240° con zona roja) — propuesta HTML en `ondas/vu_auto.html`. Total: 18 estilos.

Elegido por el usuario:
- **Ajustes**: Variante A «Secciones por contexto» con las ediciones de descompactación.
- **Ecualizador**: Variante A «Estudio».
- **Ondas**: las 5 de descanso + las 6 clásicas nuevas (17 estilos en total) + selector agrupado.

---

## 0. Estado de partida (lo que hay hoy)

| Pieza | Archivo | Estado |
|---|---|---|
| Ajustes | `lib/features/settings/settings_screen.dart` (651 l.) | 4 secciones; `_WaveSettings` junta ondas + orientación; `_SleepTimerTile` al final de Reproducción; `_PalettePicker` rejilla 3×4 |
| Ecualizador | `lib/features/equalizer/equalizer_screen.dart` (272 l.) | Curva de 90 px + `_Band` con `Slider` rotado (`RotatedBox`), preajustes en `Wrap`, `Restablecer` a ancho completo |
| Estilos | `lib/features/visualizer/styles/*.dart` (6) | `VisualizerStyle.paint(canvas, size, data)` con 32 valores 0..1; plantillas: `bars_style.dart`, `tunnel_style.dart` (con `Stopwatch` propio) |
| Registro | `lib/features/visualizer/visualizer_settings.dart` | `visualizerStyleNames` (lista) + `visualizerStyleIcons` (mapa) |
| Mapa de estilos | `lib/features/visualizer/visualizer_screen.dart` L52-62 | `late final Map<String, VisualizerStyle> _styles` (se crea una vez, lección §3.2) |
| Selector | `lib/features/visualizer/wave_style_picker.dart` (107 l.) | Rejilla `Wrap` de tiles de 92 px + `showWaveStyleSheet` |
| Tests | `test/visualizer_settings_test.dart`, `test/visualizer_styles_test.dart` | Listas fijas de 6 estilos: **hay que ampliarlas** |
| Estado | Riverpod 2 `StateNotifierProvider`; persistencia JSON `AppPreferences`; sin go_router | claves `visualizer.style`, `visualizer.orientation`, sin cambios |

---

## 1. Fase 0 — Preparación

1. Rama nueva (`ui-redesign` o directo en la rama actual, según prefieras).
2. Baseline: `flutter analyze` + `flutter test` en verde antes de empezar (para que cualquier regresión sea mía, no previa).
3. Regla transversal: **mismas opciones que hoy** — no se añade ni se quita ningún ajuste; solo se reorganiza y se añaden estilos de onda.

---

## 2. Fase 1 — 11 estilos nuevos (`lib/features/visualizer/styles/`)

### Reglas comunes (patrón de los estilos existentes)

- `class XStyle extends VisualizerStyle` con `String get name => 'Nombre exacto'` (el mismo que en `visualizerStyleNames`).
- Primera línea de `paint`: `if (data.isEmpty || size.isEmpty) return;` (test de datos vacíos).
- Datos ya normalizados 0..1 → `data[i].clamp(0.0, 1.0)`.
- **Reloj propio** (`final Stopwatch _clock = Stopwatch()..start();`) en los estilos con animación temporal; el Ticker de `LiveVisualizer` se detiene en pausa/reposo, así que al pausar el repaint cesa y la animación queda quieta (comportamiento deseado, igual que Tunnel/Liquid hoy).
- **Prohibido `ImageFilter.blur`** (lección §3.2); los brillos son un segundo trazo/círculo con alpha bajo.
- Colores de `AppTheme` (`primary`, `primaryLight`, `accent`) con `withValues(alpha:)`.
- Tamaños relativos (fracciones de `size`, `size.shortestSide`, `size.center`) para que sirvan en la zona de ondas del reproductor (40–160 px de alto), en horizontal y en pantalla completa.
- Los estilos se añaden **una sola vez** al mapa `_styles` (ya es `late final`).

### Tabla de estilos

| # | Archivo nuevo | Nombre | Icono (`visualizerStyleIcons`) | Qué pinta | Animación |
|---|---|---|---|---|---|
| 1 | `aurora_style.dart` | Aurora | `Icons.blur_on_rounded` | 5–7 cintas verticales ondulantes (senos desfasados) + estrellas tenues | `Stopwatch`: fase de ondulación; alpha de cintas sube con los graves |
| 2 | `tide_style.dart` | Marea | `Icons.waves_rounded` | 3 capas de olas rellenas (paths de seno) superpuestas con alphas distintos | `Stopwatch`: cada capa a su ritmo; amplitud = energía media |
| 3 | `fireflies_style.dart` | Luciérnagas | `Icons.scatter_plot_rounded` | ~18 puntos con posiciones fijas (semilla por índice) | `Stopwatch`: parpadeo por punto (fase individual); al pausar, quietos |
| 4 | `orb_style.dart` | Orbe | `Icons.brightness_1_rounded` | Esfera central (RadialGradient) + 2 anillos lentos | `Stopwatch`: respiración con graves + anillos que se desvanecen |
| 5 | `silk_style.dart` | Seda | `Icons.timeline_rounded` | Cinta continua (espectro con media móvil) en 2 trazos (uno ancho alpha .25, uno fino alpha .9) + destellos que recorren el trazo | `Stopwatch`: fase de los destellos |
| 6 | `blocks_style.dart` | Bloques retro | `Icons.dashboard_rounded` | Barras **cuantizadas** a 5 escalones (`(v*5).round()/5`) dibujadas como bloques cuadrados apilados con hueco | Sin reloj: el salto lo da la cuantización sobre el FFT a 20 Hz |
| 7 | `waveform_style.dart` | Onda clásica | `Icons.space_bar_rounded` | Barras simétricas redondeadas alrededor de la línea central (tipo SoundCloud) | Sin reloj: puro dato |
| 8 | `burst_style.dart` | Ráfagas | `Icons.flare_rounded` | 6 racimos × 4 barritas (se promedian los 32 bins en 6 grupos) con huecos, simétricas desde el centro | Sin reloj: puro dato |
| 9 | `peak_style.dart` | Picos | `Icons.trending_up_rounded` | Barras desde abajo + **capuchón** que marca el máximo y cae lento | `Stopwatch`: `peak = max(v, peak - dt·0.35)` (medidor de pico) |
| 10 | `mountain_style.dart` | Montaña | `Icons.terrain_rounded` | Silueta **rellena** (espectro suavizado → cubic, relleno con gradiente primary→transparente) + contorno `primaryLight` | `Stopwatch`: suavizado temporal exponencial (dt). En Flutter el «morf» lo aporta el propio espectro (el `d:path()` del mockup CSS no aplica) |
| 11 | `vu_style.dart` | VU clásico | `Icons.speed_rounded` | 2 medidores con arco, marcas y aguja (ángulo −52°..+47°) | `Stopwatch`: inercia de aguja; L y R = dos filtros de inercia distintos sobre la misma energía (el FFT no trae L/R) |

Iconos: todos son `Icons.*_rounded` estándar de Material; si alguno no existiera, `flutter analyze` lo señala al compilar el mapa (se sustituye en el acto).

> **Actualización posterior:** la fila 8 (`burst_style.dart` / Ráfagas) se
> sustituyó por `neon_spectrum_style.dart` / **Espectro neón** (bloques
> cuantizados con halo neón, petición posterior); `burst_style.dart` se
> eliminó y el icono pasó a `Icons.electric_bolt_rounded`.
>
> **Actualización v2 (2026-12-21):** `neon_spectrum_style.dart` / Espectro neón
> se eliminó también y el catálogo pasó a **24 estilos** con la familia
> `pulse_styles.dart` (Horizonte neón, Autopista, Cuerdas, Rejilla elástica,
> Altavoz, Hélice, Rayos — base común `Pulse`/`Spring` en `pulse.dart`),
> grupos renombrados a «Reactivas»/«Descanso» y `WaveStyleRow` en Ajustes.
> Iconos nuevos: `add_road`, `horizontal_rule`, `grid_4x4`, `speaker`,
> `all_inclusive`, `flash_on` (Horizonte neón hereda `electric_bolt`).
>
> **Actualización ritmo (2026-12-21):** `rhythm_processor.dart` añade
> detección de golpes por flujo espectral + reescalado de amplitud, aplicado
> con **alcance acotado**: dato procesado solo en los 9 estilos con
> `enhancedRhythm => true` (Horizonte neón, Autopista, Cuerdas, Rejilla
> elástica, Altavoz, Hélice, Rayos, VU clásico, Tablero clásico); el resto
> sigue con el dato crudo. `VisualizerStyle.onActivated()` +
> `Pulse.syncBeats()` sincronizan el contador al activar un estilo (evita
> el golpe fantasma al cambiar). Líquido, Montaña, Túnel, Aurora,
> Luciérnagas, Orbe, Seda y Marea ganan velocidad de animación y boost al
> ritmo sobre su propio dato. Tests: `rhythm_processor_test.dart`.
>
> **Actualización ritmo analizado (2026-12-21):** `BeatAnalyzer.kt` +
> `BeatDecoder.kt` analizan la canción completa fuera del hilo de UI (5
> bandas de flujo espectral, tríos ms/carril/fuerza) y `beat_chart.dart`
> sincroniza los golpes graves con la posición de reproducción
> (`RhythmProcessor.external`, fallback al detector en vivo). Nuevos estilos
> **Mástil neón** y **Órbita de notas** (`highway_notes_styles.dart`, base
> `HighwayNotesStyle` con `enhancedRhythm` y notas que llegan al botón con
> `lead = 1,3 s`); iconos `queue_music_rounded` y `donut_large_rounded`.
> Total: 26 estilos (Reactivas 21 / Descanso 5). Tests: `beat_chart_test.dart`.
>
> **Actualización fluidez (2026-12-21):** `BeatAnalyzer` añade `bands()`
> (espectro de 32 bandas a ~43 fps, dB relativos al P99) y `BeatDecoder`
> devuelve `{notes, bands, frameUs}`; `LiveVisualizer` alimenta el espectro
> desde el análisis (`bandsAt`, ≥45 ms o al golpe) con `BeatSync.now()`
> (+40 ms) y suavizado `precise`; FFT con cosenos/senos precalculados.
> Encabezado con estado vía `BeatSync.status`. Correcciones del parche:
> wake del ticker en modo analizado (R1), suavizado en vivo sin cambios
> (R2), sin `dart:typed_data` redundante (R3) y `status` en `clear()` (R4).

### Registro (3 puntos obligatorios)

1. **`visualizer_settings.dart`**: ampliar `visualizerStyleNames` a **17** en este orden → 6 actuales + 6 clásicas + 5 descanso (los de descanso al final, para que el grupo «Para descanso» sean los últimos 5). Añadir los 11 en `visualizerStyleIcons`.
   - Persistencia **sin cambios**: la clave `visualizer.style` guarda el nombre; `_load` valida con `contains(saved)`, así que los nombres nuevos son seguros y no hay migración.
2. **`visualizer_screen.dart` L52-62**: añadir las 11 clases al mapa `_styles` (se siguen creando una vez).
3. **Tests con listas fijas**:
   - `test/visualizer_settings_test.dart`: añadir los 11 imports y los 11 nombres a la lista del primer test.
   - `test/visualizer_styles_test.dart`: añadir los `expect(XStyle().name, '...')`, añadir los 11 al bucle de «pinta sin errores» y al de «datos vacíos».
   - Tests específicos nuevos (3): cuantización de Bloques retro (altura siempre múltiplo de 1/5), caída de capuchones de Picos (nunca sube solo), ángulos de VU dentro del rango.

---

## 3. Fase 2 — Selector agrupado (`wave_style_picker.dart`)

- Nuevo const en `visualizer_settings.dart`:
  ```dart
  const Map<String, List<String>> visualizerStyleGroups = {
    'Clásicos': [ /* los 12 primeros */ ],
    'Para descanso': [ /* los 5 de descanso */ ],
  };
  ```
- `WaveStylePicker` pasa de un `Wrap` plano a una `Column` de grupos: por cada grupo, cabecera (texto 13 px `w600` `textSecondary` + divisor) y su `Wrap` de tiles (mismo tile de 92 px de hoy, con `textAlign: TextAlign.center` — corrección pedida para «Túnel de pulsos»).
- Tiles del grupo «Para descanso»: badge de luna en la esquina (como el `.mb` del mockup) con `Stack` + `Icons.nightlight_round` pequeño.
- `showWaveStyleSheet`: con 17 tiles la hoja crece → añadir `ConstrainedBox(maxHeight: MediaQuery.height * 0.85)` + `SingleChildScrollView` (mismo patrón que la hoja del temporizador de sueño). **Importante para fullscreen**: la hoja no debe tapar la pantalla entera.
- El mismo componente se usa desde los 3 puntos de entrada (barra de opciones «Ondas», cabecera de fullscreen y Ajustes), sin duplicar código.

---

## 4. Fase 3 — Ajustes, Variante A (`settings_screen.dart`)

Reorganización; **ninguna opción nueva ni perdida** (mismos providers: `themeModeProvider`, `paletteProvider`, `orientationLockProvider`, `sleepTimerProvider`).

### Estructura final (orden del mockup)

```
Header (back + "Ajustes")
├─ Apariencia
│   └─ Tarjeta 1
│       ├─ "Modo" + subtítulo → segmentado ANCHO COMPLETO (3 tercios iguales,
│       │   icono 16 + etiqueta centrada: Claro / Oscuro / Sistema)
│       ├─ Divisor
│       └─ Fila "Color" + valor "Azul" a la derecha
│           → franja horizontal deslizable (12 círculos de 40 px, check en el
│             elegido) + subtítulo "12 paletas · desliza para ver todas"
├─ Reproducción
│   └─ Tarjeta 2 → solo PlaybackSettingsSection (4 interruptores + duración
│       de crossfade) — sin el temporizador
├─ Visualizador
│   ├─ Tarjeta 3: "Estilo de ondas" + subtítulo → WaveStylePicker (3 columnas)
│   └─ Tarjeta 4: "Pantalla completa" + subtítulo "Se aplica al entrar en
│       pantalla completa" → segmentado 3 tercios (Automático / Vertical / Horizontal)
├─ Temporizador de sueño
│   └─ Tarjeta 5
│       ├─ Tile estado: icono timer (accent) + título/subtítulo dinámico
│       │   (activo: "Temporizador activo" / "La música se detendrá en 30 min"
│       │    + chip "30 min"; apagado: "Temporizador de sueño" / "Apagado")
│       └─ Tile "Cambiar duración" + subtítulo "5, 10, 15, 20, 30, 45, 60 o
│           90 min" + chevron → showSleepTimerSheet (ya existente)
└─ Acerca de (sin cambios)
```

### Widgets nuevos / modificados (privados, en el mismo archivo)

| Widget | Detalle |
|---|---|
| `_WideSegment<T>` | Segmentado de ancho completo: `Container` con borde exterior 1.5 `cardDarkHover`, radio 14, `clipBehavior: antiAlias`, `Row` de `Expanded`; celda seleccionada con `AppTheme.primary` y texto blanco (mismo lenguaje que `ChoiceButton`, pero agrupado como en el mockup). Se reutiliza para Modo y para Pantalla completa |
| `_CardHeader(title, subtitle)` | Título 15 `w600` + subtítulo 13 `textSecondary` con padding 16 (los dos títulos alineados en el mismo eje, como se corrigió en el mockup) |
| `_PaletteStrip` | Reemplaza al rejilla actual: fila de título/valor + `SizedBox(height: ~60)` con `SingleChildScrollView(horizontal)` de círculos 40 px (gradiente primary→accent, borde blanco 3 px si está elegido, check). Baja la sección Apariencia ~230 px |
| `_SleepTimerStatusTile` + tile de duración | Ver estructura arriba; reemplazan a `_SleepTimerTile` |
| `_WaveSettings` | Se elimina (se parte en las tarjetas 3 y 4) |

### Detalles de fidelidad

- Tiles de «Estilo de ondas» en **rejilla de 3 columnas simétricas** (el mockup usa `GridView.count(crossAxisCount: 3, shrinkWrap, physics: NeverScrollableScrollPhysics)` con `crossAxisSpacing/mainAxisSpacing = 12` — reparte el ancho exacto y queda simétrico siempre).
- Padding interior de tarjetas 16 px (ya lo es); divisores `indent: 16` entre bloques y `indent: 56` tras tiles con icono 40 px (ya lo es).
- Textos centrados en los tiles del selector (corrección pedida).

---

## 5. Fase 4 — Ecualizador, Variante A «Estudio» (`equalizer_screen.dart`)

`equalizer_provider.dart` **no se toca** (estado, `eqPresets`, `eqFrequencies`, debounce, puente nativo: intactos).

### Estructura final

```
AppBar (título + switch de encendido — se mantiene, igual que el mockup)
├─ Tarjeta grande (padding 16/14)
│   ├─ Curva (CustomPaint ~110 px) con:
│   │   • 3 líneas guía: +12 (alpha .07), 0 dB (punteada, alpha .14), −12
│   │   • relleno bajo la curva con LinearGradient accent .35 → 0
│   │   • curva stroke 3 px accent (gris si está apagado, como hoy)
│   │   • punto por banda (r 4.5, relleno accent, borde cardDark 2 px)
│   │   • labels "+12 / 0 dB / −12" a la izquierda (Stack + Positioned o TextPainter)
│   ├─ Divisor
│   ├─ 5 faders verticales (uno por banda):
│   │   • valor dB ENCIMA (accent si ≠ 0, textSecondary si 0 — «valores no
│   │     nulos resaltados»), Hz debajo ("60 Hz", "3.6 kHz", "14 kHz")
│   │   • trazo fino con marca central de 0 dB y thumb pequeño (sin RotatedBox:
│   │     fader propio con GestureDetector vertical, pasos de 1 dB)
│   ├─ Divisor
│   └─ "PREAJUSTES" (13 px secondary) + fila deslizable horizontal de chips
│       (ChoiceButton actual, dentro de SingleChildScrollView horizontal en vez
│       de Wrap; 15 chips, se deslizan)
├─ Tarjeta 2: Refuerzo de graves + Sonido envolvente (el _Strength actual;
│   porcentaje resaltado en accent cuando ≠ 0)
├─ Nota al pie (sin cambios)
└─ "Restablecer" → botón compacto alineado a la derecha
    (Row mainAxisAlignment.end, OutlinedButton con padding horizontal 14,
    mínimo 40 px de alto)
```

### Fader vertical (decisión de riesgo)

Dos vías:
- **(a) Fader propio** (`_VerticalFader`: `LayoutBuilder` + `GestureDetector.onVerticalDragUpdate` mapeando `dy → dB`, `Semantics(slider:)`, thumb y trazo dibujados a mano) → **fidelidad total al mockup**.
- **(b) Mantener `Slider` + `RotatedBox`** (hoy) → menos riesgo, pero se ve igual que ahora.

Recomendación: **(a)**, con (b) como plan B si el arrastre resulta incómodo en pruebas.

### Comportamiento con el ecualizador apagado

Igual que hoy: faders deshabilitados (`onChanged: null`), curva en gris, chips deshabilitados (Opacidad 0.45 de `ChoiceButton` ya lo hace).

---

## 6. Fase 5 — Reproductor y pantalla completa (verificación)

El reproductor **es** `visualizer_screen.dart` (no hay ruta aparte; `_fullscreen` es un flag). Cosas que mirar tras los cambios:

| Punto | Por qué | Qué comprobar |
|---|---|---|
| Zona de ondas normal | `waveHeight = (maxHeight*0.3).clamp(40, 160)` | Los 17 estilos se leen bien a **40 px de alto** (VU y Montaña, que son «piezas», deben escalar con fracciones, no con px fijos) |
| Horizontal (`wide`) | El visualizer va en `Row` junto a la carátula | Estilos centrados (VU, Orbe, Luciérnagas, Radial) usan `shortestSide`; los lineales usan todo el ancho |
| Fullscreen vertical/horizontal | `_buildStage` con distinto padding | Mismo pintado; la carátula desenfocada va detrás → estilos con relleno (Montaña, Marea) deben verse con contraste sobre el velo |
| Hoja «Ondas» en fullscreen | Se abre desde el botón de la cabecera | Con 17 tiles + grupos y `maxHeight 0.85`, sin tapar los controles; se cierra al elegir (`onSelected` ya lo hace) |
| Pausa/reposo | `LiveVisualizer` detiene su Ticker | Estilos con `Stopwatch` quedan quietos al pausar (deseado) y reanudan con un salto de tiempo pequeño (aceptable, igual que Tunnel hoy) |
| Cambio de estilo en vivo | `_styles[ref.watch(visualizerStyleProvider)]` | Ninguna clave nueva puede fallar: `visualizerStyleNames` y `_styles` deben llevar los mismos 17 nombres (el test de la Fase 1 lo garantiza) |
| Orientación | `ref.listen(orientationLockProvider)` en vivo | La segmentado de Ajustes escribe el mismo provider de siempre → sin cambios |

**No hay que tocar `visualizer_screen.dart` más allá de añadir los 11 estilos al mapa `_styles`.**

---

## 7. Fase 6 — Validación

1. `flutter analyze` → 0 avisos nuevos (incluye la existencia de los 11 iconos).
2. `flutter test` → verde, con los tests ampliados (Fase 1) y los 3 específicos nuevos.
3. Prueba manual (el orden):
   - Ajustes: cambiar modo, paleta (franja), ondas (grupos), orientación, temporizador (chip + hoja) → cerrar y reabrir para confirmar persistencia.
   - Reproductor: los 17 estilos en vertical; botón «Ondas» con grupos.
   - Fullscreen: cada estilo en vertical y horizontal; hoja de ondas; orientación en vivo.
   - Ecualizador: arrastrar cada fader, marcar valores ≠0 (resaltado), preajustes deslizables, Restablecer, apagar/encender.

---

## 8. Orden de ejecución

| # | Fase | Archivos | Riesgo |
|---|---|---|---|
| 1 | Fase 1 · 11 estilos + registro + tests | 11 nuevos + `visualizer_settings.dart` + `visualizer_screen.dart` + 2 tests | Bajo (aislado; nada de UI rota) |
| 2 | Fase 2 · Selector agrupado | `wave_style_picker.dart` | Bajo |
| 3 | Fase 3 · Ajustes A | `settings_screen.dart` | Medio (reorganización grande, misma funcionalidad) |
| 4 | Fase 4 · Ecualizador A | `equalizer_screen.dart` | Medio (fader propio) |
| 5 | Fases 5–6 · Verificación | — | — |

---

## 9. Decisiones (cerradas con el usuario)

1. **Ajustes +17 estilos**: la tarjeta «Estilo de ondas» muestra los **dos grupos completos** (Clásicos 12 + Para descanso 5, con sus cabeceras), mismo componente que la hoja del reproductor. ✅ *confirmado*
2. **Fader del ecualizador**: **propio** (`_VerticalFader` con GestureDetector, fidelidad al mockup). Plan B = `Slider` rotado si el arrastre falla en pruebas. ✅ *confirmado*
3. **Etiquetas de orientación**: pasar a **«Automático / Vertical / Horizontal»** en todo (el enum y su SnackBar del reproductor incluidos), para que coincidan con el mockup.
4. **Tile de temporizador**: título dinámico («Temporizador activo» con chip cuando está en marcha; «Temporizador de sueño · Apagado» cuando no) — evita el texto contradictorio de «Temporizador activo / Apagado».
5. **Sin cambios de datos**: claves de persistencia, providers, presets del ecualizador y opciones de la app idénticos a hoy.

---

## Actualización posterior (2026-12-21) — Sin esperas de «Analizando ritmo…»

Problema del usuario: cada canción muestra «Analizando ritmo…» 30-40 s al abrir
las Ondas, se repite al cambiar de canción y se pierde al reiniciar la app.

**Solución aplicada (3 piezas, sin guardar el espectro):**

1. **Persistir solo los golpes** → tabla nueva `BeatAnalyses` (esquema **v3**,
   `app_database.dart`), con `notes` (trios `[ms, carril, fuerza]` en int32
   comprimidos con gzip) y `version` del detector (`kBeatAnalysisVersion = 1`,
   si sube se reanaliza solo). Almacén: `lib/data/local/beat_analysis_store.dart`
   (`DriftBeatStore`, interfaz `BeatStore` en
   `lib/domain/entities/beat_analysis.dart`), cableado en `beatStoreProvider`.
   `BeatSync.follow` primero consulta el almacén y solo analiza si no hay nada.
   **Peso real: ~12 B/golpe comprimidos → 4-10 KB por canción ≈ 8-18 MB si
   algún día se analizan las 1.853**, y solo crece con lo que se reproduce
   (la cifra de «2-4 MB» que se comentó antes era optimista).
2. **Cancelar análisis obsoletos** → `BeatDecoder` lleva un contador de
   generación (`AtomicInteger`); cada `analyzeBeats` lo incrementa y el análisis
   en curso aborta en el siguiente bucle. Cambiar de canción ya no espera a que
   termine el anterior (el `beatWorker` sigue siendo de un solo hilo, pero lo
   que hay en cola sale en milisegundos).
3. **Precalentar al arrancar la reproducción** → `AudioPlayerService._preheatRhythm`
   llama a `BeatSync.follow` tras `play()`, **solo si el usuario ha abierto el
   visualizador alguna vez** (pref `visualizer.used`, que escribe
   `visualizer_screen.dart` en `initState`). Al abrir las Ondas, casi siempre
   dice «Ritmo sincronizado» al instante.

Con esto el espectro (barras/ondas) sale del FFT en vivo como ya hacía el
camino híbrido (`live_visualizer.dart`), y los golpes del análisis se usan
desde el primer segundo.

**Validación:** `flutter analyze --no-fatal-infos` → 100 issues (baseline
exacto) · `flutter test` → **153/153** (147 + 6 nuevos en
`test/beat_sync_test.dart`).

**Aviso para futuros cambios de esquema:** `dart run build_runner build`
falla hoy en este entorno porque `win32 6.4.0` (transitivo de
`package_info_plus`/`wakelock_plus`) usa sintaxis `.new(...)` que el
`analyzer 7.7.1` fijado por `drift_dev 2.28` no sabe serializar
(`Missing implementation of visitDotShorthandInvocation`). Solución temporal,
sin tocar dependencias:

```
dart run build_runner build --delete-conflicting-outputs --build-filter="lib/data/local/**"
```

El filtro hace que solo se analice la BD (sin llegar a `win32`) y regenera
`app_database.g.dart` y `song_dao.g.dart`. Arreglo definitivo = subir
`drift`/`drift_dev` a 2.36 (analyzer ≥13), pendiente de probar en dispositivo.

### Medición instrumentada (2026-12-21) — datos reales antes de decidir la Fase 2

El «30-40 s por canción» **nunca se había medido**. Ahora cada análisis real
imprime una línea por consola — **también en release** (es la forma de medir en
el móvil con `adb logcat -s flutter`, sin necesidad de `flutter run`):

```
BeatTiming wall=32410ms wait=0 setup=140 decode=29800 feed=2300 finish=170 total=32410 audio=241000 notes=212 song=/storage/...
BeatTiming store=hit (golpes ya guardados, sin análisis) song=...
BeatTiming store=save 3ms (212 golpes) song=...
```

| Campo | Qué mide |
|---|---|
| `wall` | tiempo total visto por Dart (cola + ida/vuelta del canal) |
| `wait` | espera en la cola del `beatWorker` (debería ser ~0; cancelación al cambiar) |
| `setup` | abrir el archivo y configurar `MediaExtractor`/`MediaCodec` |
| `decode` | decodificar el archivo (bucle de entrada/salida, sin el analizador) |
| `feed` | `BeatAnalyzer.feed`: FFT + novedad por ventana |
| `finish` | `finish()` (detección de golpes) + `bands()` (espectro) |
| `total` | suma de fases dentro de Kotlin |
| `audio` | ms de audio procesado → **`audio ÷ total` = velocidad real** (≈7× → el cuello es el decodificador; ≈1× → es nuestro código) |
| `notes` | golpes detectados |
| `store=hit/save` | persistencia (debería ser ~ms) |

**Cómo leerlo:** `decode` grande → cuello del decodificador de Android (no
tocar); `feed` grande → es nuestro FFT/analizador (optimizable: mayor hop,
tablas); `wait` grande → la cola del hilo sigue frenando. Con estos números se
decide la Fase 2 (precarga transparente por lotes) y si compensa optimizar.

### Ajuste A/B «Detección en vivo» (2026-12-22) — comparar sin análisis

El usuario no nota diferencia visible entre 2.6.1 y 2.6.2 y prefiere la
detección en vivo «como otras ondas» (sin analizar ni guardar). Antes de
borrar el análisis se añade un interruptor para comparar A/B en el móvil:

- Preferencia nueva `visualizer.liveOnly` (`BeatSync.liveOnlyPrefKey`),
  consultada **en cada `follow`** (inyección `BeatSync.liveOnlyPref` en
  `audioPlayerServiceProvider`; sin inyección → los tests siguen igual).
- `BeatSync.follow` en modo solo vivo: `chart = null`, estado «En vivo» y
  `_givenUp` para no repetir en cada reconstrucción; **no toca la BD ni el
  analizador** (ni siquiera `store.load`).
- `_preheatRhythm` se salta si está activo (no hay nada que precalentar).
- Ajustes → Visualizador → **«Detección en vivo»** (`_LiveOnlyTile`): al
  conmutar escribe la preferencia, llama a `BeatSync.clear()` y vuelve a
  `follow` con la canción actual → el cambio surte efecto al momento, sin
  reiniciar la app (el visualizador reacciona en el siguiente tick: lee
  `BeatSync.chart` en cada frame).
- Con el ajuste activo la app queda como al principio: golpes desde
  `RhythmProcessor` (FFT en vivo con umbral adaptativo) y notas que nacen en
  el botón (sin las que llegan 1,3 s antes).

**Decisión pendiente:** con la sensación del usuario en el móvil se borra el
análisis (`BeatDecoder`/`BeatAnalyzer`, tabla `BeatAnalyses`,
precalentamiento) o se mantiene y se acaba la Fase 2.

**Validación:** `flutter analyze --no-fatal-infos` → 100 issues (baseline
exacto; en el Switch nuevo se usa `activeThumbColor`, que sustituye al
`activeColor` deprecado que ya contaba el baseline) · `flutter test` →
**155/155** (+2 en `test/beat_sync_test.dart`).

**Dirección de las notas en vivo (2026-12-22):** el usuario notó que en el
Mástil neón (y Órbita) las notas **subían** en vivo (nacían en el botón: el
diseño original, porque el futuro no se conoce) mientras que con análisis
**bajan** del horizonte (sentido Guitar Hero). Acordado «descenso rápido»:
en vivo la nota nace en el horizonte y baja en `life = 0.18 s` hasta la
línea de golpe, donde el destello (encendido al detectar el golpe, con
~0.05-0.1 s de latencia de captura) aún se ve. `views` en vivo pasó a
recorrido lineal (`1 - age/life`) con `incoming: true` (estela por detrás,
igual que en análisis); `life` bajó de 1.1/0.9 a 0.18 en los dos estilos.
Validación: 100 issues · **156/156** (+1 test «En vivo las notas bajan del
horizonte a la línea de golpe»).

---

## Actualización posterior (2026-12-22) — Fondo pixelado de la notificación (One UI)

Reporte del usuario con capturas: el **icono pequeño** de la notificación
sale nítido pero el **fondo de la tarjeta expandida** de One UI sale con
bloques de ~200 px (medido sobre la captura: `notif_art_zoom`), mientras el
reproductor en la app muestra la misma carátula nítida y otras apps (Spotify)
salen nítidas en el mismo teléfono.

**Diagnóstico (cadena revisada de punta a punta):**

1. `audio_handler._loadArt` escribe `notif_art_*.jpg` con la misma fuente
   nítida que el reproductor (`AlbumArtService.artwork(id, 1200)` →
   incrustada original o reducida a ≥1200 px; `normalize` solo recorta si
   supera 1500) → el archivo es correcto (lo confirma el icono pequeño
   nítido, que sale del bitmap de la sesión).
2. `audio_service` decodifica ese archivo **a tamaño completo**
   (`artCacheFile` → `loadArtBitmap` sin downscale; no usamos
   `androidArtDownscaleSize`) y lo mete en `ALBUM_ART`/`DISPLAY_ICON` +
   `setLargeIcon`. Ese canal está bien.
3. El problema: también publicábamos `artUri` = `file:///data/user/0/...`
   (privado). One UI pinta el **fondo** de la tarjeta desde el **`iconUri`
   de la descripción** con su propio pipeline de reescalado y, al no poder
   leer bien esa URI ajena, se queda con una copia de ~200 px. Spotify
   publica una URL `https://`, que One UI sí carga a tamaño completo. One UI
   **ignora el bitmap completo** mientras haya un `iconUri`.

**Fix1 (820eebb, 3 puntos):**

- `audio_handler._loadArt`: en vez de `artUri: Uri.file(...)`, publica
  `extras: {'artCacheFile': <ruta>}` (el mismo campo interno que
  audio_service usa para `file:`/`https:`) → la sesión conserva el bitmap
  nítido para icono grande/lock screen y la descripción **no lleva
  `iconUri`**, así que One UI usa el bitmap completo.
- `audio_handler.publish`: al cambiar solo la duración se conservan también
  los `extras` (antes solo se conservaba `artUri`).
- `widget_bridge._onMediaItem`: el widget de inicio leía la ruta de
  `item.artUri`; ahora la lee de `extras['artCacheFile']` (con fallback a
  un `artUri` file:// por si acaso).

**Resultado de fix1: NO resolvió el fondo** (probado en 2.6.4+15). Los
controles posteriores del usuario acotaron el problema:

- Colapsada en 2.6.4 → **nítida** (el bitmap completo sí llega a la
  sesión; el canal de `artCacheFile` está bien).
- Samsung Music con canción local → **nítida** (One UI sí sabe pintar
  nítido cuando la URI es cargable).
- Fondo expandido de AudiRep → **sigue pixelado** (~200 px).

**Investigación pública (¿otros reproductores lo evitan?):** sí, hay
documentado el mismo síntoma y el mismo patrón de solución:

- `PixelPlayerHQ/PixelPlayer` **#344 / #1660 / #2177**: «Album art looks
  blurry/pixelated in notification» en One UI 7/8 (Galaxy A07), cerrados
  como *not planned*; la misma app se ve **nítida en un Galaxy A55** con
  la misma versión (el fallback de One UI depende del dispositivo). La
  causa de ellos era publicar arte en baja resolución —nosotros no: 1200
  px—, pero confirma el síntoma y el comportamiento de One UI.
- `ryanheise/audio_service` **#641**: arte borroso por
  `artDownscaleSize` (nosotros no lo usamos; verificado:
  `loadArtBitmap` decodifica a tamaño completo).
- `Sympla/PlayerIssue` **#140**: One UI reescala el `largeIcon` por su
  cuenta.
- Patrón de los que salen **nítidos**: publican un `iconUri` cargable por
  el sistema — Spotify `https://`, Samsung Music / RetroMusic / Oto Music
  `content://media/...` (MediaStore) —. Con `file://` privado (fix0) o sin
  `artUri` (fix1) One UI no puede cargarlo y cae a su copia en baja
  resolución para el **fondo** (el bitmap de la sesión solo lo usa para el
  icono pequeño).

**Fix2 (plan B, implementado):** `artUri` vuelve, pero como `content://`
de MediaStore:

- `AudioPlugin.kt`: métodos `publishArtwork` (copia el JPEG a
  `MediaStore Pictures/AudiRep` con `IS_PENDING` y devuelve su
  `content://`; reutiliza la fila por nombre = huella del contenido;
  Android ≥ 10, antes devuelve null) y `pruneArtwork` (borra solo las
  filas de `Pictures/AudiRep` cuyo nombre no esté en la lista viva).
- `audio_native_bridge.dart`: `publishArtwork` / `pruneArtwork` (con
  try/catch: si falla, se conserva el comportamiento sin `artUri`).
- `audio_handler._loadArt`: publica el `content://` como `artUri`
  (`Uri.parse`) **y** mantiene `extras['artCacheFile']` para el bitmap de
  la sesión (icono pequeño/lock screen sin cambios).
- `audio_handler._pruneArtCache`: ahora devuelve los nombres vivos para
  podar también las filas de MediaStore (null = no se borra nada).

**Validación:** `flutter analyze --no-fatal-infos` → 100 issues ·
`flutter test` → **156/156** · `:app:compileDebugKotlin` → OK.
Pendiente de prueba en el Samsung del usuario (build sin ordenar).

**Actualización posterior (2.6.5+16):** el usuario confirmó en su Samsung
que el **fix2 quedó perfecto** (fondo nítido al expandir la notificación).
Build 2.6.5+16 pedido y entregado (3 APKs, `AudiRep_Apk_Versions\2.6.5`).

**Últimas ediciones (2.6.5+16):**

- **Botón de corazón en la notificación:** `PlaybackState.controls` añade
  `MediaControl.custom` (`androidIcon: drawable/ic_stat_heart`, acción
  `toggleFavorite`). En Android 13+ One UI lo dibuja en los slots de
  acciones personalizadas de la tarjeta (el mismo mecanismo por el que ya
  muestra el botón de Stop, que en 13+ también es custom);
  `audio_handler.customAction('toggleFavorite')` toma la canción sonando
  (`mediaItem.value.id`) y alterna el favorito por el callback
  `toggleFavorite` que `audioPlayerServiceProvider` pasa en `attach()` →
  `LibraryNotifier.toggleFavorite` (misma ruta que el corazón del
  reproductor: la UI y la lista de favoritos se enteran al instante). En
  Android ≤12 no hay slot de acciones personalizadas en la notificación y
  el botón no aparece (limitación de audio_service, no afecta al Samsung
  del usuario).
- **Icono nuevo:** `android/app/src/main/res/drawable/ic_stat_heart.xml`
  (vector blanco 24dp estilo Material, protegido por el `keep.xml`
  existente).
- **Vista comprimida de la notificación:** descartada a petición del
  usuario. No es un diseño nuestro: es el estado colapsado que dibuja One
  UI sobre la misma notificación (Spotify/Samsung Music muestran exactamente
  lo mismo al primer despliegue); no existe interruptor para eliminarlo y
  dejar solo la vista ampliada.

**Validación:** `flutter analyze --no-fatal-infos` → 100 issues ✓ ·
`flutter test` → 156/156 ✓ · `:app:processDebugResources` → OK (el
drawable del corazón compila). **Sin build hasta que se ordene.**

**Actualización posterior (parche `audirep-favorito-y-detener.patch`):**
revisado, aplicado y validado — 100 issues ✓ → **158/158** ✓ (+2 tests) →
`processDebugResources` OK. Detalle:

- **Corazón con estado (feedback de interacción):** `audio_handler` recibe
  `isFavorite` (`favoriteIdsProvider`) y dibuja
  `drawable/ic_stat_heart_outline` cuando la canción **no** es favorita y
  `drawable/ic_stat_heart` cuando sí lo es, con etiqueta dinámica
  («Agregar/Quitar de favoritos»). `refreshControls()` vuelve a emitir
  `playbackState` (recalculando también `_lastPosition` para que el sistema
  no detecte un falso salto) y `audioPlayerServiceProvider` lo llama con
  `ref.listen(favoriteIdsProvider, ...)` → el icono cambia al instante
  venga de la notificación o de la app.
- **Detener ya no borra la sesión (bug «0:00 / 0:00»):** la causa era
  `stop()` (lo usan el botón de la notificación y el temporizador): borraba
  canción, posición y cola, y la pantalla del reproductor seguía mostrando
  la canción por `currentSong ?? widget.song` sin posición ni duración,
  mientras `resume()` salía de inmediato por `currentSong == null`. Ahora
  `AudioPlayerState` tiene `isStopped`; `stop()` solo marca la bandera,
  para el motor (`_playerInstance.stop()`) y cierra la notificación
  (`publish` → `_publishIdle`), **conservando canción, minuto y cola**.
  `resume()` recarga el archivo con `startAt: state.position` (retoma donde
  iba) y reanuda el visualizador si estaba en uso; `seek` en detenido solo
  mueve el punto de reanudación; los streams de posición/duración se
  ignoran mientras `isStopped` (lo que emita el motor al apagarse no pisa
  el estado); `setKeepPlaying` no recarga si está detenido.
- **`_saveQueue()` ya no pisa el punto:** guardaba siempre `ms: 0`, así que
  restaurar la sesión y cerrar sin reproducir perdía el minuto. Ahora
  guarda `state.position` si la cola sigue en la misma canción.
- **Widget de inicio:** al detener se muestra vacío (payload `{}` →
  `hasSong: false`); al tocarlo abre la app, porque sin el servicio de
  audio sus botones no responderían.

**Actualización posterior (parche `audirep-ondas-al-reanudar.patch`):**
revisado, aplicado y validado — 100 issues ✓ → **159/159** ✓ (+1 test).
Detalle:

- **Ondas congeladas al reanudar tras detener:** `LiveVisualizer` se
  suscribe **una sola vez** en `initState` a `visualizerStream` y
  `didUpdateWidget` no vuelve a suscribirse. Al detener,
  `stopVisualizer()` cancela la suscripción interna del bridge; al
  reanudar, `_startListening()` creaba **otro** `receiveBroadcastStream()`
  y los datos llegaban al objeto nuevo mientras la pantalla seguía
  escuchando el viejo → ondas congeladas. Ahora `_visualizerStream ??=`
  : el stream se crea **una sola vez** y se reutiliza (la suscripción
  interna se re-escucha al reanudar). Test nuevo
  `test/visualizer_stream_test.dart` (mockea `audi_rep/audio` y
  `audi_rep/visualizer`, verifica `identical` tras stop/start).

**Actualización posterior (parche `audirep-preferencias-seguras.patch`):**
revisado, aplicado y validado — 100 issues ✓ → **161/161** ✓ (+2 tests).
Detalle:

- **Bug: las preferencias se borraban solas.** Todo vive en un solo
  `preferences.json`; si quedaba a medio escribir (o fallaba una lectura
  al arrancar), `_load()` cacheaba `{}` y el siguiente `_set` reemplazaba
  **todo** el archivo con un solo dato. Ahora: escritura **atómica**
  (`.tmp` + `rename`, nunca queda a medias), **copia de respaldo**
  (`preferences.json.bak`, se lee si el principal está dañado), reintentos
  de lectura (3 intentos) y **nunca se sobrescribe sin haber leído lo
  anterior** (`_set` aborta si `_load()` devuelve null; los cambios de la
  sesión se acumulan en `_changes` y se volcarán en el siguiente guardado
  exitoso). Constructor con directorio inyectable para el test
  `test/app_preferences_test.dart`. Favoritos/playlists no aplican: ellos
  se guardan en la base de datos.

**Actualización posterior (parche `audirep-entrega-1-y-2.patch`):**
revisado, aplicado y validado — 100 issues ✓ → **167/167** ✓ (+6 tests,
2 tests existentes adaptados). Entregas 1 y 2:

- **Filtros de biblioteca (nueva sección «Biblioteca» en Ajustes):**
  ocultar audios cortos (10/15/20/30/60 s, «No» = desactivado; duración
  0 = desconocida no se oculta) y carpetas completas (hoja con switches
  por carpeta). No borra archivos; **favoritos y playlists no cambian**
  (favoritos leen `libraryProvider.favorites` y playlists van en la BD;
  solo `librarySongsProvider` pasa a filtrar: lista, búsqueda, álbumes,
  artistas, recientes y carpetas). La **selección** resuelve contra la
  lista sin filtros (`unfilteredSongsProvider`), así que activar un
  filtro no descartar lo seleccionado. Persiste en `AppPreferences`
  (con el fix de prefs seguras). Tests: `library_filters_test.dart`.
- **Contador de reproducciones:** cuenta cuando se escucha **≥ la mitad**
  de la canción (`PlayCounter`: pasos ≤ 2 s cuentan como escuchado,
  saltos de barra no, pausa no, repetir una vuelve a contar). Se alimenta
  del tick de posición **con guard `!state.isStopped`** (detener/cerrar
  no suma — coherente con el fix del 0:00) y avisa a
  `LibraryNotifier.incrementPlayCount` (persiste en la BD). Tests:
  `play_counter_test.dart`.
- **Ajustes de reproducción más limpios:** se quitan los toggles de
  Gapless, Crossfade y Normalización: `playbackConfigProvider` no lo
  consumía nadie (eran interruptores decorativos).
- **`trackNumber: t.playCount` eliminado** del escáner: mapeaba el
  contador de reproducciones como número de pista, así que el chip
  «Pista N» mostraba un dato falso; ahora no aparece (trackNumber = 0).
- Correcciones aplicadas durante la validación (3): `activeColor` →
  `activeThumbColor` en el nuevo `SwitchListTile` (deprecado: 101 → 100
  issues); el `ListTile` de «Carpetas» envuelto en
  `Material(type: transparency)` (Flutter lanza error por ListTile dentro
  del DecoratedBox con fondo de la tarjeta — rompía
  `screens_redesign_test`); y el test de selección ahora sobreescribe
  `unfilteredSongsProvider` (la selección ya no mira la lista filtrada).

**Actualización posterior (parche `audirep-nueva-ui.patch`):**
revisado, aplicado y validado — **96 issues** (ver abajo) · **167/167**
✓. Rediseño de UI:

- **Widgets nuevos reutilizables** en `lib/core/widgets/`: `DashedBox`
  (recuadro tocable con borde punteado para «agregar»), `IconRow` (icono
  en recuadro + título/subtítulo, como las filas de Ajustes) y
  `SegmentedControl<T>` (selector segmentado con `Semantics`, mismo
  aspecto que el de modo claro/oscuro).
- **Hoja «Ordenar por»:** los chips pasan a filas con icono, check de
  elegido y segmentado Ascendente/Descendente (antes era una flecha
  suelta). `sort_sheet_test` adaptado.
- **Playlists:** «Nueva playlist» ahora es un `DashedBox` con `IconRow`;
  el diálogo de crear/editar pasa a **pantalla completa**
  (`Dialog.fullscreen`) con carátula grande (elegir/quitar dentro del
  recuadro), nombre con capitalización de frases y botón **apagado
  mientras el nombre esté vacío** (`ValueListenableBuilder`).
- **Búsqueda:** panel con `SegmentedControl` (campo y duración; tocar el
  elegido lo quita), «Solo favoritos» como switch con `IconRow`, botón
  **«Limpiar filtros (N)»** con contador de filtros activos, y contador
  de resultados sobre la lista.
- **Filtros de biblioteca (Ajustes):** mismos controles nuevos
  (`IconRow` + segmentado); «Carpetas» pasa de `ListTile` a
  `InkWell + IconRow`.
- Correcciones mías durante la validación (2): `activeColor` →
  `activeThumbColor` en el switch de búsqueda (deprecado) y el
  `InkWell` de «Carpetas» envuelto en `Material(transparency)` (sin él
  el ripple se pinta bajo el fondo de la tarjeta; el propio parche
  envuelve en `Material` el resto de elementos interactivos).
- **Nueva base de analyze: 96 issues (antes 100).** El parche eliminó
  4 infos `prefer_const_constructors` netos del código que reemplazó
  (verificado con diff completo de la salida del analyzer: 0 errores,
  0 warnings, 96 infos — todos de la misma categoría que antes). La
  nueva línea base es **96**.

**Actualización posterior (parche
`audirep-playlists-caratula-conteo.patch`):** revisado, aplicado y
validado — **96 issues** ✓ (base mantenida) · **167/167** ✓. Sin
correcciones necesarias:

- **Carátula en el selector de playlist** (`playlist_picker_sheet`):
  cada fila muestra la carátula guardada (`playlistCoversProvider`,
  clave `'$id'` verificada contra `setCover`) con `Image.file` +
  `cacheWidth: 132` (44 px × 3) y fallback al icono si no hay o si el
  archivo falla; el contenedor lleva `clipBehavior: antiAlias` para el
  borde redondeado.
- **Recarga al agregar desde fuera («conteo»):** nuevo
  `playlistsRevisionProvider` (`StateProvider<int>`); el selector lo
  sube al agregar canciones o crear una playlist, y tanto la pantalla
  de playlists (`_loadPlaylists`) como el detalle (`_loadSongs`) lo
  escuchan con `ref.listen` en `build` → el conteo y las canciones se
  actualizan sin volver a entrar. El notifier se lee **antes** de los
  `await` (la hoja puede cerrarse en medio) — patrón correcto.

**Actualización posterior (parche `audirep-cola-y-color.patch`):**
revisado, aplicado y validado — **94 issues** (ver abajo) · **188/188**
✓ (+21 tests). Cola reordenable y color personalizado compacto:

- **Cola reordenable** (`queue_sheet`): la hoja pasa a
  `ReorderableListView` con encabezados «Cola actual» / «Sonando ahora» /
  «A continuación · N»; las pendientes se arrastran por las tres líneas
  (solo se mueve la copia que suena: ni biblioteca ni playlists) y
  tocar una salta sin reordenar. `PlayQueue` gana
  `playOrder`/`position`/`upcomingCount`/`moveUpcoming`/`jumpTo`/
  `restore`; `_saveQueue` ahora guarda el **orden en que suena** (con
  aleatorio y cambios a mano, ventana desplazada sobre `position`) y la
  restauración usa `restore` sin re-barajar — compatible con sesiones
  guardadas por versiones anteriores (mismo formato de ids).
- **Color personalizado:** `AppPalette.custom(rgb)` (id `custom:RRGGBB`)
  con `color_math.dart` puro (HSV/HSL + `deriveColors` con luminosidad
  acotada 0.32–0.70), primer círculo «Personalizado» en la tira que
  recuerda el último color (`theme.customLast`), y
  `CustomColorSection` debajo: barra de tono con throttle de 70 ms,
  caja intensidad/brillo desplegable («Más ajustes»), código hex con
  validación y «Restablecer» (vuelve a la paleta de al abrir Ajustes).
  Persistencia segura: un arrastre sin soltar se guarda en `dispose`
  vía `scheduleMicrotask` (sin `ref` colgado); arrastrar aplica al
  instante (`select(save: false)`) y solo se guarda al soltar.
- **Tests nuevos:** `color_math_test` (12, Dart puro) y
  `play_queue_test` (+9: mover pendientes, límites, `jumpTo`,
  `restore`, aleatorio on/off).
- **Correcciones mías durante la validación (2):**
  1. `Semantics(slider:)` de la barra de tono sin `increasedValue`/
     `decreasedValue`: con `onIncrease`/`onDecrease`, Flutter exige
     `value` + `increasedValue` (o ninguno) — revienta en runtime al
     bombar Ajustes y hacía fallar `screens_redesign_test` (3
     excepciones).
  2. `onReorder` de `ReorderableListView` deprecado en Flutter 3.44
     (info nueva `deprecated_member_use`) → migrado a `onReorderItem`,
     que ya entrega `newIndex` ajustado tras quitar la fila (se quitó
     el `newIndex--` manual; semántica equivalente verificada en el
     código del SDK).
- **Nueva base de analyze: 94 issues (antes 96).** El parche eliminó
  2 `prefer_const` netas de `queue_sheet` y añadió 1 info de deprecado
  (corregida en la migración): 96 → 95 → 94. Verificado por diff
  completo de la salida: 0 errores, 0 warnings, 94 infos — todos de
  las mismas categorías que antes.

**Actualización posterior (parche
`audirep-pantalla-completa-y-color.patch`):** revisado, aplicado y
validado — **94 issues** ✓ (base mantenida) · **189/189** ✓ (+1 test).
Sin correcciones necesarias:

- **Fondo del visualizador más barato:** se quita el `ImageFiltered`
  con blur σ32 que se aplicaba **en cada fotograma** a pantalla
  completa; ahora `AlbumArtWidget` gana `decodeWidth` (decodifica la
  carátula a 32 px y la estira con `FilterQuality.medium` — el mismo
  efecto borroso sin coste de GPU). También se añade `cacheWidth` a la
  carátula personalizada (`decodeWidth ?? _pixels`), que decodifica el
  archivo al tamaño de la miniatura en vez de a resolución completa.
- **Corazón en pantalla completa:** `_FavoriteControl` en la barra
  superior (junto a estilo de ondas / rotación / bloqueo), con el
  mismo patrón de `_SongActions` (`favoriteIdsProvider.select` +
  `toggleFavorite` + `HapticFeedback.lightImpact`), icono relleno
  rojo si es favorito, y `onUsed` reinicia la cuenta de ocultar
  controles. `_ControlButton` gana `iconColor` (se respeta el color
  propio del icono antes que el estado activo/deshabilitado).
- **Fix del «bloque negro interminable»:** la fila hex + Restablecer
  de `CustomColorSection` usaba `crossAxisAlignment.stretch` dentro de
  una lista de altura libre → exigía altura infinita al desplegar
  «Más ajustes». Sin `stretch` (el botón mantiene su alto por
  `minimumSize`). Por eso nunca lo vio `screens_redesign_test`: la fila
  solo se construye desplegada.
- **Test nuevo** `custom_color_section_test`: despliega «Más ajustes»
  dentro de una lista, comprueba que no lanza excepción, que aparece
  «Restablecer» y que la sección queda por debajo de 600 px.

**Actualización posterior (parche `audirep-formato-y-tono.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (base mantenida, diff
completo: 0 infos nuevos) · **192/192** ✓ (+3 tests). Sin
correcciones necesarias. Formato y tono de llamada:

- **Formato en el detalle de canción:** `fileExtension()` (nuevo en
  `core/files/ringtone.dart`) muestra el formato («MP3», «M4A»…) como
  chip de metadatos y como fila «Formato» en los detalles.
- **Tono de llamada:**
  - **Nativo (Kotlin):** `RingtoneActions.kt` (nuevo) expone el canal
    `audi_rep/ringtone` con `preview`/`stopPreview`/`setRingtone`.
    Recorta con `MediaExtractor`: MP3 y AAC se copian trama a trama
    (sin recomprimir, recorriendo desde el inicio por precisión en
    tasa variable); el resto se decodifica a WAV 16 bits (con manejo
    de PCM float). Publica en `MediaStore` (`Ringtones/AudiRep/`,
    `IS_PENDING` en Android 10+; archivo directo antes) y lo pone como
    tono por defecto con `WRITE_SETTINGS` (permiso especial que el
    usuario concede en Ajustes del sistema; manejado con
    `needs_permission` + `ACTION_MANAGE_WRITE_SETTINGS`).
  - **Dart:** `RingtoneService` (canal con `MissingPluginException`
    tolerado en pruebas), `fitRingtoneRange` (tramo siempre dentro de
    la canción: 5–40 s) y `RingtoneSheet`: sliders de inicio y
    duración con ±1 s, vista previa (pausa el reproductor, se detiene
    al cambiar el tramo o al salir de la hoja) y «Usar como tono» con
    mensajes de resultado.
  - **Detalle de canción:** opción «Usar como tono de llamada» tras
    «Elegir carátula».
  - **Escaneo:** el scanner excluye `/Ringtones/AudiRep/` para que los
    recortes no aparezcan como canciones duplicadas.
- **Verificaciones previas:** `xmlns:tools` en el manifest (sin él el
  build de Android falla), `permission_handler` en pubspec,
  `WRITE_EXTERNAL_STORAGE` ya presente para Android ≤ 9 (donde pide
  `Permission.storage`), `getSdkInt`, `AppTheme.accent`, `pause()` y
  firma de `Song` coincidente con el test; `Slider.activeColor` no
  está deprecado; ningún test existente monta `SongDetailSheet`.
- **Tests nuevos** `ringtone_test`: 3 (límites de `fitRingtoneRange`,
  `fileExtension` y la hoja moviendo el inicio).

**Actualización posterior (parche `audirep-aviso-tono.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (base mantenida, diff
completo: 0 infos nuevos) · **198/198** ✓ (+6 tests). Sin
correcciones necesarias. Aviso a pantalla completa en la hoja del
tono:

- **Máquina de estados** `RingtoneStage` (form/saving/done/
  permission/storage/failed) con sus textos en puro Dart
  (`ringtone_notice.dart`): `clock`/`rangeLabel` extraídos (sin
  colisiones — verificado en todo `lib/`) y `ringtoneNotice()` que
  devuelve el aviso de cada etapa (`null` en `form`).
- **La hoja pasa a dos vistas** con `AnimatedSwitcher` (clave por
  etapa): el formulario o la pantalla de aviso con círculo grande —
  spinner en «Poniendo tu tono…», check verde en «¡Listo!», aviso
  ámbar para permisos y rojo para fallo — con botón principal
  (Continuar/Intentar de nuevo/Terminar) y secundario (Ahora no/
  Elegir otro tramo/Volver al formulario con el mismo tramo).
- **Detalles de flujo:** `PopScope(canPop: !_saving)` impide cerrar
  mientras guarda (se perdería el aviso); mínimo 700 ms en «guardando»
  para que no parpadee si todo sale rápido; háptico medio al tener
  éxito; los sliders del formulario ya no se deshabilitan (las vistas
  no conviven); el aviso sale anunciado al lector de pantalla
  (`Semantics(liveRegion)`); respeta «reducir animaciones»
  (`disableAnimationsOf` → duración cero en el salto del círculo).
- **Tests nuevos** `ringtone_notice_test`: 6 (reloj, rango, formulario
  sin aviso, guardando sin botones, listo con tramo/duración, y
  permisos/fallo con salida).

**Actualización posterior (parche `audirep-widgets.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (base mantenida, diff
completo: 0 infos nuevos) · **199/199** ✓ (+1 test). **Una corrección
propia** (ver abajo). Widgets de pantalla de inicio rediseñados:

- **Tres diseños según tamaño:** el widget principal («AudiRep ·
  Reproductor») elige entre **compacto 4×1** (`widget_compact.xml`),
  **reproductor 4×2** (`widget_player.xml`, con «A continuación» y
  hasta 3 filas) o **reproductor con cola** según el alto disponible
  (`onAppWidgetOptionsChanged` reevalúa al redimensionar); widget
  nuevo **«AudiRep · Ondas»** 4×2 (`widget_waves.xml`) con barras de
  ondas dibujadas por código, cronómetro y duración.
- **Nativo:** `WidgetUi.kt` (nuevo) extrae las piezas comunes (fondo,
  carátula con esquinas redondeadas, textos, botones, tiempos con
  `Chronometer` que avanza solo, progreso y ondas como `Bitmap`);
  `WidgetColors` lee `widget.color.*` para que el widget combine con
  el tema; se eliminan los drawables antiguos (`wg_bg`, `wg_art_bg`,
  `wg_btn_play`, `wg_progress`) y los layouts `widget_w1`/`widget_w3`.
- **Aleatorio y favorito desde el widget:** `WidgetActionReceiver`
  (nuevo) se conecta con `MediaBrowserCompat` a `audio_service` y
  envía `toggleShuffle`/`toggleFavorite` como `customAction`
  (`goAsync()` con tope de 5 s); dependencia `androidx.media:media:1.7.0`
  (misma versión que audio_service).
- **Lado Dart:** `WidgetBridge` gana claves `widget.song.shuffle`,
  `widget.song.favorite`, `widget.song.artId` (evita mostrar la
  carátula de otra canción), `widget.song.positionAt` (el nativo
  estima la posición mientras no llega redibujado) y `widget.color.*`
  (6 colores del tema); envío encadenado (`_pending`) para que dos
  actualizaciones no mezclen canciones, firma de todo el payload
  (salvo posición) para no redibujar sin cambios, salto > 3 s detectado
  como scrub; `refresh()`/`scheduleRefresh()` re-dibujan al cambiar
  favorito o tema (`ref.listen` en el servicio); `customAction` del
  handler atiende `toggleShuffle`.
- **Mi corrección (1):** `WidgetUi.base()` asignaba click a `wg_art`
  en **todos** los layouts, pero `widget_waves.xml` no tiene carátula →
  `RemoteViews` lanzaría excepción al aplicar (el widget de ondas no
  se dibujaría). Movido el click de `wg_art` a
  `AudiRepWidgetProvider.draw()` (compacto y player sí la tienen).
- **Verificaciones previas:** cruce automatizado completo de recursos
  (0 `R.id`/`R.layout`/`R.drawable`/`@drawable`/`@string`/`@xml`
  rotos), claves `widget.*` idénticas entre Kotlin y Dart (6 colores a
  juego), `shuffle` en `AudioPlayerState`, `toggleShuffle` en el
  servicio, `paletteProvider`/`themeModeProvider`, miembros de
  `AppTheme`, `toARGB32` en el SDK y `wg_progress` como `ImageView`
  en los 4 layouts.
- **Test nuevo** `home_widgets_test`: payload con aleatorio,
  favorito y momento de posición.

**Actualización posterior (parche `audirep-widgets-ajustes.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (base mantenida, diff
completo: 0 infos nuevos) · **199/199** ✓ (sin tests nuevos).
**Una corrección propia** (ver abajo). Ajustes de widgets:

- **Widget «AudiRep · Con cola» (4×4), nuevo:** receiver
  `AudiRepQueueWidgetProvider` + `widget_queue.xml` + `audi_rep_queue_info.xml`;
  cabecera grande con carátula, transporte y «A continuación» con
  hasta 3 filas **con mini-carátula** (el JSON de cola ahora lleva
  `p` = ruta de imagen por canción). El reproductor 4×2 deja de
  mostrar la cola (ahora es un widget aparte).
- **Ondas animadas:** `widget_waves.xml` gana un `ViewFlipper` con 6
  cuadros (`wg_f0…wg_f5`, soportado por `RemoteViews`); mientras
  suena se alternan cada 220 ms (`waves(progress, colors, frame)`
  escala las barras con `sin()`), en pausa se muestra la barra fija.
  Gradiente vertical en las barras ya reproducidas.
- **Vista previa en el selector:** layouts estáticos
  `widget_preview_player/queue/waves` (+ drawables `wg_preview_*`)
  para que el selector muestre el widget con datos de mentira en vez
  del layout real.
- **Colores fijos en los layouts** (`android:tint` de fondo, botones
  y textos) para que el primer dibujado —antes de que Flutter envíe
  el tema— ya se vea bien; el tema sigue mandando después.
- **Carátulas fuera de MediaStore:** `audio_handler` deja de
  publicar la carátula en `MediaStore` (aparecía en la **galería**);
  se publica una sola vez `pruneArtwork([])` para borrar las
  anteriores y `artUri` pasa a `file://`. La notificación sigue
  con su bitmap (el fondo nítido de One UI v al `content://` —
  posible pérdida de nitidez del fondo, decidida en el parche).
- **Carátulas de widgets por canción:** nuevo `widget_art.dart`
  (`widgetArtPath`: carátula del usuario o incrustada de 200 px en
  la carpeta temporal, podada a 20); `WidgetBridge` ya no escucha
  `mediaItem` (`attachHandler` eliminado) sino que pide `artPath`
  por canción en cada envío y recalca `kArt`/`kQueue`; `reloadArt()`
  redibuja al cambiar una carátula personalizada
  (`ref.listen(customCoversProvider)`).
- **Redibujos:** intervalo de progreso de 15 s → 5 s (el nativo
  estima entre envíos); los 3 providers se redibujan en cada envío.
- **Mi corrección (1):** el parche quitaba el tap de la carátula
  (antes abría la app) y el comentario de `WidgetUi.base()` apuntaba
  a un llamante que ya no lo ponía; restaurado
  `setOnClickPendingIntent(wg_art)` en `AudiRepWidgetProvider` y
  `AudiRepQueueWidgetProvider` (los tres layouts con carátula la
  tienen; ondas y vacío no).
- **Verificaciones previas:** `buildPayload` devuelve `{}` sin
  canción (el `song!` de `sync` es seguro), `customCoversProvider`
  (`Map<String, String>`) ya importado, `AlbumArtService.instance.artwork(int, int)`,
  `pruneArtwork(List<String>)` admite `const []`, `p.` sigue usado
  en `audio_handler` (sin import huérfano), ningún test usa
  `attachHandler`/`kArtId`, y cruce completo de recursos (0 ids,
  layouts, drawables, strings o xml rotos).

**Actualización posterior (parche `audirep-widgets-cola.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (base mantenida, diff
completo: 0 infos nuevos) · **199/199** ✓ (sin tests nuevos).
**Dos correcciones propias** (ver abajo). Reescritura de widgets:

- **3 diseños en un solo archivo:** se borran
  `AudiRepWidgetProvider.kt`/`AudiRepQueueWidgetProvider.kt`/`AudiRepWavesWidgetProvider.kt`
  y nace `NowWidget.kt`: clase abstracta `NowWidget(list, split)` +
  3 receivers concretos — A «Reproductor» (sin cola), C «Todo en
  uno» (cola), D «Dos tarjetas» (fondo partido en dos bandas).
  Manifest: ondas → `AudiRepCardsWidgetProvider`
  (`@xml/audi_rep_cards_info`), cola → etiqueta «Todo en uno»,
  nuevo `<service .widget.QueueService BIND_REMOTEVIEWS>`.
- **Cola real deslizable:** `widget_now.xml` con `ListView` +
  `QueueService` (`RemoteViewsService`, factory `Rows` que infla
  `widget_row`); `setRemoteAdapter` + `setPendingIntentTemplate` y,
  al actualizar, `setScrollPosition(pos-1)` +
  `notifyAppWidgetViewDataChanged`. Cada fila rellena `index`
  (`setOnClickFillInIntent`) → acción `playAt` →
  `audio_handler._playAt` (`extras['index']`) →
  `service.playQueueAt(int)`. La fila actual se resalta en negrita
  con «▶».
- **Cola en Dart:** `WidgetBridge._list()` envía `widget.list`
  (JSON: número, título, artista, duración; ≤300 canciones
  alrededor de la actual), `widget.list.position` y
  `widget.list.header`; `audio_player_service` pasa
  `queue: service.queuePlayOrder` y `position: service.queuePosition`
  a `sync`.
- **Botón «+» (agregar a playlist):** `wg_add` usa
  `HomeWidgetLaunchIntent.getActivity(context, MainActivity,
  Uri.parse("audirep://playlist"))`; `library_screen` escucha
  `HomeWidget.widgetClicked` + `initiallyLaunchedFromHomeWidget()`
  → `showPlaylistPicker(context, song)` con la canción en
  reproducción (en Riverpod `ref.read(provider)` devuelve el
  estado, no el notifier — por eso `.currentSong` es válido).
- **Color por carátula:** `WidgetColors` extrae el tono dominante
  de `widget.song.art` (HSV en 24 bins ponderados por
  saturación×valor → fondo claro y textos oscuros; carátula en
  grises → fondo neutro; sin carátula → tema de la app).
- **Diseño nuevo:** cabecera fija de 124dp (carátula 84dp,
  título/artista centrados, fila fav/anterior/play/siguiente/+)
  + cola debajo. **El nuevo layout no lleva barra de progreso,
  cronómetro ni dado de aleatorio** (decisión del parche);
  `base()`/`extras()`/`times()`/`progressBar()`/`waves()` quedan
  sin llamadores (código muerto, inofensivo).
- **Mi corrección (1):** `num.clamp()` devuelve `num` en Dart →
  añadido `.toInt()` en `_list()` (`start` y `end`); sin ello,
  `_queue[i]` daba error de tipos.
- **Mi corrección (2):** restaurado
  `setOnClickPendingIntent(wg_art)` en `NowWidget.onUpdate` (mi
  corrección del parche anterior se perdía al reescribirse el
  archivo; el tap de la cabecera `wg_head` ya abría la app, pero
  la carátula queda explícita).
- **Verificaciones previas:** `playQueueAt(int)`,
  `queuePlayOrder`, `queuePosition` y `showPlaylistPicker(BuildContext, Song)`
  existen; `widgetClicked`/`initiallyLaunchedFromHomeWidget` en
  home_widget 0.11.0; `HomeWidgetLaunchIntent.getActivity(Context, Class, Uri?)`
  existe en el Kotlin del paquete; `RemoteViews.setScrollPosition`
  es API 11 (minSdk 21 ✓); `template()` con `FLAG_MUTABLE`
  (API 31+) y requestCode 20 sin colisión (los demás usan 4/5);
  imports nuevos sin duplicados; todos los `R.id` referenciados
  existen en `widget_now`/`widget_row`; los `initialLayout` de los
  3 `*_info.xml` apuntan a `widget_empty` (existe); claves
  `widget.*` de Kotlin ⊆ las de Dart; cruce de recursos 0 rotos.

**Actualización posterior (cola sin límite):**
eliminada la ventana de 300 canciones de `_list()` — el widget de
cola lista **toda** la cola, de donde venga la reproducción (carpeta,
playlist, sección…). Para que no pese con colas grandes:

- **Dart:** huella `Object.hashAll` de los ids decide si cambió la
  cola; el JSON solo se reconstruye si cambió, `widget.list` solo se
  reescribe en preferencias si cambió (confirmado tras el envío con
  `_sentList`), y la firma ya no incrusta el JSON completo (antes
  re-codificaba cientos de KB en cada tick). Posición y encabezado
  se envían siempre. El `.toInt()` del `clamp` desaparece con la
  ventana (ya no hay `clamp`).
- **Kotlin:** `Rows.onDataSetChanged` solo vuelve a parsear el JSON
  si cambió (antes lo re-parseaba en cada avance de 5 s);
  posición y colores se leen siempre.
  Validación: **94 issues** ✓ (diff completo: 0 infos nuevos) ·
  **199/199** ✓ → **sin build hasta que se ordene**.

**Actualización posterior (parche `audirep-botones-caratula.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (diff completo: 0
infos nuevos) · **199/199** ✓ (sin tests nuevos). Sin correcciones
propias.

- **Carátula nítida en la notificación (la observación que no debió
  pasar):** nuevo `ArtProvider.kt` (ContentProvider propio,
  authority `${applicationId}.art` = `com.example.audi_rep.art`,
  registrado en el Manifest); `audio_handler` vuelve a enviar
  `artUri` como `content://…/notif_art_<id>_<hash>.jpg` en vez de
  `file://` — One UI recupera el fondo nítido **sin** volver a
  publicar en MediaStore (la galería sigue limpia). El provider
  sirve solo lectura desde `cacheDir` con regex estricta
  (`notif_art_[A-Za-z0-9_-]+\.jpg`, modo `"r"`) — sin path
  traversal.
- **Verificado:** audio_service 0.18.19 carga `content://` con
  `getContentResolver().openFileDescriptor` (compatible con
  providers propios, no solo MediaStore); `getTemporaryDirectory()`
  = `getCacheDir()` (coincide con el directorio del provider);
  `_contentHash` en hex + id numérico → casan con la regex;
  `applicationId` sin suffix → authority exacta; import `p` ya
  presente para `p.basename`; ningún test usa `artUri`/`Uri.file`.
- **Botones grandes con efecto al pulsar:** `widget_now.xml` —
  cabecera 124→164dp, fila de botones separada de la columna de
  textos, botones 40→60dp (padding 13dp) con nuevo drawable
  `wg_press` (ripple con máscara de 18dp); `widget_row.xml` gana el
  mismo ripple en cada fila. Ripple = API 21+ (minSdk 21 ✓).
- **Ajustes del parche:** `wg_gap` visible solo en «Dos tarjetas»
  (`split`) — «Todo en uno» queda sin el separador de 6dp;
  `audi_rep_widget_info.xml` minHeight/minResizeHeight → 164dp (ya
  no se puede redimensionar a 4×1 — coherente con el header fijo;
  la vista compacta no existe desde el rediseño).
- **Nota:** si un `song.id` tuviera caracteres fuera de
  `[A-Za-z0-9_-]`, el provider rechazaría esa imagen (afectaría
  solo a la notificación, sin crashear); los ids de MediaStore son
  numéricos.

**Actualización posterior (parche `audirep-widgets-compactos.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (diff completo: 0
infos nuevos) · **199/199** ✓ (sin tests nuevos). Sin correcciones
propias; una decisión visual señalada abajo.

- **Cabecera compacta 164 → 100dp:** `wg_head` vuelve a estructura
  horizontal (arte 76dp + columna con título/artista y la fila de
  botones de 48dp con ripple; padding 14/8);
  `audi_rep_widget_info` minHeight/minResizeHeight 164 → 100dp
  (vuelve a poder redimensionar bajo, hasta ~4×1).
- **Prioridad a la cola:** `wg_gap` 6 → 4dp, padding del bloque de
  cola 8 → 6dp y filas de 48 → 46dp (más canciones visibles sin
  deslizar).
- **`wg_gap`:** ahora visible solo si `split && list` (coherente
  con A pasando a `split=true`, para que no muestre separador sin
  cola).
- **Señalado y resuelto (corrección propia):** el parche pasaba
  `AudiRepWidgetProvider` a `split = true`, lo que dejaba el widget
  «Reproductor» (sin cola) solo con la banda de 100dp pintada y el
  resto transparente (`wg_bg_bottom` está dentro de `wg_bottom`,
  oculto sin cola). Confirmado que el efecto **solo afectaba a ese
  diseño** → revertido a `split = false`: fondo completo otra vez;
  C y D intactos y `wg_gap` (`split && list`) sigue correcto para
  los tres.

**Actualización posterior (parche `audirep-widget-a-compacto.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (diff completo: 0
infos nuevos) · **199/199** ✓ (sin tests nuevos). Sin correcciones
propias.

- **Tarjeta compacta en Reproductor (A):** a petición explícita, el
  widget A vuelve a `split = true` (mismo cambio revertido en
  `809ea11`, ahora aceptado): con `list = false` solo se pinta
  `wg_bg_top` detrás de la cabecera de 100dp y `wg_bg` queda
  oculto, así que **el Reproductor se ve como una tarjeta flotante
  de 100dp sobre el fondo del escritorio** — a tamaño mínimo
  (100dp) se pinta entero; si se estira más, la parte inferior
  muestra el escritorio. «Todo en uno» y «Dos tarjetas» intactos.

**Actualización posterior (parche `audirep-widget-arranque.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (diff completo: 0
infos nuevos) · **199/199** ✓ (sin tests nuevos). Sin correcciones
propias.

- **Reproducir desde el widget con la app cerrada:**
  - `NowWidget.kt`: prev/play/sig → dejan de usar
    `WidgetUi.mediaButton` (KeyEvent al receiver de audio_service,
    que exige el servicio ya corriendo) y pasan a
    `WidgetActionReceiver.intent(...)` con `previous` /
    `playPause` / `next`. `WidgetUi.mediaButton` sigue vivo para
    el path de `WidgetUi.base` (otro widget) — sin import muerto.
  - `WidgetActionReceiver.kt`: en frío espera a que la sesión de
    audio_service tenga canción (metadata + PLAYING/PAUSED),
    reintentando cada 200 ms hasta 30 veces (6 s); entonces manda
    `play()/pause()/skipToPrevious()/skipToNext()` (acciones
    nativas de transporte, no `customAction`). Margen de 1,5 s
    para que el servicio pase a primer plano y red de seguridad
    del receptor subida de 5 s → 9 s (`goAsync` < 10 s). El
    flag `done` evita doble `finish`.
  - `main.dart`: `ProviderScope` → `UncontrolledProviderScope`
    con el `ProviderContainer` propio; tras `runApp`,
    `_restoreSession()` (solo Android) crea el reproductor
    (conecta los botones del sistema) y restaura la última
    sesión con la biblioteca de la BD — **sin depender de que se
    abra `LibraryScreen`**.
  - **Verificado:** `restoreLastSession` ya tiene guard
    `_sessionRestored` (la llamada posterior de `LibraryScreen`
    queda en no-op) y no se marca restaurada si la biblioteca
    está vacía (primer arranque → la pantalla lo reintenta);
    `loadFromDatabase` es recarga simple (doble llamada inocua);
    ningún test importa `main.dart` (los 7 `ProviderScope` son
    propios); `NowWidget.kt` no usa `WidgetUi.base` (sin pisado
    de intents); import `KeyEvent` eliminado solo donde ya no se
    usa.

**Actualización posterior (parche `audirep-estabilidad.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (diff completo: 0
infos nuevos) · **199/199** ✓ (sin tests nuevos). Una corrección
propia: `val pos` quedó sin uso en `NowWidget.kt` → eliminado.

- **Motor desde el widget (arranque en frío):** nuevo
  `NativeBridge.kt` (objeto con un solo `AudioPlugin` por motor,
  registrado por la actividad **o** por el widget);
  `WidgetActionReceiver` llama a `AudioServicePlugin.getFlutterEngine`
  antes de conectar (arranca el motor de Flutter y le da el puente
  nativo) — verificado que `getFlutterEngine(Context)` es público
  y está en la caché de audio_service. `MainActivity` deja su
  `companion` y delega en `NativeBridge` (misma lógica: no
  recrear el plugin si el motor no cambió, para no perder el
  ecualizador).
- **Carátulas:**
  - `widget_art.dart` toca el mtime del archivo en uso (evita
    que `_prune`, que conserva los 20 más recientes, borre la
    carátula que el widget está mostrando) y sube la resolución
    200 → 300 px.
  - `album_art_service.dart`: si la carga falla, se expulsa la
    entrada del caché para reintentar en el próximo uso (antes
    quedaba un fallo cacheado).
- **Menos redibujos:** `widget_bridge.sync` deja de empujar cada
  5 s por avance de posición ni por «saltos» (el widget no tiene
  barra de progreso): solo se redibuja si cambia la firma
  (canción, estado, colores, cola). `_jump`, `_positionInterval`,
  `_lastPush`, `_lastPosition`, `_wasPlaying` eliminados.
- **Solo la actual en `songs`:** `_push` ya no pide carátulas de
  las próximas 3 canciones (el `kQueue` reconstruido queda vacío
  — verificado que **ningún widget nativo lee `widget.queue`**;
  `buildPayload` (que sí lo llena, con títulos) queda intacto y
  sus tests pasan).
- **Cola: scroll a la actual:** `setScrollPosition` sale del
  `RemoteViews` de actualización (se aplicaba antes de que el
  adaptador tuviera datos) y pasa a un `partiallyUpdateAppWidget`
  500 ms después, con la posición actual.
- **Notificación deslizada:** `onNotificationDeleted() => pause()`
  en el handler — ocultar la notificación pausa sin borrar canción
  ni cola (verificado que el método existe en
  `BaseAudioHandler` de audio_service 0.18.19).

**Actualización posterior (parche `audirep-widgets-estables.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (diff completo: 0
infos nuevos) · **199/199** ✓ (sin tests nuevos). **Corrección
propia necesaria:** el parche movía la cola a un archivo
(`widget.list.file`) y ponía `widget.list` a null, pero **ningún
Kotlin leía la clave nueva** → la cola habría quedado vacía;
implementado `readList` en `Rows.onDataSetChanged` (lee el
archivo, con respaldo a la clave antigua).

- **Conservar última canción y carátula:**
  - `buildPayload` ya no vacía el widget cuando `isStopped`
    (antes: «detenido = estado vacío»); ahora el widget conserva
    lo último que se veía. `sync` hace `return` temprano si no
    hay payload (sin redibujos inútiles parados).
  - **Motivo:** los botones ya responden con la app cerrada
    (el receptor arranca el motor), así que el estado vacío ya
    no protege de nada.
  - `audio_handler`: el «+»/favorito del widget usa
    `mediaItem.value?.id ?? _lastState?.currentSong?.id` (antes
    no hacía nada si no había MediaItem).
- **Carátulas:**
  - `widget_art.dart` se muda de `getTemporaryDirectory()` a
    `getApplicationSupportDirectory()` (fuera del caché, que el
    sistema puede borrar a su antojo) y retención 20 → 200.
  - `_push` devuelve `bool`; si la carátula viene vacía se
    reutiliza la última buena de esa canción y se reintenta
    (máx. 3) reseteando la firma; si `_push` falla, la firma se
    limpia para reenviar con el siguiente aviso.
- **Cola en archivo (sin límite real):** `_push` escribe el JSON
  en `widget_queue.tmp` → renombra a `widget_queue.json`
  (atómico) en `getApplicationSupportDirectory()`, borra
  `widget.list` de prefs (tenía límite de ~1 MB) y guarda la
  ruta en `widget.list.file`.
  - **Verificado:** `saveWidgetData(null)` → `prefs.remove` en
    home_widget 0.11.0 ✓; `_prune` filtra por prefijo
    `widget_art_` → no borra el JSON de la cola ✓; compatibilidad
    hacia atrás con la clave antigua ✓.
- **Receptor más listo (`warm`):** si el motor ya estaba en la
  caché de Flutter y el estado no está cargando
  (CONNECTING/BUFFERING), no espera los 30 reintentos — manda
  ya la orden; si arranca en frío, sigue esperando a que haya
  sesión (máx. ~6 s). `FlutterEngineCache.contains` y
  `getFlutterEngineId` verificados como públicos.
- **Nota:** `test/Musicolet/` (APK de referencia, sin fallos de
  widget) queda disponible para comparar comportamiento si algo
  se ve raro en las pruebas.

**Actualización posterior (parche `audirep-widgets-fallas.patch`,
con el análisis `widgets_musicolet_vs_audirep.md`):** revisado,
aplicado y validado — **94 issues** ✓ (diff completo: 0 infos
nuevos) · **199/199** ✓ (sin tests nuevos). Sin correcciones
propias (todas las verificaciones previas pasaron).

**Causas de las fallas reportadas (según el análisis de Musicolet):**
- **Carátulas ausentes:** `on_audio_query` solo se inicializa con
  una Activity → en arranque desde widget sus consultas fallan.
- **Texto blanco:** fondo y filas calculaban color por separado.
- **Cola sin posición:** `setScrollPosition` con retardo fijo.
- **Lentitud:** `sync` cada 250 ms con redibujos y decodificaciones
  repetidas.
- **Notificación quitada en pausa:** el arranque en frío no
  alcanzaba (queda **pendiente**).

**Qué aplica el parche:**
- **Carátulas sin depender de `on_audio_query`:**
  `AudioPlugin.embeddedArtwork` → si no hay imagen incrustada,
  usa la miniatura del sistema (`loadThumbnail` en API 29+, arte
  de álbum vía `content://media/.../albumart` antes); y
  `AlbumArtService._load` reintenta con `embeddedArtwork` cuando
  la consulta de Android viene vacía (tamaños ≤ 200 px).
  `AlbumArtWidget` (biblioteca) reintenta al volver a la app
  (`WidgetsBindingObserver` + `peek`).
- **Colores compartidos entre fondo y filas:** `WidgetColors` con
  `from`/`published`/`publish` — el fondo publica sus colores en
  prefs propias (`widget_colors`) y las filas de la cola usan
  exactamente los mismos (además: caché `LruCache` por ruta de
  carátula para no recalcular el histograma).
- **Scroll a la actual:** `setScrollPosition` vuelve al
  `RemoteViews` principal (como Musicolet, sin retardo) **y**
  `QueueService` lo repite a los 150/700 ms cuando las filas ya
  se recargaron (dos intentos, para los dos widgets de cola).
- **Menos trabajo:** firma del widget reducida a lo visible
  (canción/estado/favorito + colores + huella de cola + posición;
  ya ni tiempo ni duración), huella de cola solo si cambia la
  identidad de la lista, **debounce de 120 ms** (un cambio de
  canción avisa varias veces: se envía solo lo último), caché de
  carátula decodificada (`LruCache` 4) y de colores por carátula
  (8), reintento de carátula con `Timer` de 2 s (máx. 3).
- **Limpieza:** eliminado código muerto de `WidgetUi`
  (`base/extras/times/progress/waves/progressBar/mediaButton`) —
  verificado **0 usos** en todo el Kotlin antes de aplicar.
- **`PlayQueue.playOrder` cacheado** (misma lista mientras el
  orden no cambie, inmutable) — verificado que ningún llamador
  lo muta (`sublist`/índices/`.map`).
- **Nota Musicolet:** su cola se lee de la memoria del servicio
  (nativo puro); AudiRep no puede copiarlo igual porque la
  reproducción vive en Dart — misma técnica, distinto origen de
  datos.

**Actualización posterior (parche `audirep-fix-escaneo-sin-actividad.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (diff completo: los
mismos 22 infos del archivo, solo desplazados +21 líneas) ·
**199/199** ✓ (sin tests nuevos). Sin correcciones propias.

**El detalle extraño:** un widget puede arrancar Flutter **sin
abrir la app** (motor en segundo plano). En ese caso no hay
Activity → `on_audio_query` falla («lateinit property context») y
no se pueden pedir permisos, pero `_autoScan` corría igual desde
`initState`.

**Qué hace el parche:**
- **Guarda de actividad** en `_autoScan`: en Android, si el
  `WidgetsBinding.instance.lifecycleState` no es `resumed` ni
  `inactive` (o es `null`, que es nullable en Flutter 3.44), no
  escanea — marca `_waitingForActivity = true` y sale.
- **Al volver a la pantalla** (`didChangeAppLifecycleState` →
  `resumed`): si estaba esperando, lanza `_autoScan` directamente
  (sin volver a comprobar permisos: `_autoScan` ya los pide
  dentro con `requestAudioStoragePermission`).
- **Verificado:** el observer se registra en `initState` *antes*
  del `postFrameCallback` que llama a `_autoScan` → no hay
  ventana de carrera (si el `resumed` llega antes, el estado ya
  es `resumed` y escanea; si llega después, el observer lo
  captura). En tests (Windows) `Platform.isAndroid` = false →
  guarda saltada, tests intactos.

**Actualización posterior (parche `audirep-splash-ecualizador.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (diff completo
normalizado: 0 infos nuevos, ni en los 3 archivos nuevos) ·
**201/201** ✓ (2 tests nuevos en `test/startup_splash_test.dart`).
Sin correcciones propias.

**Qué aporta:** pantalla de arranque («splash») con barras de
ecualizador animadas mientras arrancan los servicios:
- **`main()` ya no espera a los servicios para pintar:** pinta
  `StartupGate` al momento y `_startServices` (handler de audio +
  preferencias) corre en paralelo; el `ProviderContainer` llega
  cuando termina y la app se monta debajo del splash.
- **Fases del arranque** (`startupPhaseProvider`): `loading` →
  `askingPermission` → `restoring` → `done` (o
  `waitingForActivity` si un widget arrancó la app sin pantalla).
- **Nunca quedarse cargando:** timeout por fase (8 s cargando/
  restaurando, 60 s esperando el diálogo de permiso, **sin
  reloj** en `waitingForActivity`) → a `done`; y `finally` en
  `_autoScan` pone `done` también si se deniega el permiso o algo
  falla.
- **Detalle fino:** si hay biblioteca guardada, el splash se
  quita tras restaurar (se entra ya) y el `rescanDevice` sigue
  dentro de la app; el diálogo de permiso permanente avisa con
  `beforeDialog` para quitar el splash antes de pintarlo.
- **Verificado:** `AudiRepApp` sin scope propio (el de
  `StartupGate` es el único) ✓; `SplashView` vive fuera del
  `MaterialApp` → usa `MediaQuery.maybeOf` (null-safe) y
  `Directionality` lo aporta el gate ✓; `AppTheme.bgDark/primary/
  textPrimary/textSecondary` existen como getters estáticos ✓.

**Actualización posterior (parche `audirep-cancion-actual.patch`):**
revisado, aplicado y validado — **94 issues** ✓ (diff completo
normalizado: 0 infos nuevos, ni en el archivo nuevo) ·
**201/201** ✓ (sin tests nuevos). Sin correcciones propias.

**La canción actual, marcada en todas las listas:**
- **Nuevo `now_playing.dart`:**
  - `isNowPlayingProvider(songId)` — cada fila solo se redibuja
    cuando su respuesta cambia (select sobre `currentSong`).
  - Fila sonando: relleno con `AppTheme.primary` al 22 % sobre el
    color base (`nowPlayingFill`) y texto en el acento del tema
    (`nowPlayingText`).
  - `NowPlayingArt`: mini ecualizador de 3 barras sobre la
    carátula de la canción actual (quieto en pausa y con
    «quitar animaciones»).
  - `SongScrollbar`: scrollbar que **abre centrado en la
    canción actual**, la **sigue sola** si se estaba viendo (no
    si se está arrastrando, seleccionando o tocando la lista) y
    muestra un botón flotante para volver a ella cuando queda
    fuera de vista.
- **Pantallas que lo usan:** Biblioteca (canciones y favoritos),
  Favoritos, álbum/carpetas de colección, detalle de playlist,
  Búsqueda (aquí `openAtCurrent: false`: los resultados se leen
  desde el principio) y playlists.
- **Verificado:** imports cuadrados (los 4 archivos que quitan
  `fast_scrollbar` no conservan ningún uso de `FastScrollbar`;
  `library_screen`/`playlists` lo conservan porque aún lo usan);
  `selectionProvider` es `Set<String>` (`.isNotEmpty` ✓);
  `FastScrollbar(builder:)` aporta el controller ✓; los
  `top`/`bottom` de cada `SongScrollbar` coinciden con el
  padding real de su lista (matemática del centrado) ✓.
