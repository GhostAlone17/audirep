# Pasos después del build — AudiRep

Procedimiento de verificación que se ejecuta tras cualquier cambio, con los
comandos exactos, el resultado esperado y el triage de los fallos típicos
del entorno. La causa raíz de cada error y su historia están en
[LECCIONES_ERRORES.md](LECCIONES_ERRORES.md).

Última actualización: 2026-12-20 (fase 1 de widgets de pantalla de inicio)

---

## 1. Pipeline post-build (en este orden)

| # | Paso | Comando | Resultado esperado |
|---|------|---------|--------------------|
| 1 | Estático | `flutter analyze --no-fatal-infos` | `100 issues found` (baseline: **0 `error`, 0 `warning`**; solo `info`) |
| 2 | Tests | `flutter test` | `All tests passed!` (133 tests desde la fase 1 de widgets) |
| 3 | APK debug | `flutter build apk --debug` | `√ Built build\app\outputs\flutter-apk\app-debug.apk` |
| 4 | Contenido | inspeccionar el ZIP (§2) | `lib/<abi>/libflutter.so` + `libapp.so`, `assets/flutter_assets/` |
| 5 | Release | `flutter build apk --release --split-per-abi` | 3 APKs de 25–29 MB |
| 6 | Instalar | `flutter install` (o `adb install -r <apk>`) | `Success` |
| 7 | Prueba manual | §4 | — |
| 8 | Archivar | `C:\dev\AudiRep_Apk_Versions\<versionName>\` | LECCIONES §6.9 |
| 9 | Cerrar | `flutter analyze` + `git status` → commit | rama limpia vs `origin/master` |

Advertencias de exit codes (no confiar en `$LASTEXITCODE`):

- `flutter build` devuelve **1 aunque tenga éxito** si Gradle escribe en
  stderr (LECCIONES §5.2). El resultado real es la línea `√ Built` / `FAILURE:`.
- `flutter analyze` devuelve 1 si solo hay `info` (LECCIONES §5.3). Filtrar
  con `Select-String -Pattern ' error | warning |issues found'`.
- `gradlew.bat` directo necesita
  `$env:JAVA_HOME='C:\Program Files\Android\Android Studio\jbr'`
  (si no: «Gradle requires JVM 17 or later», LECCIONES §5.4).

---

## 2. Inspección del APK (obligatoria en release)

Un build exitoso **no** prueba que el APK sea funcional (LECCIONES §1.1).

```powershell
Add-Type -AssemblyName System.IO.Compression.FileSystem
$apk = 'C:\dev\audi_rep\build\app\outputs\flutter-apk\app-release.apk'
$z = [System.IO.Compression.ZipFile]::OpenRead($apk)

# 2.1 ¿Lleva nativas? (si falta lib/ → APK roto, ver LECCIONES §1.1)
$z.Entries | Where-Object { $_.FullName -like 'lib/*' } |
  Group-Object { ($_.FullName -split '/')[1] } |
  ForEach-Object { "{0}: {1} libs" -f $_.Name, $_.Count }

# 2.2 Desglose de peso (para explicar por qué pesa lo que pesa)
$z.Entries | Sort-Object CompressedLength -Descending | Select-Object -First 8 |
  ForEach-Object { "{0,-60} {1,7:N1} MB" -f $_.FullName, ($_.CompressedLength/1MB) }

$z.Dispose()
```

Comprobación de versión (usar `apkanalyzer.bat`, **no** `aapt`, que no
imprime nada en esta máquina — LECCIONES §5.11):

```powershell
$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
& 'C:\Users\Admin\AppData\Local\Android\Sdk\cmdline-tools\latest\bin\apkanalyzer.bat' `
  manifest print $apk
```

---

## 3. Tamaño esperado (tabla de referencia, medida el 2026-12-20)

| Variante | Peso | Composición |
|---|---|---|
| `--debug` (universal) | **185 MB** | libs `.so` 3 ABIs 122 MB (66 %) + `kernel_blob.bin` 24 MB (13 %, JIT **solo debug**) + dex 8 MB + capa Vulkan de depuración 14,5 MB |
| `--release` (universal) | **65,9 MB** | sin `kernel_blob` ni capa Vulkan, motor AOT |
| `--release --split-per-abi` | **25,1 / 27,4 / 28,8 MB** | armeabi-v7a / arm64-v8a / x86_64 — lo recomendable para instalar |
| Widgets de pantalla de inicio | **5,6 KB** | 13 ficheros (`wg_*`, `widget_*`, info XML) |

Reglas rápidas:

- **< 5 MB** → roto: el APK no lleva `.so` (LECCIONES §1.1).
- **~1 GB debug** → `keepDebugSymbols` en `packaging {}` global (LECCIONES §1.3).
- **> 60 MB release por ABI** → el strip no corrió (LECCIONES §1.2).
- Un APK debug pesado es **normal**: 3 arquitecturas + JIT + motor con
  depuración. El peso «real» de la app se mide en release.

---

## 4. Prueba manual en dispositivo

**General** (tras cualquier cambio): arranque → escaneo → reproducción →
cola (anterior/siguiente) → MiniPlayer → favoritos/playlists → notificación
con carátula → ecualizador → desplazamiento en listas largas.

**Widgets de pantalla de inicio (fase 1)** — detalle en
`test/variantes_visuales/README.md`:

1. `flutter install` con el móvil conectado (`adb devices` debe listarlo).
2. Fondo → **Widgets** → **AudiRep**: 4×1 → W3 compacto; ≥4×2 → W1 con cola.
3. Reproducir desde biblioteca/búsqueda/sección → el widget actualiza
   título, artista, carátula y las 3 filas de «A continuación».
4. ⏮ ▶/⏸ ⏭ **con la app cerrada** (MediaButton) → deben funcionar.
5. Cambiar de canción → la cola respeta el orden real (barajado si hay
   aleatorio).
6. Parar reproducción → «Nada en reproducción»; tocarlo abre la app.
7. Progreso del W3 se mueve (máx. cada 15 s; en pausa no redibuja).

---

## 5. Triage: el build falló, ¿por qué?

| Síntoma | Causa más probable | Diagnóstico | Arreglo |
|---|---|---|---|
| `configureCMakeDebug ... reply was not a directory` / `error parsing CMake File API result` | **`cmake.exe` no ejecuta** (binario alterado) | `& "$sdk\cmake\3.22.1\bin\cmake.exe" -E sleep 5` → debe tardar **~5000 ms**; si sale en milisegundos, está roto | §6 (reinstalar `cmake;3.22.1`) |
| `stripDebugDebugSymbols ... libflutter.so.temp-stream-* does not exist` | **`llvm-strip` dañado** (o estado transitorio) | `llvm-strip --version` debe imprimir `LLVM version 19.0.1`; si no imprime nada → roto | §6 (reinstalar `ndk;28.2.13676358`); si ya está sano → reintentar (LECCIONES §5.10) |
| `adb`/`aapt2`/`zipalign` devuelven 0 y **cero salida** | mismos binarios alterados del SDK | `adb version` debe imprimir la versión | §6 (`platform-tools`, `build-tools;36.0.0`) |
| `e: Unresolved reference 'R'` en un provider/layout Kotlin | falta import de recursos en paquete externo | mirar las líneas `e: file:///...` (el mensaje va en la línea siguiente) | `import com.example.audi_rep.R` |
| `Gradle requires JVM 17 or later` | `gradlew` sin JAVA_HOME | — | `$env:JAVA_HOME='C:\Program Files\Android\Android Studio\jbr'` |
| `Java heap space` / `daemon disappeared` | RAM libre (máquina de 3,8 GB) | `(Get-Process java \| Measure-Object).Count` y RAM libre | `gradlew --stop` + espera (LECCIONES §5.7/§5.13) |
| Test falla en `loading ... [E]` sin mensaje propio | error de compilación en OTRO test | buscar `error` en la salida completa | LECCIONES §5.8 |
| Falla tras cambiar tablas drift | orden del build_runner | — | correr `build_runner` **dos veces** (§1.8) |
| Tras `pub get` falla `on_audio_query_android` | el parche del pub cache se revirtió | — | reaplicar parche (§1.7) |

---

## 6. Reparar binarios del SDK/NDK alterados (procedimiento)

**Síntomas raros que apuntan a esto:** un `.exe` del SDK/NDK sale en
milisegundos sin hacer nada, sin salida y sin error (exit 0). No es el
código del proyecto: `cmake`, `adb`, `aapt2`, `zipalign`, `llvm-strip` y
24 herramientas del NDK estuvieron así el 2026-12-20 (ver LECCIONES §11).

```powershell
$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
$sdk = 'C:\Users\Admin\AppData\Local\Android\Sdk'
$sm  = "$sdk\cmdline-tools\latest\bin\sdkmanager.bat"

# 1) Reinstalar el paquete (desinstalar primero: --install solo repara si
#    el paquete no está marcado como instalado)
& $sm --sdk_root="$sdk" --uninstall "cmake;3.22.1"
& $sm --sdk_root="$sdk" --install  "cmake;3.22.1"

# 2) Verificar (la prueba del sleep es la definitiva)
& "$sdk\cmake\3.22.1\bin\cmake.exe" -E sleep 3   # → ~3000 ms, exit 0

# Paquetes que hay que reemplazar si fallan sus herramientas:
#   "platform-tools"                → adb
#   "build-tools;36.0.0"            → aapt2, zipalign (AGP 9 usa 36.0.0)
#   "ndk;28.2.13676358"             → llvm-strip, llvm-objcopy (24 exes)
#   "build-tools;35.0.0", "cmake;3.30.5", "cmake;3.31.6" → si se usan
```

Comprobación estructural opcional (distingue un binario alterado de uno
sano leyendo la cabecera PE): subsistema **2 (GUI)** con **mitigaciones
0x0000** y secciones `CODE/DATA/BSS/...` = alterado; lo normal es
subsystem **3 (consola)**, `dllChar` **0x8140+** y secciones
`.text/.rdata/...`.

Tras reparar: `gradlew.bat --stop`, y repetir el pipeline del §1 desde el
paso 3.

---

## 7. Después de validar

1. `git status` → el trabajo sin commitear debe quedar en uno o pocos
   commits con mensaje que diga qué fase se cerró.
2. `git push` a `origin/master`.
3. Si apareció un error nuevo o se resolvió uno documentado: añadirlo a
   [LECCIONES_ERRORES.md](LECCIONES_ERRORES.md) con causa raíz y lección,
   y actualizar la fecha de este documento.
