import java.util.concurrent.TimeUnit

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.audi_rep"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.audi_rep"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
            // NOTA: minify+shrink con AGP 9.0.1 excluyó las librerías .so del
            // APK (sin libflutter.so/libapp.so la app crashea). Mantenido en
            // false hasta investigar; proguard-rules.pro queda listo por si se
            // reactiva.
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }

    packaging {
        jniLibs {
            // Don't keep debug symbols - keeps APKs small
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// ── Workaround: AGP 9.0.1 + Gradle 9.1 ──────────────────────────────────────
// stripReleaseDebugSymbols renombra archivos .temp-stream (libX.so.temp-stream-*)
// durante su ejecución y Gradle 9 falla al hashear sus outputs (carrera
// determinista: "Failed to create MD5 hash ... as it does not exist").
// doNotTrackState() no sirve porque la tarea usa InputChanges (requiere tracking),
// y deshabilitarla sin más dejaba el APK SIN librerías .so (crash al abrir).
// Solución: deshabilitamos las tareas de AGP y hacemos el strip nosotros con
// llvm-strip del NDK, escribiendo en el mismo directorio que lee el empaquetado.
val sdkDir: String = run {
    val f = rootProject.projectDir.resolve("local.properties")
    val line = f.takeIf { it.exists() }
        ?.readLines()
        ?.firstOrNull { it.startsWith("sdk.dir=") }
    line?.substringAfter("sdk.dir=")?.replace("\\\\", "\\")?.trim()
        ?: System.getenv("ANDROID_HOME")
        ?: System.getenv("ANDROID_SDK_ROOT")
        ?: "${System.getProperty("user.home")}/AppData/Local/Android/Sdk"
}
val llvmStripExe =
    "$sdkDir/ndk/28.2.13676358/toolchains/llvm/prebuilt/windows-x86_64/bin/llvm-strip.exe"

val stripNativeLibsManually = tasks.register("stripNativeLibsManually") {
    val mergedOut =
        layout.buildDirectory.dir("intermediates/merged_native_libs/release/mergeReleaseNativeLibs/out")
    val strippedOut =
        layout.buildDirectory.dir("intermediates/stripped_native_libs/release/stripReleaseDebugSymbols/out")

    inputs.dir(mergedOut)
    outputs.dir(strippedOut)
    dependsOn("mergeReleaseNativeLibs")

    doLast {
        val src = mergedOut.get().asFile
        val dst = strippedOut.get().asFile
        if (!src.exists()) return@doLast
        dst.deleteRecursively()
        val soFiles = src.walkTopDown().filter { it.isFile && it.name.endsWith(".so") }
        for (so in soFiles) {
            val rel = so.relativeTo(src)
            val out = dst.resolve(rel.path)
            out.parentFile.mkdirs()
            so.copyTo(out, overwrite = true)
            val proc = ProcessBuilder(llvmStripExe, "--strip-unneeded", out.absolutePath)
                .redirectErrorStream(true)
                .start()
            val output = proc.inputStream.bufferedReader().readText()
            if (!proc.waitFor(120, TimeUnit.SECONDS)) {
                proc.destroyForcibly()
                throw GradleException("llvm-strip timeout en $rel")
            }
            if (proc.exitValue() != 0) {
                throw GradleException("llvm-strip falló en $rel: $output")
            }
        }
        logger.lifecycle("Strip manual: ${soFiles.count()} libs procesadas en ${dst.name}")
    }
}

tasks.configureEach {
    // Tareas de AGP con la carrera Gradle 9 (ver arriba).
    if (name == "stripReleaseDebugSymbols" || name == "extractReleaseNativeSymbolTables") {
        enabled = false
    }
    // El empaquetado debe esperar a nuestro strip manual.
    if (name.startsWith("package") && name.contains("Release")) {
        dependsOn(stripNativeLibsManually)
    }
}

dependencies {
    // MediaBrowserCompat: aleatorio y favorito desde los widgets. Misma
    // versión que usa audio_service.
    implementation("androidx.media:media:1.7.0")
}
