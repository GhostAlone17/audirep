# Plan completo: reproductor de música móvil (Flutter + Dart)

> Supuestos: desarrollo en solitario o equipo pequeño, **Android primero** (iOS en una fase posterior). Los tiempos son estimados para dedicación a tiempo parcial-medio; ajústalos a tu ritmo.

---

## 1. Visión del producto

Un reproductor de música para móvil que:

- **Analiza automáticamente** las canciones del dispositivo al abrir la app.
- **Muestra miniaturas** (carátulas) cuando existen; si no, un ícono por defecto.
- Incluye **ecualizador** y configuraciones útiles.
- Tiene una **pantalla de ondas (visualizador)** a pantalla completa, con varios estilos seleccionables, que **sigue el orden de reproducción** (orden de lista, aleatorio, uno a uno, etc.).

---

## 2. Tecnología

### Decisión: Flutter (Dart)

| Aspecto | Justificación |
|---|---|
| UI y animaciones | `CustomPainter` y fragment shaders dibujan a 60 fps, ideal para visualizadores |
| Ecosistema | Paquetes maduros para audio, segundo plano y escaneo |
| Multiplataforma | Un solo código para Android e iOS |
| Rust | No tiene UI móvil madura. Solo se usaría como módulo de procesamiento (FFT) vía `flutter_rust_bridge`, si el rendimiento lo exige. **No es necesario al inicio.** |

### Stack recomendado

| Función | Herramienta |
|---|---|
| UI y animaciones | Flutter + `CustomPainter` / shaders |
| Reproducción | `just_audio` + `audio_service` (segundo plano, notificación, pantalla de bloqueo) |
| Escaneo y carátulas | `on_audio_query` (MediaStore de Android), detrás de una interfaz propia |
| Ecualizador y análisis de audio | Kotlin nativo vía platform channels |
| Base de datos local | `drift` (SQLite) o `isar` |
| Estado | `riverpod` |

### Lenguajes

| Parte | Lenguaje |
|---|---|
| Interfaz, biblioteca, cola, ajustes, dibujo de ondas | **Dart** (~95 %) |
| Ecualizador y captura de datos del visualizador | **Kotlin** (poco código) |

> **iOS:** el ecualizador y el análisis de audio requieren `AVAudioEngine`. Se deja para una fase posterior.

---

## 3. Alcance por versiones

| Versión | Contenido |
|---|---|
| **MVP (v0.1)** | Escaneo, biblioteca, reproducción en segundo plano, miniaturas, cola y modos (orden, aleatorio, repetir) |
| **v0.5** | Ecualizador, presets, bass boost, ajustes básicos |
| **v1.0** | Pantalla de ondas con 4-6 estilos, pantalla completa siguiendo la cola, temas, sleep timer, gapless/crossfade |
| **v1.x** | Letras `.lrc`, más estilos con shaders, widgets de inicio, iOS |

**Regla de oro:** no empieces una fase sin que la anterior funcione en un móvil real.

---

## 4. Cómo funciona la pantalla de ondas

1. **Obtener datos:** en Android, la API `Visualizer` entrega forma de onda y espectro (FFT). Requiere el permiso `RECORD_AUDIO` (no graba nada).
2. **Enviar a Flutter** por un `EventChannel`, 30-60 veces por segundo.
3. **Procesar:** suavizar, normalizar y dividir en bandas (graves, medios, agudos).
4. **Dibujar** con un estilo intercambiable.

### Estilos previstos

- Barras clásicas (espectro)
- Onda lineal suave
- Círculo radial alrededor de la carátula
- Partículas que reaccionan a los graves
- Líneas tipo osciloscopio
- Degradados de fondo que pulsan con el ritmo
- Shaders elaborados (fase posterior)

### Comportamiento en pantalla completa

- Sigue la cola: al terminar una canción pasa a la siguiente conservando el estilo.
- Título y artista discretos; controles que se ocultan tras unos segundos.
- Pantalla encendida mientras el visualizador está activo.
- Opciones por estilo: colores, sensibilidad, suavizado.

---

## 5. Arquitectura

```
lib/
├── core/            # tema, constantes, utilidades, errores
├── data/
│   ├── local/       # base de datos (drift), preferencias
│   ├── scanner/     # escaneo de canciones y carátulas
│   └── native/      # puentes con Kotlin (ecualizador, visualizador)
├── domain/          # modelos (Song, Album, Playlist) y reglas
├── features/
│   ├── library/     # canciones, álbumes, artistas, carpetas
│   ├── player/      # controles, cola, modos de reproducción
│   ├── equalizer/
│   ├── visualizer/  # pantalla de ondas
│   │   └── styles/  # un archivo por estilo (bars, radial, wave...)
│   └── settings/
└── main.dart

android/app/src/main/kotlin/   # Equalizer, BassBoost, Visualizer
```

### Principios clave

- **Un estilo de onda = una clase** con interfaz común (`paint(canvas, size, audioData)`). Añadir un diseño es crear un archivo y registrarlo.
- **La UI nunca toca el audio directamente**: habla con un `PlayerController` (Riverpod).
- **La base de datos es la fuente de verdad** de la biblioteca; no se lee el sistema de archivos en cada arranque.
- **Aislar paquetes de terceros** detrás de interfaces propias para poder reemplazarlos.

---

## 6. Organización del desarrollo

### Control de versiones

- Git desde el día 1 (GitHub o GitLab).
- Ramas: `main` (estable), `develop` (integración), `feature/nombre`.
- Commits pequeños y claros (`feat: escaneo incremental`, `fix: crash al borrar cola`).
- Un tag por cada versión probada.

### Gestión de tareas

- Tablero simple (Trello, GitHub Projects o Notion): *Pendiente → En curso → Probando → Hecho*.
- **Sprints de 2 semanas** con 3-5 objetivos concretos.
- **Definición de hecho:** funciona en móvil real, sin errores en consola y sin caídas notables de rendimiento.

### Calidad automática

- `flutter analyze` y `dart format` en cada commit.
- CI con GitHub Actions: analiza, corre pruebas y compila el APK en cada push.

### Dispositivos de prueba

- Mínimo un móvil de gama media y uno de gama baja (o emulador con poca RAM).
- Idealmente un Xiaomi/Huawei/Samsung por su ahorro de batería agresivo.

---

## 7. Plan de trabajo por sprints

### Sprint 0: Fundamentos (semana 1)
- Instalar entorno, crear proyecto, estructura de carpetas, repositorio y CI.
- **Prototipo de riesgo:** reproducir un archivo y dibujar barras con datos reales del `Visualizer`. Si falla, replantear antes de seguir.

### Sprint 1: Escaneo y biblioteca (semanas 2-3)
- Permisos (`READ_MEDIA_AUDIO` en Android 13+, `READ_EXTERNAL_STORAGE` en anteriores).
- Escaneo inicial a base de datos; luego solo cambios.
- Listas de canciones, álbumes, artistas y carpetas, con búsqueda.
- Miniaturas con ícono por defecto si no hay carátula.

### Sprint 2: Reproducción (semanas 4-5)
- `just_audio` + `audio_service`: segundo plano, notificación, pantalla de bloqueo, auriculares y Bluetooth.
- Cola y modos: orden (por defecto), aleatorio, repetir una/todas, una y detener.
- Interrupciones (llamadas, otras apps); recordar última canción y posición.

### Sprint 3: Ecualizador y ajustes (semanas 6-7)
- Puente Kotlin: `Equalizer`, `BassBoost`, `Virtualizer`.
- Ecualizador de 5-10 bandas, presets (Rock, Pop, Jazz, Clásica, Bajos…) y preset personalizado.
- Pantalla de ajustes: tema, duración mínima, carpetas ignoradas.

### Sprint 4: Pantalla de ondas, parte 1 (semanas 8-9)
- Puente de datos de audio (`EventChannel`) con suavizado y bandas.
- Arquitectura de estilos y primeros 3: barras, onda lineal, radial.
- Pantalla completa, pantalla encendida, ocultar controles automáticamente.

### Sprint 5: Pantalla de ondas, parte 2 (semanas 10-11)
- Selector de estilo (deslizar o menú) con selección recordada.
- Continuidad entre canciones siguiendo la cola, sin parpadeos.
- 2-3 estilos más (partículas, osciloscopio, degradados).
- Opciones por estilo: colores, sensibilidad, suavizado.

### Sprint 6: Pulido y optimización (semanas 12-13)
- Gapless, crossfade, sleep timer, tema AMOLED, color de acento desde la carátula.
- Perfilado de rendimiento y batería; corrección de fugas de memoria.
- Pruebas en varios dispositivos.

### Sprint 7: Lanzamiento (semana 14)
- Íconos, capturas, política de privacidad (necesaria por el permiso de audio).
- Publicación en Play Store con prueba cerrada primero.

---

## 8. Optimizaciones

### Escaneo y datos
- Escaneo **incremental** (fecha de modificación y tamaño).
- Ejecutarlo en un **isolate** para no congelar la UI.
- Índices en la base de datos por título, artista y álbum.

### Listas y carátulas
- `ListView.builder` y widgets `const`.
- Miniaturas en tamaño reducido (150-200 px) en listas; alta resolución solo en el reproductor.
- Caché en memoria y disco.

### Visualizador (lo más exigente)
- `CustomPainter` + `RepaintBoundary` para aislar repintados.
- Limitar a 30-60 fps; opción de calidad baja/alta.
- Reutilizar objetos `Paint` y `Path`; no crear objetos nuevos en cada frame.
- Menos barras/partículas en gama baja.
- Pausar el visualizador con la app en segundo plano o pantalla apagada.
- Fragment shaders para estilos complejos (trabajo en GPU).

### Audio y batería
- Servicio en primer plano bien configurado.
- FFT en el lado nativo; enviar a Flutter solo 32-64 valores.
- Pantalla encendida solo mientras el visualizador esté activo.

### Arranque y tamaño
- Mostrar la última biblioteca guardada al instante mientras se actualiza en segundo plano.
- Carga diferida de lo no esencial.
- `--split-per-abi` y App Bundle (`.aab`).
- Evitar paquetes pesados sin uso.

---

## 9. Pruebas y calidad

- **Unitarias:** cola, aleatorio sin repeticiones, ordenamiento, búsqueda.
- **De widgets:** biblioteca y reproductor.
- **Manuales (lista de verificación):** llamada entrante, desconexión de auriculares, bloqueo de pantalla, rotación, canciones sin etiquetas, archivos corruptos, biblioteca de 10.000+ canciones.
- **Perfilado** con Flutter DevTools en cada sprint.

### Metas de rendimiento orientativas

| Métrica | Objetivo |
|---|---|
| Arranque en frío | menos de 2 s |
| Escaneo de 5.000 canciones | menos de 30 s la primera vez; casi instantáneo después |
| Visualizador | 60 fps en gama media, 30 fps estables en gama baja |
| Batería | comparable a otros reproductores populares |

---

## 10. Riesgos y mitigación

| Riesgo | Mitigación |
|---|---|
| Permiso de micrófono para el visualizador genera desconfianza | Pantalla explicativa clara; plan B: analizar el archivo uno mismo (decodificar + FFT sincronizada) |
| Paquetes sin mantenimiento (p. ej. `on_audio_query`) | Revisar su estado antes de usarlos; aislarlos tras una interfaz propia |
| Fabricantes que matan el servicio en segundo plano | Pruebas en esos móviles y guía de ajustes de batería en la app |
| Rendimiento en gama baja | Probar pronto; modo de calidad ajustable |
| Crecimiento del alcance | Respetar el MVP y anotar ideas en una lista para después |

---

## 11. Hábitos de trabajo

- Compilar y probar en el móvil **cada día**.
- Cerrar cada sprint con una demo propia: ¿algo nuevo funciona de punta a punta?
- Documentar decisiones en `DECISIONES.md` (por qué cada paquete o enfoque).
- Si algo lleva más de dos días atascado, simplificar o buscar alternativa.

---

## 12. Primeros pasos concretos

1. Instalar Flutter (incluye Dart), Android Studio o VS Code, y activar la depuración USB en el móvil.
2. Crear el proyecto y subirlo a Git.
3. Hacer el **prototipo de riesgo**: reproducir un MP3 y dibujar barras con datos reales del audio.

---

## 13. Ideas para el futuro (backlog)

- Letras sincronizadas (`.lrc`)
- Widgets de pantalla de inicio
- Más estilos con shaders
- Soporte iOS
- Importar/exportar listas de reproducción
- Etiquetado y edición de metadatos
