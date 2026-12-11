# PhaseCue R8 / ProGuard keep rules

-keepattributes SourceFile,LineNumberTable
-keepattributes Signature
-keepattributes *Annotation*

# PhaseCue Android entry points & home-screen widget providers
-keep class com.phasecue.phasecue.MainActivity { *; }
-keep class com.phasecue.phasecue.*WidgetProvider { *; }
-keep class com.phasecue.phasecue.PhaseCueWidgetData { *; }

# Flutter engine & embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# flutter_local_notifications + Gson serialization
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken

# home_widget + XML pull parser
-keep class es.antonborri.home_widget.** { *; }
-dontwarn org.xmlpull.v1.**
-dontwarn org.kxml2.io.**
-dontwarn android.content.res.**
-dontwarn org.slf4j.impl.StaticLoggerBinder
-keep class org.xmlpull.** { *; }
-keepclassmembers class org.xmlpull.** { *; }

# sqflite / SQLite database bridge
-keep class com.tekartik.sqflite.** { *; }
