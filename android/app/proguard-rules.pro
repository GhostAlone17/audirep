# Reglas ProGuard/R8 para Audi Rep

# Flutter
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# just_audio
-keep class com.google.android.exoplayer2.** { *; }

# audio_service
-keep class com.ryanheise.audioservice.** { *; }

# on_audio_query
-keep class com.on_audio_query.** { *; }

# query_artwork_plugin
-keep class com.queryartwork.** { *; }

# drift / sqlite
-keep class org.sqlite.** { *; }
-keep class com.drift.** { *; }

# Kotlin
-keep class kotlin.** { *; }
-keep class kotlin.Metadata { *; }
-dontwarn kotlin.**
-keepclassmembers class **$WhenMappings { <fields>; }
-keepclassmembers class kotlin.jvm.internal.Lambda {
    public synthetic void run();
}

# General
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Flutter deferred components (Play Core no se incluye): evita fallo de R8
-dontwarn com.google.android.play.core.**
