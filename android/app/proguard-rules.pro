# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Google Play Core / In-App Update
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }

# Google Sign-In / Credentials
-dontwarn com.google.android.gms.**
-keep class com.google.android.gms.auth.** { *; }
-keep class com.google.android.gms.common.** { *; }
-dontwarn androidx.credentials.**
-keep class androidx.credentials.** { *; }

# Media3 / ExoPlayer (video_player)
-dontwarn androidx.media3.**
-keep class androidx.media3.** { *; }

# Kotlin metadata
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
