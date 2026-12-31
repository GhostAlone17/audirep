# Variantes visuales — Ajustes · Ecualizador · Ondas

Maquetas para decidir el rediseño **antes de tocar código**. Ningún archivo de `lib/` se ha modificado.

## Cómo verlas

Haz doble clic en cada archivo HTML (se abren en el navegador):

| Archivo | Contenido |
|---------|-----------|
| [`ui/ajustes.html`](ui/ajustes.html) | Ajustes: referencia actual + **3 variantes** de reorganización |
| [`ui/ecualizador.html`](ui/ecualizador.html) | Ecualizador: referencia actual + **2 variantes** |
| [`ondas/estilos_descanso.html`](ondas/estilos_descanso.html) | Ondas: **5 estilos nuevos** animados + reproductor en contexto + selector agrupado |
| [`ondas/estilos_clasicos.html`](ondas/estilos_clasicos.html) | Ondas: **6 clásicas nuevas** (3 marcadas por ti + 3 propuestas) animadas + selector agrupado completo |

> En `ondas/` las animaciones son reales (CSS): déjalas unos segundos para ver cómo se mueven. Si quieres quedarte con una imagen, haz captura de pantalla del teléfono que te interese.

---

## Análisis de la UI actual

### Ajustes (`lib/features/settings/settings_screen.dart`)

4 secciones en un `ListView`: **Apariencia · Reproducción · Reproductor · Acerca de**.

- **Apariencia es la tarjeta más alta (~430 px)**: el selector de modo (3 botones) más las 12 paletas en rejilla de 3×4 ocupan casi media pantalla.
- **El temporizador de sueño está mezclado** al final de la tarjeta de Reproducción, después de 4 interruptores: no conmuta un valor, abre una hoja, así que rompe el ritmo de la sección.
- **“Reproductor” junta dos cosas distintas**: el estilo de ondas (rejilla de tarjetas de 92 px que acaba en 2×3 filas) y la orientación de pantalla completa (que solo se aplica al entrar en pantalla completa).
- El crossfade muestra su duración pero no hay control para cambiarla desde ahí (solo se lee).

### Ecualizador (`lib/features/equalizer/equalizer_screen.dart`)

- Los **5 deslizadores van rotados 90°** (`RotatedBox`): se leen mal y el “0 dB” no está marcado en el eje.
- Curva y bandas comparten tarjeta; los **15 preajustes quedan flotando** entre dos tarjetas en un `Wrap` de 4–5 filas.
- “Restablecer” es un botón a **ancho completo** al final, con mucho peso visual para una acción secundaria.
- El interruptor de encendido vive en el `AppBar` (estándar), distinto del estilo de cabecera del resto de la app.

### Ondas (`lib/features/visualizer/`)

- 6 estilos: **Barras, Radial, Líquido, Osciloscopio, Espejo neón, Túnel de pulsos**. Todos orientados al espectro “en directo”; **ninguno está pensado para dejar el teléfono en descanso** (movimiento calmado, brillo suave).
- El selector es una rejilla de tarjetas de 92 px en una hoja inferior; con más estilos crecería en vertical.

---

## Variantes de Ajustes (`ui/ajustes.html`)

Mismas opciones en las tres (no se añade ni se quita nada):

| Variante | Idea | Cambios clave |
|----------|------|---------------|
| **Actual** | Referencia | Tal y como está hoy |
| **A · Secciones por contexto** | Reagrupar por “dónde se usa” | Modo como segmentado ancho completo · paleta en franja deslizable (−230 px de alto) · “Reproductor” → **Visualizador** (ondas + orientación juntas) · **temporizador en su propia sección** con el estado a la vista |
| **B · Se ve / Suena** | Dos bloques grandes | “Pantalla y apariencia” (modo + color + ondas + orientación) y “Sonido” (interruptores + **temporizador con duraciones 5–90 min a la vista**, un toque y arranca). Solo 3 secciones |
| **C · Lista con submenús** | Estilo lista agrupada | Cada opción es una fila con su valor a la derecha; paleta, ondas y orientación se abren en submenú. **La más compacta** (todo de un vistazo) |

## Variantes de Ecualizador (`ui/ecualizador.html`)

| Variante | Idea |
|----------|------|
| **Actual** | Referencia (faders rotados, preajustes en bloque, botón a todo el ancho) |
| **A · Estudio** | Una tarjeta grande: curva con rejilla + relleno y puntos, **faders verticales legibles** con marca de 0 dB, preajustes en fila deslizable dentro de la tarjeta. Valores no nulos resaltados en color. “Restablecer” compacto a la derecha |
| **B · Bandas en lista** | Curva como pieza principal (con ejes +12/0/−12) y cada banda como **fila con deslizador horizontal**: etiqueta · control · valor. Más preciso y fácil con una mano |

## Ondas — 5 estilos nuevos (`ondas/estilos_descanso.html`)

| Estilo | Icono | Qué hace | Ritmo |
|--------|-------|----------|-------|
| **Aurora** | cintas verticales | Cintas de luz ondulando con estrellas; los graves suben el brillo | lento · tenue |
| **Marea** | olas | Tres capas de olas moviéndose a ritmos distintos; el volumen sube la altura | lento · fluido |
| **Luciérnagas** | puntos | Puntos de luz flotando que parpadean con el ritmo; se quedan quietos al pausar | movido · suave |
| **Orbe** | esfera + anillos | Esfera que respira con los graves y anillos que se desvanecen | tenue · minimal |
| **Seda** | cinta | Cinta de luz fluyendo con destellos que recorren el trazo | fluido · movido |

Y una propuesta de **selector agrupado** (“Clásicos” / “Para descanso”) para que la hoja de Ondas —y la rejilla de Ajustes— no se haga enorme con 11 estilos.

## Ondas — 6 clásicas nuevas (`ondas/estilos_clasicos.html`)

Las tres primeras son las que **marcaste en tu imagen**; las tres últimas, propuestas propias que no se solapan con lo existente ni con los estilos de descanso:

| Estilo | Origen | Qué hace | Icono |
|--------|--------|----------|-------|
| **Bloques retro** | tu marca | Barras cuantizadas en bloques cuadrados (estilo Winamp/2000); la altura **salta de bloque en bloque** con `steps` | rejilla de cuadrados |
| **Onda clásica** | tu marca | Waveform simétrico alrededor de una línea central con puntas redondeadas (el estilo de las plataformas de audio) | línea + barras |
| **Ráfagas** | tu marca | Racimos de barritas separados por huecos desde la línea central: más aire, ritmo agrupado | 3 racimos |
| **Picos** | propuesta | Barritas con **capuchones flotantes** que marcan el máximo y caen lento (medidor de pico clásico) | barras + topes |
| **Montaña** | propuesta | Silueta **rellena** que morfa con la energía del espectro, contorno brillante encima (animación CSS `d:path()`) | colina |
| **VU clásico** | propuesta | Dos **agujas analógicas** (L y R) que bailan con el volumen, como un amplificador antiguo — arco en la mitad superior donde barre la aguja | medidor |
| **Tablero clásico** | propuesta posterior | **Clúster de tablero** con cuatro medidores redondos: L/R grandes en el centro y GRAVES / AGUDOS pequeños en los extremos, escala de 240° con **zona roja** y agujas con inercias distintas (petición posterior: `ondas/vu_auto.html`) | medidor |

La hoja del selector muestra cómo quedaría **Clásicos (13)** + **Para descanso (5)** con la agrupación.

> **Sustitución posterior:** **Ráfagas** se retiró del selector y en su lugar
> entró **Espectro neón**, variante neón de Bloques retro (barras cuantizadas
> en bloques con halo de resplandor, `neon_spectrum_style.dart`). Quien tenga
> «Ráfagas» guardado migra automáticamente al nuevo estilo.
>
> **Actualización v2 (2026-12-21, `audirep-ondas-v2.patch`):** **Espectro neón**
> se retiró a su vez y entraron **7 estilos nuevos** de la familia `Pulse`
> (`pulse_styles.dart` + `pulse.dart`: Horizonte neón, Autopista, Cuerdas,
> Rejilla elástica, Altavoz, Hélice, Rayos), con **24 estilos** en total.
> Los grupos pasaron a llamarse **«Reactivas»** (19) y **«Descanso»** (5);
> Ajustes muestra ahora una fila compacta que abre la hoja. «Espectro neón»
> y «Ráfagas» guardados migran a «Horizonte neón». VU clásico y Tablero
> clásico se reescribieron con física de resortes (`Spring`).
>
> **Actualización ritmo (2026-12-21, `audirep-ritmo-completo.patch` con
> alcance acotado):** nuevo `rhythm_processor.dart` — detector de golpes por
> flujo espectral con umbral adaptativo y reescalado por banda. El procesador
> corre **siempre** en `LiveVisualizer` (alimenta el contador global `beats`
> que leen todos los estilos con `Pulse`), pero el **dato procesado solo
> llega a los 9 estilos `enhancedRhythm`** (los 7 nuevos + VU + Tablero);
> los 15 restantes reciben el dato crudo de siempre (cero regresión). Los 8
> estilos de descanso/clásicos con `Pulse` (Aurora, Luciérnagas, Líquido,
> Montaña, Orbe, Seda, Marea, Túnel) usan el golpe solo para velocidad de
> animación y boost sobre su dato crudo. `onActivated()`/`syncBeats()`
> evitan el golpe fantasma al cambiar de estilo. Tests en
> `rhythm_processor_test.dart`.
>
> **Actualización ritmo analizado (2026-12-21, `audirep-ritmo-analizado.patch`):**
> análisis offline de la canción completa en Kotlin (`BeatAnalyzer.kt` +
> `BeatDecoder.kt`: FFT 512 con Hann, flujo espectral en 5 bandas, picos por
> percentil 98; vía canal `analyzeBeats` en hilo aparte) → `beat_chart.dart`
> (`BeatChart`/`BeatSync`, caché de 30 canciones). Los golpes de graves pasan
> a salir de la **posición de reproducción** (`RhythmProcessor.external`),
> con el detector en vivo como fallback mientras no llega el análisis.
> **2 estilos nuevos** (26 en total, Reactivas 21): **Mástil neón**
> (`highway_notes_styles.dart`, 5 carriles con gemas que llegan al golpe) y
> **Órbita de notas**. Tests: `beat_chart_test.dart`.
>
> **Actualización fluidez (2026-12-21, `audirep-fluidez.patch`):** el
> análisis pasa a devolver también **espectro** (32 bandas logarítmicas cada
> 2 ventanas, ~43 fps, normalizadas al P99 de la canción → `bands()` en
> Kotlin): en modo analizado el espectro sale del propio análisis según la
> posición (`bandsAt`, cada ≥45 ms o al golpe) en vez de la captura de
> Android, con `BeatSync.now()` (adelanto `leadMs = 40` ms) y
> `_smoother.precise` (suavizado más rápido solo en modo analizado). FFT con
> twiddles precalculados. Estado en el encabezado: «Analizando ritmo…» /
> «Ritmo sincronizado» / «En vivo». Órbita de notas queda con fondo
> transparente y blancos sustituidos por `AppTheme.text*`. Correcciones
> aplicadas sobre el parche: `_wake()` antes de la guarda del modo analizado
> (si no, el ticker no arrancaba al reanudar o en la 2ª visita →
> congelado), suavizado en vivo intacto (0,03/0,14) y `status` reiniciado
> en `clear()`.

---

## Widgets de pantalla de inicio (`widgets/inicio_widgets.html`)

Boceto (2026-12-20) con las 4 piezas pedidas, tema oscuro de la app y datos
reales (cola de reproducción con su origen, carátula, estado):

| Widget | Tamaño | Contenido |
|--------|--------|-----------|
| **W1 · Siguientes** | 4×2 | Canción actual + controles + 3 de la cola en orden (biblioteca/búsqueda/sección) |
| **W2 · Onda** | 4×2 | Canción + onda viva **con el estilo elegido en Ajustes → Onda** (los 18 se mapean a 3 familias nativas: barras · línea · agujas) |
| **W3 · Compacto** | 4×1 | Carátula + título + progreso + ⏮ ▶ ⏭ |
| **W4 · Atajos** | 2×2 | Aleatorio · Favoritos · Continuar · Cola |

**Estado de implementación:**
- **Fase 1 (hecha):** puente `lib/features/widget/widget_bridge.dart`
  (`home_widget`) + provider nativo `AudiRepWidgetProvider` con W3 y W1,
  controles por MediaButton (funcionan con la app en segundo plano), estado
  vacío y cola respetando el orden real de reproducción. Tests en
  `test/home_widgets_test.dart`.
- **Fase 2 (pendiente):** W2 con la onda del estilo elegido + push de FFT.
- **Fase 3 (pendiente):** W4 atajos, refresco al arrancar y docs de prueba
  manual en dispositivo.

### Cómo probar la Fase 1 en el dispositivo

1. Instalar: `flutter build apk --debug` y `flutter install`, o `flutter run`.
2. Añadir el widget: mantener pulsado el fondo → **Widgets** → **AudiRep**.
   - Pantalla pequeña o 4×1 → se muestra el **W3 compacto** (carátula, título,
     progreso y ⏮ ▶ ⏭).
   - Espacio 4×2 o mayor → se muestra el **W1** con la sección
     **A CONTINUACIÓN · n** bajo la canción actual.
3. Reproducir una canción desde la app (biblioteca, búsqueda o una sección):
   el widget se actualiza solo con título, artista, carátula y cola.
4. Controles: ⏮ ▶/⏸ ⏭ funcionan **con la app cerrada** (van por MediaButton).
5. Cambiar de canción o avanzar en la cola → las 3 filas del W1 cambian
   respetando el orden real (si el aleatorio está activo, el orden barajado).
6. Estado vacío: al parar/borrar la reproducción el widget muestra
   «Nada en reproducción»; al tocarlo se abre la app.
7. Progreso del W3: se mueve mientras suena, actualizándose como máximo cada
   15 s (en pausa no gasta batería con redibujados).

---

## Decisiones tomadas

| Pantalla | Elección |
|----------|----------|
| **Ajustes** | **Variante A** (preferida) + **C** como alternativa. A se revisó tras el feedback: “Estilo de ondas” y “Pantalla completa” pasaron a **dos tarjetas separadas** con subtítulo, padding de 16 px igual al resto de la pantalla (títulos alineados en el mismo eje), rejilla de tiles en **3 columnas simétricas** y segmentado en **tercios iguales**; etiquetas con `text-align:center` (afecta también a “Túnel de pulsos” en Actual/B/C) |
| **Ecualizador** | **Variante A · Estudio** (curva + faders verticales + preajustes en fila) |
| **Ondas** | Los 5 estilos de descanso son “no mala idea” para implementar; además se piden **clásicas nuevas** → `ondas/estilos_clasicos.html`. El selector agrupado (Clásicos / Para descanso) sirve para las 17 piezas |
| **Correcciones generales** | Texto “Túnel de pulsos” centrado y sin recorte en `ajustes.html` y `estilos_descanso.html`; `estilos_clasicos.html` usa animación CSS (no SMIL, que no corre en el navegador de esta sesión) |

---

## Siguiente paso

**Hecho (2026-12-19):** implementado en Flutter — Ajustes Variante A, Ecualizador
Variante A Estudio (con fader propio), los 11 estilos nuevos (17 en total) y el
selector agrupado (Clásicos 12 + Para descanso 5). Detalle de las fases y
decisiones en [`PLAN_IMPLEMENTACION.md`](PLAN_IMPLEMENTACION.md), que incluye el
estado de validación final.

---

## Actualización posterior (2026-12-21) — Ondas sin esperas

Las Ondas ya **no esperan** al analizar: los golpes de ritmo se guardan en la
base de datos (solo notas, comprimidas → 4-10 KB por canción, ~8-18 MB para
toda la biblioteca de 1.853 si algún día se analiza entera), el análisis de la
canción anterior **se cancela** al cambiar y la canción que empieza a sonar se
**precalienta** de fondo (solo si ya has abierto el visualizador alguna vez).
Cada canción se analiza **una sola vez en su vida** y el resultado sobrevive a
reinicios. El espectro sigue saliendo del FFT en vivo.

Validación: `flutter analyze` 100 issues (baseline) · `flutter test` 153/153.
Detalle técnico y nota sobre `build_runner` en
[`PLAN_IMPLEMENTACION.md`](PLAN_IMPLEMENTACION.md) (sección «Actualización
posterior»). Además quedó instrumentada la **medición real por fases** del
análisis (línea `BeatTiming`: cola / apertura / decodificación / FFT / total y
velocidad real), para decidir con datos la precarga de la biblioteca entera.

---

## Actualización posterior (2026-12-22) — Interruptor A/B «Detección en vivo»

Para comparar en el móvil si el análisis de ritmo aporta algo visible, ahora
hay un interruptor en **Ajustes → Visualizador → «Detección en vivo»**:

- **Activado** → la app nunca analiza ni espera: los golpes los detecta la
  captura en tiempo real (como la mayoría de visuales) y las notas nacen en el
  botón. Cero «Analizando ritmo…», cero decode, cero uso de la base de datos.
- **Desactivado** → el análisis de antes (más preciso: destellos exactos y
  notas que llegan al botón 1,3 s antes), con persistencia y precalentamiento.

El cambio surte efecto **al momento** en la canción actual, sin reiniciar la
app (se puede conmutar mientras suena). Compara con 2-3 canciones y varios
estilos; con lo que sientas se decide si se borra el análisis para siempre o
se mantiene y se acaba la precarga transparente (Fase 2).

Validación: `flutter analyze` 100 issues (baseline) · `flutter test` 155/155
(+2 tests del ajuste en `test/beat_sync_test.dart`). Detalle técnico en
[`PLAN_IMPLEMENTACION.md`](PLAN_IMPLEMENTACION.md) (sección «Ajuste A/B
«Detección en vivo»»).

**Corrección de dirección:** en vivo las notas del Mástil neón (y Órbita)
**bajan ahora del horizonte** como con análisis (antes subían desde el
botón): nacen al detectar el golpe y aterrizan en 0,18 s, mientras el
destello del botón aún dura. Validación: 156/156.

**Fondo de la notificación (One UI):** el icono pequeño salía nítido pero
el fondo de la tarjeta expandida salía pixelado (~200 px), porque Samsung
pinta el fondo desde el `iconUri` de la descripción y solo lo hace nítido
si la URI es cargable para el sistema. El fix1 (quitar el `artUri`
`file://` privado y entregar la carátula por `extras['artCacheFile']`) **no
bastó**: sigue pixelado. Fix2 (plan B): la carátula se publica ahora en
MediaStore (`Pictures/AudiRep`) y su `content://` va como `artUri` — el
mismo patrón de Spotify (`https://`) y Samsung Music (`content://`), los
que salen nítidos—, conservando `artCacheFile` para el bitmap de la
sesión. Investigación pública (issues de PixelPlayer/audio_service con el
mismo síntoma) y detalle en
[`PLAN_IMPLEMENTACION.md`](PLAN_IMPLEMENTACION.md) (sección «Fondo
pixelado de la notificación»). Validación: 100 issues · 156/156 ·
Kotlin compila; **sin build hasta que se ordene**.

**Actualización posterior:** build **2.6.5+16** pedido y entregado; el
usuario confirmó en su Samsung que el **fondo de la notificación quedó
perfecto** (nítido al expandir).

**Botón de favorito en la notificación (2.6.5+16):** la tarjeta del
reproductor incluye ahora un **corazón** que alterna Favoritos de la
canción sonando sin abrir la app (Android 13+, en los slots de acciones
personalizadas que One UI ya usaba para el Stop; en Android ≤12 no hay
slot y no aparece). Pasa por `LibraryNotifier.toggleFavorite`, la misma
ruta que el corazón del reproductor, así que la UI se entera al instante.
Icono nuevo: `drawable/ic_stat_heart.xml`. La vista comprimida de One UI
se dejó como está: es el estado colapsado del sistema (igual que
Spotify/Samsung Music) y no se puede descartar. Validación: 100 issues ✓
→ 156/156 ✓ → `processDebugResources` OK; **sin build hasta que se
ordene**.

**Actualización posterior (parche `audirep-favorito-y-detener.patch`,
revisado y aplicado):**

- **El corazón ahora muestra el estado:** contorno = no es favorita,
  relleno = sí lo es (`ic_stat_heart_outline.xml` nuevo), con etiqueta
  dinámica «Agregar/Quitar de favoritos». Cambia **al instante** venga de
  la notificación o de la app: `audio_handler` consulta
  `favoriteIdsProvider` (`isFavorite`) y `refreshControls()` vuelve a
  emitir `playbackState`; `audioPlayerServiceProvider` lo dispara con
  `ref.listen(favoriteIdsProvider, ...)`. Sin color rojo a propósito:
  Android tiñe los iconos de notificación a un solo color.
- **Fix del «0:00 / 0:00» (detener desde la notificación o el
  temporizador):** la causa era `stop()` borrando canción, posición y
  cola: la pantalla del reproductor seguía mostrando la canción por
  `currentSong ?? widget.song` sin posición ni duración y `resume()`
  salía de inmediato por `currentSong == null`. Ahora `AudioPlayerState`
  tiene `isStopped`: `stop()` solo marca la bandera, para el motor y
  cierra la notificación, **conservando canción, minuto y cola**;
  `resume()` recarga con `startAt: state.position` y retoma donde iba;
  `seek` en detenido solo mueve el punto; los streams se ignoran mientras
  `isStopped` (el motor al apagarse no pisa el estado); `setKeepPlaying`
  no recarga si está detenido. El widget de inicio queda **vacío** mientras
  está detenido (sin servicio de audio sus botones no responderían; al
  tocarlo abre la app).
- **`_saveQueue()` ya no pisa el punto:** guardaba siempre `ms: 0`, así
  que restaurar y cerrar sin reproducir perdía el minuto; ahora guarda
  `state.position` si la cola sigue en la misma canción.
- Visualizador: `stop()` lo libera sin olvidar que estaba en uso
  (`_visualizerWanted`) y `resume()` lo reanuda.

Validación: 100 issues ✓ → **158/158** ✓ (+2 tests en
`audio_handler_test.dart`) → `processDebugResources` OK; **sin build
hasta que se ordene**.

**Actualización posterior (parche `audirep-ondas-al-reanudar.patch`,
revisado y aplicado):**

- **Fix: las ondas se congelaban al reanudar tras detener.**
  `LiveVisualizer` se suscribe una sola vez en `initState`; al detener y
  reanudar, `_startListening()` creaba un `receiveBroadcastStream()`
  nuevo y los datos iban al objeto nuevo mientras la pantalla seguía
  con el viejo. Ahora `_visualizerStream ??=`: el stream se crea **una
  sola vez** y se reutiliza. Test nuevo `visualizer_stream_test.dart`.
  Validación: 100 issues ✓ → **159/159** ✓ (+1 test) → **sin build
  hasta que se ordene**.

**Actualización posterior (parche `audirep-preferencias-seguras.patch`,
revisado y aplicado):**

- **Fix: las preferencias se perdían solas** (colores, tema, orden,
  opciones — todo en `preferences.json`). Si el archivo quedaba a medio
  escribir o fallaba una lectura al arrancar, la app lo tomaba como vacío
  y el siguiente guardado lo reemplazaba con un solo dato. Ahora la
  escritura es **atómica** (`.tmp` + `rename`), hay **copia de
  respaldo** `.bak` que se usa si el principal está dañado, la lectura se
  reintenta (3 veces) y **no se sobrescribe nada sin haberlo leído
  antes** (los cambios de la sesión se acumulan y se volcarán después).
  Test nuevo `app_preferences_test.dart`. Favoritos/playlists no
  aplican: ellos se guardan en la base de datos. Validación: 100 issues
  ✓ → **161/161** ✓ (+2 tests) → **sin build hasta que se ordene**.

**Actualización posterior (parche `audirep-entrega-1-y-2.patch`,
revisado y aplicado):**

- **Filtros de biblioteca** (sección «Biblioteca» en Ajustes): ocultar
  audios cortos (10–60 s) y carpetas completas. No toca archivos;
  **favoritos y playlists quedan igual** (usan la lista cruda y la BD).
  La selección se resuelve sin filtros, así que filtrar no descarta lo
  seleccionado. Persiste en las preferencias (con el fix de prefs
  seguras).
- **Contador de reproducciones:** suma al escuchar ≥ la mitad; saltos de
  barra y pausas no cuentan, repetir vuelve a contar. El tick lleva guard
  `!state.isStopped`, así que **detener o cerrar la app no suma**.
- **Se quitan Gapless/Crossfade/Normalización de Ajustes:** no los usaba
  nadie (interruptores decorativos).
- Se elimina el mapeo erróneo `trackNumber: t.playCount` (el chip
  «Pista N» mostraba el contador de reproducciones; ya no aparece).
- Correcciones de validación: `activeColor`→`activeThumbColor`
  (deprecado), `ListTile` de «Carpetas» envuelto en `Material`
  transparente (error de Flutter en la tarjeta) y test de selección
  adaptado a `unfilteredSongsProvider`.
  Validación: 100 issues ✓ → **167/167** ✓ (+6 tests) → **sin build
  hasta que se ordene**.

**Actualización posterior (parche `audirep-nueva-ui.patch`, revisado y
aplicado):**

- **UI renovada con widgets nuevos y reutilizables:** `DashedBox`
  (borde punteado tocable), `IconRow` (fila icono + título) y
  `SegmentedControl` (segmentado con accesibilidad). Con ellos: la hoja
  «Ordenar por» pasa a filas con check + segmentado asc/desc; el diálogo
  de playlist va a **pantalla completa** con carátula grande y botón
  apagado si no hay nombre; la búsqueda usa segmentados, switch de
  «Solo favoritos» y botón «Limpiar filtros (N)» con contador, más
  contador de resultados; los filtros de biblioteca adoptan los mismos
  controles.
- Correcciones de validación: `activeColor`→`activeThumbColor` (switch
  de búsqueda) e `InkWell` de «Carpetas» con `Material` propio (ripple
  visible).
- **Nueva base de analyze: 96 issues** (0 errores/0 warnings): el
  parche eliminó 4 infos `prefer_const` netas del código que reemplazó
  (verificado por diff completo de la salida). Validación:
  **96 issues** ✓ → **167/167** ✓ → **sin build hasta que se
  ordene**.

**Actualización posterior (parche
`audirep-playlists-caratula-conteo.patch`, revisado y aplicado):**

- **Carátula en el selector de playlist:** cada fila muestra la carátula
  de la playlist (con caché de 132 px y fallback al icono si no hay).
- **Conteo al instante:** nuevo `playlistsRevisionProvider`; al agregar
  canciones o crear una playlist desde el selector, la pantalla de
  playlists y el detalle recargan solos (`ref.listen` →
  `_loadPlaylists`/`_loadSongs`). El notifier se lee antes de esperar,
  por si la hoja se cierra en el camino.
  Validación: **96 issues** ✓ → **167/167** ✓ → **sin build hasta que
  se ordene**.

**Actualización posterior (parche `audirep-cola-y-color.patch`, revisado
y aplicado):**

- **Cola reordenable:** la hoja «Cola» muestra «Sonando ahora» y
  «A continuación · N»; las pendientes se arrastran por las tres
  líneas (el cambio solo toca la cola) y tocar una salta sin
  reordenar. Se guarda ya el orden en que suena (aleatorio y cambios a
  mano incluidos) y al reabrir se restaura sin re-barajar; compatible
  con sesiones de versiones anteriores.
- **Color personalizado:** círculo «Personalizado» primero en la tira
  (recuerda el último color elegido) y sección debajo con barra de
  tono (aplica al instante, throttle 70 ms), caja intensidad/brillo,
  código hex y «Restablecer» a la paleta de entrada. Lo arrastrado sin
  soltar se guarda al salir de la pantalla.
- **Tests:** +21 (`color_math_test` 12 y `play_queue_test` +9).
- Correcciones de validación: `Semantics` de la barra de tono sin
  `increasedValue`/`decreasedValue` (crash en runtime al bombar
  Ajustes, hacía fallar `screens_redesign_test`) y `onReorder`
  deprecado en Flutter 3.44 → migrado a `onReorderItem` (newIndex ya
  ajustado).
- **Nueva base de analyze: 94 issues** (antes 96; el parche quitó 2
  `prefer_const` y añadió 1 deprecado, corregido). Validación:
  **94 issues** ✓ → **188/188** ✓ → **sin build hasta que se
  ordene**.

**Actualización posterior (parche
`audirep-pantalla-completa-y-color.patch`, revisado y aplicado):**

- **Pantalla completa más ligera:** el fondo dejo de usar el blur de
  GPU en cada fotograma; ahora decodifica la carátula a 32 px y la
  estira (mismo efecto, mucho menos costo). Las carátulas
  personalizadas también se decodifican ya al tamaño de la miniatura.
- **Corazón en la barra de pantalla completa:** favorito al toque
  (relleno rojo si lo es), con háptico; reinicia la cuenta de ocultar
  controles.
- **Fix de color personalizado:** la fila «Código» + Restablecer ya
  no se estira (al desplegar «Más ajustes» en Ajustes se veía un
  bloque negro interminable).
- **Test nuevo** que despliega «Más ajustes» dentro de una lista.
  Validación: **94 issues** ✓ → **189/189** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-formato-y-tono.patch`,
revisado y aplicado):**

- **Formato:** el detalle de canción muestra el formato del archivo
  (MP3, M4A…) como chip y como fila de detalles.
- **Tono de llamada:** desde el detalle de canción, «Usar como tono
  de llamada» abre una hoja para elegir el tramo (5–40 s) con vista
  previa; el recorte se hace en nativo (MP3/AAC sin recomprimir, el
  resto a WAV) y se publica en Ringtones/AudiRep sin tocar la canción
  original. En Android 10+ pide «Modificar ajustes del sistema» una
  vez. Los recortes quedan fuera del escaneo de la biblioteca.
- Verificado: manifest con `xmlns:tools`, permisos de almacenamiento
  ya presentes, símbolos Dart existentes, `Slider.activeColor` sin
  deprecar y 0 infos nuevos en el analyzer (diff completo).
  Validación: **94 issues** ✓ → **192/192** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-aviso-tono.patch`,
revisado y aplicado):**

- **Aviso a pantalla completa al poner el tono:** al tocar «Usar como
  tono», el formulario se sustituye por pantallas de estado —
  «Poniendo tu tono…» (no se puede cerrar la hoja), «¡Listo! Ya es
  tu tono» con el tramo y la duración, y avisos claros para permisos
  y fallos, cada uno con su botón (Continuar / Intentar de nuevo /
  Terminar / Volver al tramo).
- Detalles: transición animada entre vistas, vibración al tener
  éxito, anuncio al lector de pantalla y respeto de «reducir
  animaciones». Los textos de cada aviso viven en Dart puro y se
  prueban sin widgets.
  Validación: **94 issues** ✓ → **198/198** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-widgets.patch`, revisado y
aplicado):**

- **Widgets rediseñados:** el principal se adapta al tamaño
  (compacto 4×1 con barra de progreso; reproductor 4×2 con «A
  continuación» y hasta 3 filas), y hay un widget nuevo de **Ondas**
  (barras, cronómetro que avanza solo y duración). Ambos usan los
  colores del tema de la app y muestran la carátula redondeada.
- **Aleatorio y favorito desde el widget:** los botones envían la
  orden a la sesión de audio sin abrir la app; el estado (corazón
  lleno/vacío, aleatorio activo) se refresca al cambiar.
- **Sin redibujos inútiles:** solo se actualiza cuando cambia algo
  (canción, estado, colores, favorito) o cada 15 s con música en
  marcha; el reproductor estima la posición él solo entre redibujos.
- **Corrección aplicada:** el widget de ondas no tenía la carátula y
  el código le asignaba igual un click → movido al provider que sí
  la tiene (si no, el widget de ondas no se habría dibujado).
- Verificado: cruce completo de recursos Kotlin/Android (0 ids,
  layouts, drawables o strings rotos), claves SharedPreferences
  idénticas entre Kotlin y Dart y APIs Dart existentes.
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-widgets-ajustes.patch`,
revisado y aplicado):**

- **Widget «Con cola» aparte (4×4):** cabecera con carátula y
  transporte más «A continuación» con 3 filas que llevan su propia
  mini-carátula. El reproductor 4×2 ya no incluye la cola.
- **Ondas en movimiento:** mientras suena, las barras del widget de
  ondas se animan (6 cuadros que se alternan); en pausa queda la
  barra fija con el progreso.
- **Vista previa real** en el selector de widgets para los tres
  diseños (antes mostraba el layout vacío).
- **Carátulas limpias:** las imágenes de las canciones ya no se
  publican en MediaStore, así que **no aparecen en la galería** (las
  publicadas antes se borran); los widgets las piden directamente
  por canción, incluidas las miniaturas de la cola, y se refrescan
  si cambias una carátula personalizada. La notificación conserva
  su carátula.
- **Corrección aplicada:** se restauró el toque en la carátula de
  los widgets con carátula (abre la app, como antes).
- Verificado: 0 recursos rotos, símbolos Dart existentes y 0 infos
  nuevos en el analyzer (diff completo).
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-widgets-cola.patch`,
revisado y aplicado):**

- **Tres diseños nuevos:** «AudiRep · Reproductor» (sin cola),
  «AudiRep · Todo en uno» (4×4 con cola) y «AudiRep · Dos
  tarjetas» (el que era «Ondas» — su layout de ondas desaparece).
  Los tres comparten un solo layout con cabecera fija.
- **Cola deslizable y jugable:** la cola es una lista real que se
  desliza; tocar una fila salta a esa canción; la actual aparece
  en negrita con «▶» y el encabezado dice en qué posición estás.
- **Color de la carátula:** fondo y textos del widget siguen el
  tono dominante de la carátula (fondo claro y texto oscuro; si es
  en grises, neutro; sin carátula, el tema de la app).
- **Botón «+» en el widget:** agrega la canción en reproducción a
  una playlist (abre el selector desde el widget).
- **Correcciones aplicadas:** tipos del `clamp` en la cola Dart
  (`.toInt()`) y toque en la carátula restaurado (abre la app).
- **A tener en cuenta:** el nuevo diseño ya no muestra barra de
  progreso, cronómetro ni el dado de aleatorio (el diseño los dejó
  fuera); si los echas de menos, se devuelven en el siguiente
  parche.
- Verificado: APIs de home_widget y `setScrollPosition` (API 11)
  comprobadas, 0 recursos rotos y 0 infos nuevos en el analyzer
  (diff completo).
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (cola sin límite):**

- El widget de cola («Todo en uno» y «Dos tarjetas») lista **todas**
  las canciones de la cola, sin tope de 300, venga de donde venga la
  reproducción (carpeta, playlist, sección…).
- Optimización para que no gaste batería con colas grandes: la lista
  solo se reescribe cuando la cola cambia (el número de posición sí
  se actualiza siempre) y solo se relee si cambió.
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-botones-caratula.patch`,
revisado y aplicado):**

- **Carátula nítida de nuevo en la notificación** (la observación
  que no debió pasar): el fondo vuelve a mostrarse nítido en One UI,
  sin volver a publicar imágenes en la galería — la app sirve sus
  propias carátulas por una vía privada de solo lectura.
- **Botones más grandes y con efecto:** los 5 botones del widget
  pasan de 40 a 60dp con un destello (ripple) al pulsar; las filas
  de la cola también reaccionan al tocarlas.
- **Cabecera más alta** (164dp): el widget ya no se puede
  redimensionar a 4×1; «Todo en uno» queda sin el separador entre
  cabecera y cola, «Dos tarjetas» lo conserva.
- Verificado: 0 recursos rotos, provider y rutas de imágenes
  consistentes, 0 infos nuevos (diff completo).
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-widgets-compactos.patch`,
revisado y aplicado):**

- **Cabecera más compacta:** de 164 a 100dp — carátula de 76dp y
  botones de 48dp; el widget vuelve a poder redimensionarse bajo
  (casi hasta 4×1).
- **Más cola en pantalla:** filas de 46dp y márgenes reducidos — se
  ven más canciones sin tener que deslizar.
- **«Reproductor» (sin cola):** el parche dejaba su fondo solo
  detrás de la cabecera (resto transparente); como el efecto solo
  afectaba a ese widget, se revirtió — fondo completo como antes.
- Verificado: 0 recursos rotos y 0 infos nuevos (diff completo).
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-widget-a-compacto.patch`,
revisado y aplicado):**

- **«Reproductor» (sin cola) como tarjeta compacta:** a petición
  explícita vuelve a pintar solo la banda de 100dp de la cabecera
  (el resto, el fondo del escritorio) — a tamaño mínimo se ve la
  tarjeta completa; si lo estiras, lo de abajo queda transparente.
  «Todo en uno» y «Dos tarjetas» no se tocan.
- Verificado: 0 recursos rotos y 0 infos nuevos (diff completo).
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-widget-arranque.patch`,
revisado y aplicado):**

- **Botones del widget con la app cerrada:** antes, con AudiRep
  cerrado, play/pausa/ant/sig del widget no hacían nada (la orden
  se mandaba a un servicio que aún no existía). Ahora el receptor
  espera a que audio_service arranque (hasta ~6 s) y luego manda
  las órdenes de transporte directas; al abrir la app en frío
  también se restaura la última sesión sin pasar por la pantalla
  de la biblioteca.
- **Riesgo conocido:** al tocar play con la app cerrada puede
  tardar hasta ~6 s en reaccionar la primera vez (arranque en
  frío de Flutter); después, instantáneo.
- Verificado: 0 recursos rotos y 0 infos nuevos (diff completo).
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-estabilidad.patch`,
revisado y aplicado):**

- **Widget con la app cerrada, más fiable:** el toque en el
  widget ahora arranca el motor de Flutter y le conecta el puente
  nativo antes de pedir la reproducción (antes dependía de que el
  servicio lo hiciera solo).
- **Carátulas:** el archivo en uso no se borra de la caché
  aunque haya más de 20 (se refresca su fecha) y se pide en
  300 px en vez de 200; una carátula que falle ya no se queda
  fallada (se reintenta).
- **Menos redibujos (batería):** el widget solo se actualiza si
  cambia algo visible (canción, play/pausa, favorito, colores,
  cola) — ya no cada 5 s por el avance del tiempo.
- **Cola:** el scroll a la canción actual se aplica medio segundo
  después de actualizar (antes se perdía porque llegaba antes que
  los datos).
- **Notificación:** deslizarla para ocultarla la pausa (no
  borra la canción ni la cola).
- Corrección propia: se limpió una variable sin uso que dejó el
  parche en Kotlin.
- Verificado: 0 recursos rotos y 0 infos nuevos (diff completo).
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-widgets-estables.patch`,
revisado y aplicado):**

- **El widget ya no se queda vacío al parar:** conserva la última
  canción y su carátula (los botones funcionan igual con la app
  cerrada, así que no hace falta el estado vacío).
- **Carátulas más seguras:** se guardan fuera del caché (donde
  el sistema las podía borrar) con más margen (200 en vez de 20);
  si una canción no tiene imagen se reintenta hasta 3 veces y
  mientras se reutiliza la última buena.
- **Cola sin límite de verdad:** la lista completa ahora viaja en
  un archivo (SharedPreferences tiene tamaño máximo y la cola no
  lo tiene) — corrección propia: también se hizo el lado nativo
  que leía ese archivo, sin él la cola habría salido vacía.
- **Reacción más rápida:** si el motor ya estaba corriendo, el
  toque en el widget manda la orden al momento en vez de esperar.
- **Favorito desde el widget:** ahora funciona también sin
  canción «en curso» en el reproductor.
- Incluido de referencia: `test/Musicolet/` (APK sin fallos de
  widget) para comparar si algo se ve raro.
- Verificado: 0 recursos rotos y 0 infos nuevos (diff completo).
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-widgets-fallas.patch` +
análisis `widgets_musicolet_vs_audirep.md`, revisado y aplicado):**

- **Carátulas que no fallan al arrancar desde el widget:** si
  Android no deja consultar sus miniaturas (on_audio_query solo
  funciona con la app abierta), se usa la imagen incrustada del
  archivo o la miniatura del sistema; en biblioteca, las que
  fallen se piden otra vez al volver a la app.
- **Sin texto blanco:** las filas de la cola usan ahora los
  mismos colores que el fondo recién dibujado.
- **Cola parada en la actual:** el salto va en el redibujado
  principal (como Musicolet) y se repite cuando las filas nuevas
  ya cargaron.
- **Más fluido:** los toques seguidos se agrupan (120 ms) y solo
  se redibuja lo que cambia de verdad; la carátula y los colores
  se guardan en caché.
- **Limpieza:** código sin uso eliminado (verificado que nadie
  lo llamaba).
- **Pendiente (señalado en el análisis):** el arranque en frío
  tras quitar la notificación en pausa.
- Verificado: 0 recursos rotos y 0 infos nuevos (diff completo).
  Validación: **94 issues** ✓ → **199/199** ✓ → **sin build hasta
  que se ordene**.

**Actualización posterior (parche `audirep-fix-escaneo-sin-actividad.patch`,
revisado y aplicado):**

- **Escaneo sin Activity:** si un widget arranca la app en
  segundo plano (sin pantalla), el escaneo ya no se lanza a
  ciegas — espera a que haya actividad real (una Activity) y
  escanea en cuanto el usuario abre la app.
- **Por qué fallaba:** sin Activity, `on_audio_query` revienta
  («lateinit property context») y no se pueden pedir permisos.
- **Verificado:** 0 recursos rotos y 0 infos nuevos (solo
  desplazamiento de línea). Validación: **94 issues** ✓ →
  **199/199** ✓ → **sin build hasta que se ordene**.

**Actualización posterior (parche `audirep-splash-ecualizador.patch`,
revisado y aplicado):**

- **Pantalla de arranque nueva:** al abrir la app se ve un
  «splash» con el nombre AudiRep y barras de ecualizador
  animadas (con los colores del tema) mientras arrancan los
  servicios de audio — antes la app se quedaba en negro hasta
  que todo estaba listo.
- **Arranque más ágil:** los servicios corren en paralelo a la
  pantalla; si hay biblioteca guardada, el splash se quita en
  cuanto se puede entrar y el resto sigue cargando dentro.
- **Nunca se queda trabado:** cada fase tiene su tiempo máximo
  (y sin reloj cuando se espera a que se abra la app desde un
  widget); si algo falla o se deniega el permiso, también se
  cierra.
- **Respeta «quitar animaciones»:** con esa opción del sistema
  las barras quedan quietas.
- **Tests nuevos:** 2 (cierra solo si se traba / sin pantalla no
  corre el reloj).
- Verificado: 0 recursos rotos y 0 infos nuevos (diff
  normalizado). Validación: **94 issues** ✓ → **201/201** ✓ →
  **sin build hasta que se ordene**.

**Actualización posterior (parche `audirep-cancion-actual.patch`,
revisado y aplicado):**

- **La canción que suena se marca en todas las listas:** fondo
  teñido con el color del tema y texto en el acento, en
  Biblioteca, Favoritos, álbumes/carpetas, playlists y
  Búsqueda.
- **Ecualizador en la carátula:** encima de la carátula de la
  canción actual aparecen 3 barritas que se mueven mientras
  suena (quietas en pausa y si el sistema pide quitar
  animaciones).
- **La lista va a la canción actual:** al abrir una lista se
  centra en lo que está sonando; si cambia de canción y la nueva
  queda fuera de vista, la lista la sigue sola (sin molestar si
  estás arrastrando o seleccionando); si se sale, aparece un
  botón para volver a ella.
- En Búsqueda no: los resultados se leen desde el principio.
- Verificado: imports cuadrados y margenes de lista correctos;
  0 infos nuevos. Validación: **94 issues** ✓ → **201/201** ✓ →
  **sin build hasta que se ordene**.
