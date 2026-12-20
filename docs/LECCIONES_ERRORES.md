# Lecciones aprendidas — AudiRep

Errores, fallas y malas prácticas encontrados durante el desarrollo, con su
causa raíz y cómo evitarlos. Documentado para no recaer.

Última actualización: 2026-12-20 (fase 1 de widgets de pantalla de inicio)

> El procedimiento ejecutable paso a paso (comandos, tamaño esperado, triage
> de fallos) está en [VERIFICACION_POST_BUILD.md](VERIFICACION_POST_BUILD.md).

---

## 1. Build de Android / APK (los más graves)

### 1.1 APK release sin librerías nativas (.so) — app crashea al abrir

- **Síntoma:** APKs de 2.3–5.0 MB en vez de ~20 MB; al inspeccionar el ZIP
  no había carpeta `lib/` (sin `libflutter.so`, `libapp.so`).
- **Causa raíz:** una tarea `stripReleaseDebugSymbols` deshabilitada como
  workaround de una carrera con Gradle. En AGP 9 el empaquetado lee las libs
  nativas de la salida de ESA tarea (`stripped_native_libs/`); al
  deshabilitarla, el build "tenía éxito" pero el APK salía sin `.so`.
- **Lección:** un build exitoso NO prueba que el APK sea funcional.
  **Siempre verificar el contenido del APK** tras builds de release:
  ```powershell
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $zip = [System.IO.Compression.ZipFile]::OpenRead("app-arm64-v8a-release.apk")
  $zip.Entries | Where-Object { $_.FullName -like "*.so" } | Select-Object FullName, Length
  $zip.Dispose()
  ```
- **Regla:** jamás deshabilitar tareas de AGP sin comprobar de dónde lee el
  empaquetado sus entradas.

### 1.2 Carrera Gradle 9 + AGP 9 en stripReleaseDebugSymbols

- **Síntoma:** `Failed to create MD5 hash for file '...libflutter.so.temp-stream-*'
  as it does not exist` / `Cannot access output property 'outputDir'`.
  Determinista, incluso con `flutter clean`.
- **Causa:** AGP 9.0.1 renombra archivos `.temp-stream-*` durante la ejecución
  de la tarea mientras Gradle 9.1 intenta hashear sus outputs.
- **Soluciones intentadas y por qué fallan:**
  | Intento | Resultado |
  |---|---|
  | `enabled = false` | Build pasa, pero APK sin `.so` (roto, ver 1.1) |
  | `doNotTrackState()` | Falla: la tarea usa `InputChanges`, que exige tracking |
  | Build limpio | Falla igual (la carrera no es estado sucio) |
- **Solución aplicada:** deshabilitar las tareas de AGP y registrar
  `stripNativeLibsManually` en `android/app/build.gradle.kts`, que copia
  `merged_native_libs` y ejecuta `llvm-strip --strip-unneeded` (NDK) hacia el
  mismo directorio que lee el empaquetado; `package*Release` hace
  `dependsOn` de esa tarea.
- **Lección:** si Gradle sugiere `doNotTrackState()`, verificar antes si la
  tarea usa `InputChanges` (no funcionará). Reemplazar la tarea completa en
  vez de deshabilitarla si su output es dependencia de aguas abajo.

### 1.3 Debug APK de 1.31 GB

- **Causa:** `keepDebugSymbols` estaba en el bloque `packaging {}` global,
  aplicándose a todos los build types.
- **Solución:** quitarlo; solo deshabilitar `stripReleaseDebugSymbols` para
  release si hace falta.
- **Lección:** cualquier opción dentro de `packaging {}` sin `buildTypes`
  específico aplica a debug Y release.

### 1.4 Pantalla gris al abrir la app

- **Causa:** falta `ProviderScope` en `main.dart` — los `ConsumerWidget`
  requieren un ancestro con scope; sin él la UI no construye nada.
- **Lección:** al usar Riverpod, el `ProviderScope` es obligatorio en la raíz.
  También añadir `runZonedGuarded` + `FlutterError.onError` para diagnosticar.

### 1.5 "Database is locked" en runtime

- **Causa:** `NativeDatabase.createInBackground` generaba conflicto de acceso.
- **Solución:** usar `NativeDatabase` directo.
- **Lección:** con drift en Android, probar en dispositivo el acceso
  concurrente; si hay locks, revisar el modo de apertura.

### 1.6 `java.util.Properties` no resuelve en Gradle Kotlin DSL

- **Síntoma:** `Unresolved reference 'util'` en `build.gradle.kts`.
- **Causa:** en scripts de Gradle, `java` resuelve a la extensión del plugin
  `java {}`, no al paquete.
- **Solución:** parsear `local.properties` a mano (`readLines` +
  `substringAfter`) o `import java.util.Properties` al inicio del archivo
  (antes de `plugins {}`).
- **Lección:** en `.gradle.kts`, los FQNs de `java.*` pueden chocar con
  extensiones homónimas; usar imports al inicio del script.

### 1.7 `on_audio_query_android` requiere parche del pub cache

- El paquete en el cache trae `namespace`, `compileSdk 36` y JVM 11 mal
  configurados. Se parcheó a mano, pero **se revierte si `pub get` regenera
  el cache**. Si el build falla por ese paquete, reaplicar el parche.

### 1.8 build_runner debe correr DOS veces

- Tras cambiar tablas/DAO de drift, correr `dart run build_runner build
  --delete-conflicting-outputs` dos veces (una genera las tablas, otra los
  métodos nuevos). Si falla con tipos no generados, no es error del código:
  es el orden del codegen.

### 1.9 Migración de BD olvidada = crash en instalaciones existentes

- Al añadir tablas/columnas (favoritos, playlists) la `schemaVersion` subió a
  2 con migración. Sin ella, quien tuviera v1 instalada crasheaba al abrir.
- **Lección:** todo cambio de esquema drift DEBE incluir `schemaVersion` +
  `MigrationStrategy`; probar upgrade desde una BD vieja, no solo instalación
  limpia.

---

## 2. Bugs funcionales

### 2.1 `play()` usaba `setAsset` en vez de `setFilePath`

- `setAsset` es para archivos empaquetados en la app; la música del
  dispositivo necesita `setFilePath`. La reproducción directa fallaba.
- Hoy: `setFilePath` con fallback a `setAsset` + `File(song.data).exists()`
  previo y `errorMessage` visible en la UI (SnackBar).

### 2.2 Permisos siempre devolvían `true`

- `PermissionsService` estaba hardcodeado a `return true` "para desarrollo":
  la app nunca pidió permisos reales.
- Hoy: `permission_handler` real (`Permission.audio` en API 33+,
  `Permission.storage` en anteriores vía `getSdkInt` nativo), con diálogo de
  "Permiso requerido" → `openAppSettings()` cuando está permanentemente
  denegado, y estado de UI `_permissionGranted == false` con botón
  "Permitir acceso".
- **Lección:** nunca simular permisos en código que llega a release; el
  fallo aparece solo en el dispositivo del usuario.

### 2.3 `Future` de `just_audio.play()` no se completa hasta terminar la canción

- `await _player.play()` bloqueaba el resto del método toda la duración de
  la pista. Debe ser `unawaited(_player.play())`.

### 2.4 Ecualizador/visualizador se enlazaban tarde

- La sesión de audio llega por `androidAudioSessionIdStream`; esperar a que
  termine la carga era incorrecto. Enlazar en cuanto emite el stream.

### 2.5 Efectos nativos acumulados (fuga)

- Equalizer/BassBoost/Virtualizer se re-inicializaban sin liberar los
  anteriores. Añadir `releaseEffects()` antes de reinicializar y `try/catch`
  alrededor de cada efecto nativo (una excepción cerraba la app).

### 2.6 Cola de reproducción inexistente

- `previous()`/`next()` eran TODO vacío y shuffle/repeat eran botones
  inertes. Hoy: cola real (`_queue`/`_queueIndex`), auto-avance al completar,
  "anterior" reinicia si pasaron >3 s, botones deshabilitados cuando no
  aplican.

### 2.7 Búsqueda consultaba la BD en cada tecla

- Sin debounce. Hoy: `Timer` de 300 ms en `onChanged`.

### 2.8 N+1 en playlists

- `getAllPlaylists()` hacía un `COUNT` por playlist. Hoy: un solo
  `customSelect` con `LEFT JOIN ... GROUP BY`.

### 2.9 `MarqueeText`: `late final` tocado por primera vez en `dispose()`

- Síntoma: 2 tests de `mini_player` fallaban con "Looking up a deactivated
  widget's ancestor is unsafe" tras aplicar el parche tanda 6.
- Causa: `late final AnimationController _controller = AnimationController(...)`
  se inicializa de forma perezosa. Si el texto nunca desborda (caso normal:
  cabe en pantalla), ningún método lo toca durante la vida del widget, y
  `dispose()` era su primer acceso: crear el ticker con el elemento ya
  desactivado rompe la búsqueda de antecesores (assert de debug; en release
  sería un cierre potencialmente inestable al desmontar la pantalla).
- Hoy: el controlador se crea en `initState()` (elemento activo) y
  `dispose()` solo lo libera.
- **Lección:** un `late` con inicializador perezosa + `dispose()` que lo
  toca sin garantía de uso previo = crash al desmontar. Inicializar en
  `initState()` o hacer el campo nullable con `?.dispose()`. Los tests de
  widget que desmontan el árbol lo detectan; ejecutarlos siempre después
  de aplicar un parche.

### 2.10 "No se pudo reproducir" al saltar canciones seguidas

- Síntoma: de vez en cuando, al pulsar siguiente/anterior varias veces
  seguidas, salía el aviso `No se pudo reproducir "..."` de `_load`.
- Causa: cada salto lanzaba `setFilePath()` SIN esperar al anterior. Dos
  cargas solapadas sobre el mismo reproductor se pisaban y la que perdía
  lanzaba excepción, que se mostraba como error real (aunque la canción
  correcta llegaba a sonar).
- Hoy (`audio_player_service.dart`): `_load` solo encadena
  (`_loadChain`) y lleva un contador `_loadSeq`. Al entrar a
  `_performLoad` se comprueba `seq != _loadSeq`: una carga vieja se
  descarta SIN tocar estado y SIN escribir mensaje de error; solo la
  última puede avisar. La cadena se reconoce con `onError: (_) {}` para
  que un fallo no frenie la siguiente carga.
- **Lección:** nunca solapar llamadas al mismo reproductor. Toda carga
  debe pasar por una cola/serialización y llevar un número de secuencia
  para que las obsoletas se callen.

### 2.11 La notificación no mostraba la carátula propia

- `_loadArt` solo consultaba `AlbumArtService.artwork()` (la incrustada
  en el archivo). Si el usuario había elegido una carátula manual, la
  lista la mostraba y la notificación salía vacía.
- Hoy: `AudiRepAudioHandler.attach()` acepta un `customCover` (función
  `songId -> ruta?`) que pasa `audioPlayerServiceProvider` leyendo
  `customCoversProvider`; `_loadArt` la consulta PRIMERO y solo si no
  existe cae a la incrustada. La caché `notif_art_<id>.jpg` se reescribe
  siempre (antes solo se creaba si no existía, así que un cambio de
  carátula propia no se reflejaba).
- **Lección:** cada pantalla que muestre carátulas (lista, mini
  reproductor, notificación) debe pasar por el MISMO resolver de
  prioridad: propia > incrustada > degradado.

---

## 3. Rendimiento (UI y datos)

### 3.1 Visualizador se reconstruía en cada tick de posición

- `ref.watch(audioPlayerServiceProvider)` completo + stream a ~4 Hz
  reconstruía carátula/header/controles.
- **Solución:** `provider.select()` para `isPlaying`/`currentSong`/`position`,
  barra de progreso como widget aislado (`_ProgressBar`), y
  `createPositionStream(minPeriod: 250ms)`.
- **Lección:** en Flutter, todo `watch` sin `select` en un provider que
  emite frecuentemente reconstruye el subtree completo.

### 3.2 Estilos del visualizador recreados en cada build

- `_getStyle()` creaba `BarsStyle()`/`ParticlesStyle()` nuevos por frame:
  las partículas perdían estado y `shouldRepaint` siempre daba `true`
  (comparación por referencia).
- **Solución:** `late final List<VisualizerStyle>` en el State;
  `RepaintBoundary` alrededor del `CustomPaint`; `shouldRepaint` compara un
  hash de contenido, no referencias.

### 3.3 Ordenamiento con `toLowerCase()` en cada comparación

- `_sortSongs` dentro de `build()` generaba decenas de miles de strings por
  render con bibliotecas grandes.
- **Solución:** campos precalculados `titleLower`/`artistLower`/`albumLower`
  en la entidad `Song` (lazy), y `itemExtent` fijo en `ListView.builder`.

### 3.4 Reagrupación de álbumes/artistas en cada rebuild

- Hoy agrupados una sola vez en `albumGroupsProvider`/`artistGroupsProvider`.

### 3.5 Sombras y colores HSV por fila

- `AlbumArtWidget` pintaba `BoxShadow` y calculaba `HSVColor` por tile;
  convertido a `StatelessWidget` sin `ref` y sin sombra en listas largas.

---

## 4. Flutter / Dart — avisos y deprecaciones

| Problema | Corrección |
|---|---|
| `withOpacity()` deprecado | `withValues(alpha: ...)` |
| `ConsumerWidget` sin usar `ref` | Cambiar a `StatelessWidget` |
| Áreas táctiles < 48 dp | `IconButton`/`InkResponse` con área mínima 48, tooltips |
| `ref.read()` dentro de `dispose()` de un `ConsumerState` | Lanza `Bad state: Cannot use "ref" after the widget was disposed` al finalizar el árbol. Usar el `ref` en `initState` (con `addPostFrameCallback`) o en `build`; nunca en `dispose`. |
| `AppTheme.textPrimary`/`textSecondary` pasaron de `const Color` a getter | Quitar el `const` de TODAS las expresiones que las referencien (si no: `error - Constant expression expected`). Fueron ~230 sitios en 15 archivos; ver 5.6 para la forma automática |
| Tras quitar `const` a mano aparecen cientos de `prefer_const_constructors` | No son errores: se corrigen poniendo `const` solo en las subexpresiones que sí son constantes (`EdgeInsets`, `BorderRadius`, `TextStyle` sin colores dinámicos) |
| Texto/controles con `Colors.white` fijo en pantalla que ahora cambia de tema | Sustituir por `AppTheme.textPrimary` / `AppTheme.textSecondary` y velos por `AppTheme.bgDark.withValues(alpha: ...)`, para que el contraste funcione en claro y en oscuro |
| Test que compara la lista de estilos del visualizador | Cuando se añade un estilo hay que ampliar TAMBIÉN `test/visualizer_settings_test.dart` y `test/visualizer_styles_test.dart`, que comparan contra una lista concreta |
| `onActivityResult` sobrerida devolviendo `Boolean` en una `MainActivity` que extiende `AudioServiceActivity` | `FlutterActivity.onActivityResult` es `protected void` (Kotlin lo ve como `Unit`): el override debe devolver `Unit`, y el "¿fue mío?" se resuelve con un `return` temprano. Compilar con `gradlew compileDebugKotlin` para verlo sin llegar a generar el APK |

---

## 5. Entorno y herramientas (peculiaridades reales de esta máquina)

### 5.1 PowerShell no soporta `&&`

- Encadenar con `;` o ejecutar comandos por separado.

### 5.2 Exit code 1 de `flutter build` NO significa fallo

- PowerShell convierte el stderr de Gradle (warnings) en exit code 1. El
  resultado real está en la salida: buscar `√ Built` / `FAILURE:`.

### 5.3 `flutter analyze` exit code 1 sin errores

- Sucede cuando solo hay infos/deprecaciones; filtrar con
  `Select-String -Pattern "\berror\b"`.

### 5.4 Gradle directo necesita JAVA_HOME

- `$env:JAVA_HOME = "C:\Program Files\Java\jdk-17.0.5"` para invocar
  `gradle.bat` fuera de `flutter build`.

### 5.5 Parches de Git de revisiones externas

- Aplicar con `git apply --check` primero, luego `git am`; después siempre
  `flutter pub get` → `build_runner` (si hay tablas) → `flutter analyze` →
  `flutter test`.

### 5.7 `Gradle build daemon disappeared unexpectedly` = OOM de la JVM

- Síntoma: `flutter build apk` muere a mitad con
  `Gradle build daemon disappeared unexpectedly` y exit `0xC0000409`
  (o `1`), dejando un `android/hs_err_pidXXXX.log`.
- El volcado decía textual:
  `There is insufficient memory for the Java Runtime Environment to
  continue. Native memory allocation (malloc) failed`. Esta máquina tiene
  **3.8 GB de RAM** y el `gradle.properties` venía con `-Xmx4G`: la heap
  pedía más que la memoria total.
- Corrección en `android/gradle.properties`:
  `-Xmx1536m -XX:MaxMetaspaceSize=512m`, más `org.gradle.workers.max=1`
  y `org.gradle.parallel=false` para que no haya varios procesos a la vez.
- Después de tocar esos valores hay que parar los daemons viejos:
  `gradlew.bat --stop` (si no, sigue corriendo el que tenía la heap vieja).
- Borrar siempre los `hs_err_pid*.log` y `replay_pid*.log` que deje el
  crash: son volcados de cientos de KB que no van al repositorio.
- El primer intento de build (`-1073740791`) falló ANTES de compilar
  código: si un build revienta enseguida y con ese código de error, mirar
  memoria antes de sospechar del proyecto.

### 5.6 Quitar `const` en masa cuando una constante pasa a ser getter

Cuando un color deja de ser `const Color(...)` para convertirse en un getter
(`static Color get textPrimary => ...`), TODA expresión `const` que lo
referencie deja de ser constante y el analizador la marca como error
(`Constant expression expected`). A mano son cientos de sitios.

- Script usado en la tanda 7: `strip_const.py` (en
  `%TEMP%\opencode\`). Recorre `lib/` y `test/`, enmascara comentarios y
  cadenas, localiza cada `const` cuyo alcance contiene
  `AppTheme.textPrimary|textSecondary` y lo borra conservando la
  indentación de la línea.
- Ojo con dos detalles del enfoque:
  - El `const` puede ser anterior al identificador
    (`const TextStyle(color: AppTheme.textPrimary)`), así que hay que
    calcular el alcance hacia delante (hasta el `)` balanceado o el `;`).
  - Nunca tocar los `const` de `EdgeInsets`, `BorderRadius`, iconos, etc.:
    siguen siendo válidos y el analizador vuelve a pedirlos
    (`prefer_const_constructors`, solo info).
- Verificar siempre con `flutter analyze` filtrando solo `error` y
  `warning`: los `info` de estilo no bloquean.

### 5.8 `SemanticsFlag` no sale de `material.dart`

- `flutter analyze` marcaba `Undefined name 'SemanticsFlag'` en un test
  aunque se importara `material.dart` y `flutter_test`.
- Viene de `dart:ui`; en tests hay que añadir
  `import 'package:flutter/rendering.dart';` (o `dart:ui`).
- OJO en cascada: ese mismo error hizo que el frontend Dart compartido
  revienta ("The Dart compiler exited unexpectedly") y OTRO test
  (`audio_handler_test.dart`) apareciera como `loading ... [E]` sin
  mostrar ningún error propio. Si un test falla en "loading", mirar
  PRIMERO los errores de compilación del resto de tests antes de
  sospechar de ese archivo.

### 5.9 Renombrar o borrar una función: barrer usos antes

- Se cambió `nextOrder()` por `defaultOrder()`/`flipOrder()` y
  `flutter analyze` devolvió 2 `undefined_method` en archivos que no se
  tocaban (`library_screen.dart`, `favorites_filter.dart`).
- No es un error grave, pero el cambio de firma SIEMPRE debe ir
  acompañado de un barrido: `grep -r "nombreAntiguo" lib test` antes de
  dar por cerrado el cambio.

### 5.10 Fallo transitorio de `stripNativeLibsManually` ("temp-stream" inexistente)

- El primer build de la tanda 8 falló en `:app:stripNativeLibsManually`:
  `Cannot access output property '$1' ... Failed to create MD5 hash for file
  '...\stripReleaseDebugSymbols\out\lib\x86_64\libsqlite3.so.temp-stream-8a8a52'
  as it does not exist.`
- El nombre `.temp-stream-*` es un resto del strip de AGP (ver la cabecera de
  `android/app/build.gradle.kts`); Gradle 9 intentó hashear el directorio de
  salida de NUESTRA tarea y ese archivo ya no estaba.
- Tras el fallo no quedaba ningún `.temp-stream` en `build/`, y **repetir el
  mismo build sin limpiar nada terminó bien** (82 s, 3 APKs correctos).
- Orden de actuación si vuelve a aparecer: (1) reintentar; (2) si insiste,
  borrar `build\app\intermediates\stripped_native_libs` y reconstruir; (3)
  `flutter clean` como último recurso; (4) mirar RAM libre (máquina de
  3.8 GB: si quedó un daemon de un build anterior, `gradlew.bat --stop`).
- **Lección:** es un error de estado/hasheo, no de código: NO editar el
  workaround de strip por un fallo puntual; reintentar primero y solo
  limpiar si se repite.

### 5.11 `aapt` no emite NADA en esta máquina (verificar versión con `apkanalyzer`)

- `C:\...\Sdk\build-tools\36.0.0\aapt.exe dump badging <apk>` devuelve
  EXIT=0 y **cero líneas** (igual que `aapt version` y `aapt list`): el
  binario sale "vacío", sin mensaje de error. No sirve para verificar la
  versión en el checklist (§6, paso 8).
- Alternativa que SÍ funciona:
  `C:\...\Sdk\cmdline-tools\latest\bin\apkanalyzer.bat manifest print <apk>`
  (es `.bat`, NO `.exe`), y **hay que fijar `$env:JAVA_HOME`** a
  `C:\Program Files\Java\jdk-17.0.5` ANTES: sin Java el `.bat` también
  devuelve nada. Con eso imprime el XML del manifiesto, de donde salen
  `versionCode`/`versionName`.
- Mientras tanto, `android/local.properties` (`flutter.versionName`/
  `flutter.versionCode`) y el manifiesto fusionado de
  `build\app\intermediates\merged_manifest\release\` sí responden bien.
- **Lección:** en esta máquina, para leer la versión de un APK usar
  `apkanalyzer.bat` + `JAVA_HOME`; no asumir que `aapt` "no encontró el
  APK" cuando en realidad es el binario el que no imprime.
- **Actualización 2026-12-20:** la causa raíz de ese silencio estaba en que
  el binario estaba **alterado** (ver §11.1): `aapt`, `aapt2` y `zipalign`
  devolvían exit 0 con cero salida. Tras reinstalar `build-tools;35.0.0` y
  `36.0.0` con el SDK manager, `aapt2 version` SÍ imprime
  (`Android Asset Packaging Tool 2.19/2.20`). El consejo de `apkanalyzer.bat`
  sigue siendo válido.

### 5.12 En PowerShell, `$var_...` se lee como la variable `var_`

- Al archivar los APKs con nombre dinámico, `"AudiRep_$ver_$abi.apk"` NO
  escribió la versión: PowerShell lee `$ver_` (el guion bajo es válido en
  nombres de variable) como una variable inexistente → cadena vacía, y el
  archivo salió `AudiRep_arm64-v8a.apk` en vez de
  `AudiRep_2.1.0_arm64-v8a.apk`.
- Corrección: delimitar con llaves → `"AudiRep_${ver}_$abi.apk"`.
- **Lección:** en interpolación de cadenas, si justo después del nombre de
  una variable hay un guion bajo, envolver en `${...}`; y verificar SIEMPRE
  el resultado con `Get-ChildItem` cuando se generan nombres dinámicos.

### 5.13 `Java heap space` en JetifyTransform = RAM libre insuficiente

- `gradlew compileDebugKotlin` falló con `Execution failed for
  JetifyTransform ... > Java heap space` al transformar los JARs de
  `io.flutter:*_debug`. No es código: la máquina tenía **0.4 GB libres**
  de 3.8 GB (el daemon de Gradle + Discord + opencode comían la RAM).
- Solución: `gradlew.bat --stop`, esperar ~15 s a que el proceso Java
  libere su Working Set (comprobar con
  `(Get-Process java | Measure-Object).Count` y
  `Win32_OperatingSystem.FreePhysicalMemory`) y reintentar con ≥1 GB
  libre → BUILD SUCCESSFUL.
- **Lección:** antes de un build que falle con `Java heap space` (o
  `daemon disappeared`, §5.7), parar el daemon y verificar RAM libre; NO
  subir el `-Xmx` (el límite de 1536 m existe por los 3.8 GB totales).
  Matar la RAM libre con `--stop` + espera es el arreglo correcto.

---

## 6. Checklist antes de dar un APK por bueno

> Versión con comandos y resultados esperados en
> [VERIFICACION_POST_BUILD.md](VERIFICACION_POST_BUILD.md) §1–§4.

1. `flutter analyze` → 0 errores
2. `flutter test` → todos pasan
3. `flutter build apk --release --split-per-abi` → `√ Built`
4. **Inspeccionar el ZIP:** debe tener `lib/<abi>/libflutter.so` y `libapp.so`
   (ver 1.1)
5. Tamaño esperado ~20–25 MB por ABI (2–5 MB = roto; >60 MB = sin strip)
6. Instalar en dispositivo físico y probar: arranque, escaneo, reproducción,
   cola, MiniPlayer, favoritos/playlists, rendimiento al desplazar
7. Release con minify: probar SIEMPRE en dispositivo antes de publicar
   (R8 puede romper reflection nativa solo en release)
8. Comprobar la versión: `flutter.versionName`/`flutter.versionCode` en
   `android/local.properties` y el `versionName` del manifiesto fusionado
   (`build\app\intermediates\merged_manifest\release\processReleaseMainManifest\AndroidManifest.xml`).
   Con `--split-per-abi` cada APK lleva un `versionCode` distinto sumando
   1000 por índice de ABI (1xxx armeabi-v7a, 2xxx arm64-v8a, 4xxx x86_64):
   es comportamiento normal de Flutter, no un fallo.
9. **Archivar:** crear (si no existe)
   `C:\dev\AudiRep_Apk_Versions\<versionName>\` y COPIAR ahí los tres APKs
   renombrados `AudiRep_<versionName>_<abi>.apk` (p. ej.
   `AudiRep_2.1.0_arm64-v8a.apk`). Los de `build\app\outputs\flutter-apk\`
   se quedan donde están; el archivo acumula una subcarpeta por versión.
   Ver 5.12 para el detalle de nombres dinámicos en PowerShell.

---

## 7. Pendientes conocidos (de análisis de código)

- `AudioService.init` + `AudioServiceActivity` para reproducción en
  background con notificación.
- Índices en BD (`title`, `artist`, `album`, `isFavorite`, `dateAdded`);
  FTS5 para búsqueda si >10k canciones.
- `PRAGMA journal_mode=WAL` (ya activo desde schema v2 — verificar en
  dispositivo que no reproduzca el antiguo "database is locked").
- Paginación con `watch()` de Drift (streams reactivos) en vez de recargar
  listas completas.
- Caché de carátulas reales con `cacheWidth` reducido.
- Firma release con keystore propio (hoy usa debug) y `applicationId` fuera
  de `com.example` antes de Play Store.

---

## 8. Tanda 8: selectores, hojas y estructura de la UI

### 8.1 Hoja inferior cortada a media pantalla

- `showSleepTimerSheet` usaba `backgroundColor` + `shape` propios del
  `showModalBottomSheet`; con eso la hoja se limitaba a media pantalla y
  las últimas opciones (45m/60m/90m) quedaban fuera.
- Solución que sí funciona (la misma que ya usaba la hoja de detalle):
  `backgroundColor: Colors.transparent` + `isScrollControlled: true` +
  `useSafeArea: true`, y el redondeado y el color van en el CONTENIDO,
  dentro de un `SafeArea(top: false)` → `ConstrainedBox(maxHeight:
  0.85 * pantalla)` → `SingleChildScrollView`.
- **Lección:** el `shape`/`backgroundColor` del propio
  `showModalBottomSheet` compite con el alto del contenido; para hojas
  con tope y desplazamiento, transparentes y con la forma pintada
  dentro.

### 8.2 Arrastrar para cerrar no funciona con una lista dentro

- La hoja de detalle solo se cerraba con el botón atrás: el
  `enableDrag: true` nativo pierde el gesto vertical contra el
  `SingleChildScrollView` interior (la lista se queda en su tope y no
  pasa nada).
- Solución: `enableDrag: false` en el `showModalBottomSheet` + un
  `Listener` envolviendo la hoja. `Listener` escucha el puntero SIN
  entrar en la arena de gestos, así que gana aunque la lista reclame el
  arrastre. Solo traduce la hoja si `scrollController.offset <= 0.5`
  (lista arriba) y la arrastre hacia abajo; al soltar, si superó 120 px
  cierra, si no vuelve suave con `AnimatedContainer(transform: ...,
  duration: _dragging ? Duration.zero : 220ms)`.
- **Lección:** para arrastre de cierre sobre contenido desplazable, usar
  `Listener` (puntero bruto) en vez de `GestureDetector`, y condicionar
  al offset del scroll.

### 8.3 Envolver un widget en más niveles olvida un paréntesis

- Al meter `Container` dentro de `Listener` + `AnimatedContainer` se
  añadieron dos aperturas y solo un cierre: `error - Expected to find ')'`
  apuntando a la línea FINAL del archivo (la del `);` del `build`), que
  confunde porque el fallo real está en el cierre del medio.
- **Lección:** al envolver bloques grandes, contar niveles antes y
  después (o dejar que el analizador diga la línea y volver a leer el
  final del método). Verificar con `flutter analyze` en cuanto cambia el
  esqueleto de un widget largo.

### 8.4 Selectores con aspecto distinto por pantalla

- `Modo`, `Pantalla completa`, preajustes del ecualizador y los filtros
  de búsqueda usaban `ChoiceChip`/pills hechos a mano con radios,
  rellenos y pesos distintos: misma función, cuatro aspectos.
- Hoy existe UN widget: `lib/core/widgets/choice_button.dart`
  (`ChoiceButton`), con icono opcional, relleno de `AppTheme.primary`
  cuando está elegido, borde sutil cuando no, opacidad 0.45 si está
  deshabilitado y `Semantics(button/selected/enabled)` incluido.
- La dirección de orden (arriba/abajo) también es un control único:
  botón con flecha junto al campo de orden, en Biblioteca y en
  Favoritos, en vez de "tocar dos veces el mismo criterio".
- **Lección:** todo selector de opciones simples de la app pasa por
  `ChoiceButton` o por el botón de flecha de dirección; no crear estilos
  nuevos por pantalla.

### 8.5 Se quitó la vista de cuadrícula

- Se eliminó `_isGridView`, `_SongGridTile`, el segmento `Cuadrícula` y
  la persistencia `library.view`. Al borrar una opción de UI, barrer:
  estados, parámetros de widgets (`_SongsTab` ya no recibe
  `isGridView`), claves de preferencias y tests.
- La clave `library.view` queda huérfana en preferencias del usuario; se
  ignora sin romper nada (nunca se lee).

---

## 9. Tanda 9: menús de orden y carátula de la notificación

### 9.1 El menú "Ordenar por" seguía cortado (Biblioteca y Favoritos)

- En tanda 8 (§8.1) se arregló la hoja del temporizador con el patrón
  transparente + `ConstrainedBox`, pero la hoja de Biblioteca seguía con
  `backgroundColor` propio + `showDragHandle` + `SingleChildScrollView`,
  así que "Duración" quedaba recortada en el borde inferior (captura
  4:08). Y Favoritos ni siquiera usaba una hoja: era un `PopupMenuButton`
  flotante, que con tamaño de letra grande se salía de la pantalla
  (captura 4:09).
- Hoy hay UNA sola hoja compartida: `lib/features/library/sort_sheet.dart`
  (`showSortSheet(context, current, onSelected)`), con el patrón que sí
  funciona (fondo transparente + `SafeArea(top: false)` → `ConstrainedBox(
  0.85 * pantalla)` → `SingleChildScrollView`) y los cuatro criterios como
  `ChoiceButton` dentro de un `Wrap` (compactos: caben sin desplazar en
  cualquier tamaño de letra). Biblioteca y Favoritos la abren desde su
  botón de orden; Favoritos perdió el popup flotante y la flecha suelta
  (la dirección ahora va dentro de la hoja). La hoja conserva su propio
  estado local (`var selected`) para repintarse sin reabrir.
- **Lección:** aplicar el patrón de una hoja "que funciona" a UNA pantalla
  no garantiza que las demás estén bien: barrer TODOS los sitios que
  muestren el mismo tipo de menú y unificarlos en una función compartida.
  Un `PopupMenuButton` flotante es un widget distinto con su propio
  recorte: no asumir que "menú de orden" = la hoja ya arreglada.

### 9.2 La carátula de la notificación se veía pixelada

- `_loadArt` pedía la incrustada a 400 px; la notificación (estilo media
  de Android 12+) estira la imagen a TODO el ancho de la tarjeta, así que
  400 px salía borrosa (captura 4:09).
- Además el nombre del archivo era fijo (`notif_art_<id>.jpg`): tanto
  `artBitmapCache` de audio_service como el propio sistema Android
  cachean el bitmap POR URI, así que aunque el archivo se reescribiera
  seguía mostrándose la PRIMERA imagen decodificada. Si el usuario cambió
  de la incrustada a una carátula propia (o al revés), la notificación no
  se actualizaba.
- La carátula propia se leía tal cual: puede ser una foto de 3000 px, y
  decodificarla entera para la notificación gastaba decenas de MB de
  bitmap en memoria.
- Hoy:
  1. `artwork(id, 1200)` en vez de 400 (mismo tamaño que el reproductor).
  2. Nombre con huella del CONTENIDO (`notif_art_<id>_<fnv1a>.jpg`): si
     cambia la imagen cambia la URI y se vuelve a decodificar; las viejas
     las borra `_pruneArtCache`.
  3. `AlbumArtService.normalize(bytes, 1200)` (nativo `normalizeArtwork`)
     reduce lo que supere 1200 px y devuelve el original SIN recomprimir
     si ya cabe; así una carátula propia enorme no satura la memoria y
     ninguna imagen queda pequeña.
- **Lección:** la notificación es un lienzo distinto del reproductor
  (escala a todo el ancho): pedir la carátula al MISMO tamaño en que se
  mostrará grande. Y al servir una imagen por URI a un sistema que cachea
  por esa URI, el nombre debe cambiar cuando cambia el CONTENIDO, no solo
  cuando cambia la canción.

### 9.3 `SemanticsFlag` no sale de `material.dart` (otra vez)

- Al testear el estado seleccionado de un chip con
  `tester.getSemantics(...).hasFlag(SemanticsFlag.isSelected)` apareció
  `error - Undefined name 'SemanticsFlag'` (ver §5.8). La vía limpia en
  tests es leer la propiedad pública del propio widget
  (`ChoiceButton.selected` vía `find.ancestor`), que además no depende de
  flags de accesibilidad.
- **Lección:** para aserciones de estado en tests, preferir la propiedad
  pública del widget bajo prueba antes que reconstruir el estado desde
  la capa de semántica.

---

## 10. Tanda 10: orden por playlist, detalle de álbum/artista y MiniPlayer cortado

### 10.1 El detalle de playlist no se podía ordenar (y cada playlist debe guardar el suyo)

- El detalle de playlist listaba las canciones en el orden crudo del
  repositorio, sin botón de orden, mientras Favoritos y Biblioteca ya
  tenían la hoja compartida `showSortSheet`.
- Se creó `playlist_sort.dart` con `playlistSortProvider` como
  **family por id** (`playlist.sort.<id>`), espejo exacto de
  `favoritesSortProvider`: carga asíncrona con guarda `_touched`,
  tolerancia a valores corruptos y guardado en `select()`.
- Ojo con los índices: la lista que se pinta (`visible = sortSongs(...)`)
  es la que debe entrar a `playSongFromQueue` y a `_buildSongList`; si se
  ordena solo para pintar y se reproduce `_songs` crudo, tocar la tercera
  fila reproduciría otra canción. El "Reproducir todo" de la cabecera
  también usa `visible`.
- **Lección:** al añadir orden a una lista ya existente, derivar SIEMPRE
  una única variable `visible` ordenada y usarla en pintado, reproducción
  e índices; y persistir por clave con sufijo (id) cuando cada instancia
  (playlist) tiene memoria propia.

### 10.2 Álbumes y Artistas reproducían a ciegas en vez de abrir la lista

- El tap en una fila de Álbumes/Artistas ejecutaba
  `playSongFromQueue(..., 0)` y abría el visualizador: no había forma de
  ver qué contiene la colección, y el icono de play era decorativo (el
  tap hacía lo mismo).
- Nueva pantalla `CollectionSongsScreen` (mismo patrón que
  `FolderSongsScreen`: cabecera con volver, "Reproducir"/"Aleatorio",
  lista con carátula y `SongDetailSheet` en long-press, y
  `MiniPlayer` abajo). Los tabs empujan esta pantalla y el icono de fila
  cambió a `chevron_right_rounded` en `textSecondary` (indica navegación,
  no reproducción).
- **Lección:** un icono de play en una fila que en realidad navega
  (o al revés) es una señal de UX contradictoria; el icono debe decir lo
  que hace el tap. Pantallas de detalle de colección: reutilizar el
  patrón existente en vez de duplicar la lógica de reproducción.

### 10.3 El MiniPlayer quedaba cortado en pantallas sin navegación inferior

- En Carpetas (y en el nuevo detalle de álbum/artista) el `MiniPlayer`
  salía solo en `bottomNavigationBar`: solo asomaba la línea roja de
  progreso y la esquina de la carátula; título y botones quedaban detrás
  de la barra de navegación del sistema.
- Causa (Flutter `scaffold.dart`): el slot `bottomNavigationBar` se ancla
  al fondo físico (`bottom = size.height`) con `removeBottomPadding:
  false`, o sea **el widget recibe el padding del sistema y debe
  cuidarlo él solo**. En Biblioteca no se notaba porque debajo del
  MiniPlayer va `NavigationBar`, que envuelve su contenido en su propio
  `SafeArea` (línea 291 de `navigation_bar.dart`) y por eso "despeja".
- Corrección en dos partes:
  1. `MiniPlayer` envuelve su contenido en `SafeArea(top: false)` DENTRO
     del `Material(color: navDark)` para que el hueco del sistema se pinte
     del mismo color de barra (sin costura con el fondo de la pantalla).
  2. En `_buildBottomNav` de Biblioteca se envuelve con
     `MediaQuery.removePadding(removeBottom: true)`: ahí la navegación de
     abajo ya despeja el inset, y sin esto el MiniPlayer sumaría OTRO
     hueco del mismo color encima de `NavigationBar`.
- **Lección:** todo widget usado como `bottomNavigationBar` debe
  despejar la barra del sistema él mismo (o quedar por encima de otro que
  lo haga); comprobar el caso "widget único" y el caso "apilado con
  navegación", porque el arreglo de uno estropea el otro.

---

## 11. Tanda 11: widgets de pantalla de inicio y binarios del SDK/NDK alterados (2026-12-20)

Contexto: fase 1 de widgets (puente `lib/features/widget/widget_bridge.dart`,
provider Kotlin `AudiRepWidgetProvider`, layouts `widget_w1/w3/empty`,
drawables `wg_*`, tests `test/home_widgets_test.dart`). El código era correcto
desde el primer `flutter analyze`/`flutter test` en verde; **el build estaba
roto por el entorno**, y el tiempo de diagnóstico se llevó la mayor parte de
la sesión. Todo lo de esta sección sirve para no repetirlo.

### 11.1 El build moría en CMake: `reply was not a directory` → el `cmake` del SDK no ejecutaba

- **Síntoma:** `:app:configureCMakeDebug[arm64-v8a] > ...\build\.cxx\...\
  .cmake\api\v1\reply was not a directory` y
  `There was an error parsing CMake File API result. Please open a bug...`.
  Gradle decía `Successfully started process ...cmake.exe` y
  `Received process result: 0`, pero la carpeta `reply` jamás aparecía
  (solo `query/`), sin `CMakeCache.txt` ni `CMakeConfigureLog.yaml`.
- **Causa raíz:** el `cmake.exe` del SDK **arrancaba y salía 0 sin hacer
  nada**: `cmake -E sleep 5` tardaba **11 ms** (debe ser ~5000), `cmake -E
  touch f` no creaba nada y `--version` no imprimía. La cabecera PE no era
  la de un binario normal: subsistema **2 (GUI)**, `dllChar = 0x0000` (sin
  ASLR/NX), secciones `CODE/DATA/BSS/.idata/.tls/.rdata/.reloc/.rsrc` que
  describen solo 41 KB de un fichero de 9,8 MB.
- **Alcance (¡no era solo cmake!):** `adb`, `aapt`, `aapt2`, `zipalign`,
  `aidl`, `dexdump`... también devolvían exit 0 con **cero salida**. Por eso
  §5.11 (`aapt` no imprime) estaba documentado como "peculiaridad": era este
  mismo problema. Fecha de alteración distinta por paquete (adb 25/07,
  build-tools 10/07 y 07/10, cmake 14/12), es decir, algo recurrente, no un
  fallo puntual de descarga.
- **Solución (la única fiable):** reinstalar el paquete con el SDK manager,
  **desinstalando primero**:
  `sdkmanager --uninstall "cmake;3.22.1"` + `--install "cmake;3.22.1"`.
  ⚠️ Con `--install` solo, si el paquete está marcado como instalado **no
  descarga nada** (primera intento: mismo hash, mismo fallo, salida vacía).
  Tras la descarga fresca: hash distinto, PE normal (subsystem 3,
  `dllChar 0x8160`, `.text/.rdata/...`) y `sleep 3` → 3066 ms.
- **Error de enfoque que no repetir:** el primer diagnóstico se fue por el
  File API de Gradle/AGP y por el código de los widgets (que no se había
  tocado en nada nativo). Regla: si Gradle reporta que un proceso "terminó
  bien" pero sus outputs no existen, **ejecuta ese binario a mano con una
  prueba observable** (`-E sleep N`, `-E touch`, `--version`) antes de mirar
  Gradle, el código o el File API.
- **Lección:** todo esto era PREVIO a los widgets: un build roto por el
  entorno se diagnostica con pruebas de ejecución del toolchain, no con
  `--info` de Gradle (que solo repite que cmake "va bien").

### 11.2 `stripDebugDebugSymbols` fallaba: `llvm-strip` del NDK también alterado

- **Síntoma (idéntico a §1.2 y §5.10):** `Failed to create MD5 hash for
  file '...\libflutter.so.temp-stream-322c6d' as it does not exist` /
  `Cannot access output property 'outputDir'`.
- **Cómo distinguirlo de la carrera Gradle/AGP de §1.2:** probar el binario.
  `llvm-strip --version` → **cero salida**; `llvm-strip --strip-debug` sobre
  un `.txt` → exit **0** y sin mensaje de error (el real aborta con
  "not recognized as a valid object file"). Un binario muerto da el error de
  forma **determinista**; la carrera es intermitente y desaparece al
  reintentar (§5.10).
- **Inventario:** **24 de 46** `.exe` de
  `Sdk\ndk\28.2.13676358\toolchains\llvm\prebuilt\windows-x86_64\bin` con la
  misma cabecera alterada (`llvm-strip`, `llvm-objcopy`, `llvm-readobj`,
  `llvm-symbolizer`, `llvm-profdata`, `clang-format`, `yasm`...), mientras
  `clang`, `ld.lld`, `llvm-nm` y `llvm-ar` estaban sanos.
- **Workaround intermedio (útil solo para validar código):**
  `gradlew :app:assembleDebug -x :app:stripDebugDebugSymbols` → build
  completo en verde y APK instalable para pruebas. ⚠️ Ese APK NO se
  publica (sin strip) — solo sirve para comprobar Kotlin/recursos.
- **Solución:** `sdkmanager --uninstall "ndk;28.2.13676358"` +
  `--install` (~1,8 GB). Verificado: **46/46 exes sanos**,
  `llvm-strip --version` → `LLVM version 19.0.1`, y
  `flutter build apk --debug` completo en verde.
- **Intento fallido que NO repetir:** "reparar" el binario con otro alterado
  (pasar `llvm-strip` por un binario envuelto reescribía la cabecera a
  estructura normal, pero el resultado moría con `0xC0000135` — DLL
  inexistente). **Solo la descarga fresca produce binarios fiables.**
- **Lección:** el texto de error de Gradle (§1.2/§5.10) es ambiguo: manda
  probar `llvm-strip --version` ANTES de aplicar cualquier workaround de
  strip. Y ante la duda, inventariar toda la carpeta (subsystem 2 +
  `dllChar 0x0000` + secciones `CODE/DATA/BSS` = alterado) en vez de
  reinstalar un solo fichero.

### 11.3 `Unresolved reference 'R'` en el provider Kotlin del widget

- El provider está en `com.example.audi_rep.widget` y usa `R.layout.*` sin
  importar el `R` de la raíz → ~40 errores (los `Cannot infer type for type
  parameter`/`componentN ambiguous` son efecto dominó, no errores reales).
- **Fix:** `import com.example.audi_rep.R`.
- **Lección:** en Kotlin fuera del paquete raíz que toque recursos, el import
  de `R` es obligatorio; y al leer logs, filtrar el mensaje que va en la
  línea SIGUIENTE a cada `e: file:///...` antes de creer que hay 40 fallos
  distintos.

### 11.4 Tres trampas nuevas de PowerShell (suma a §5.1 y §5.12)

- **`"$var: texto"` rompe el PARSE completo del script**
  (`InvalidVariableReferenceWithDrive`) → **no se ejecuta NI LA PRIMERA
  línea**: parece que "la herramienta no hizo nada" cuando en realidad no se
  lanzó. Pasó dos veces seguidas (script de build-tools y otro de prueba) y
  la primera vez llevó a concluir erróneamente que `sdkmanager` no reinstaló
  nada. Corrección: `"${var}: texto"`. Siempre comprobar el `exit` de cada
  paso antes de interpretar la salida.
- **Comparar hashes con algoritmos distintos** (`-Algorithm MD5` contra el
  SHA256 por defecto) → falso "el fichero cambió", que hizo creer que
  `llvm-strip` había modificado `git.exe`. Mismo algoritmo en ambas lecturas
  (o comparación byte a byte).
- **Lección:** un script con error de sintaxis no ejecuta nada; validar la
  ejecución del script, no solo su salida, antes de sacar conclusiones sobre
  una herramienta.

### 11.5 El APK debug pesa 185 MB (no es una regresión de los widgets)

- Desglose medido del `app-debug.apk`: `.so` de 3 ABIs **122 MB (66 %)**,
  `kernel_blob.bin` **24 MB (13 %, JIT solo debug)**,
  `VkLayer_khronos_validation.so` 14,5 MB (capa de depuración), dex 8 MB.
  Los 13 ficheros de los widgets nuevos suman **5,6 KB**.
- Referencia: `--release` **65,9 MB**; `--release --split-per-abi`
  **25,1 / 27,4 / 28,8 MB** (armeabi-v7a / arm64-v8a / x86_64).
- **Lección:** ante "¿por qué pesa tanto?", hacer el desglose por entradas
  del ZIP antes de sospechar del código; un APK debug se compara con otro
  debug, nunca con release. Ver
  [VERIFICACION_POST_BUILD.md](VERIFICACION_POST_BUILD.md) §3.
