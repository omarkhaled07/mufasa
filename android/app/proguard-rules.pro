# Flutter and plugin code is reached through the engine, keep its entry points.
-keep class io.flutter.** { *; }
-keep class dev.flutter.** { *; }
-dontwarn io.flutter.embedding.**
# ML Kit loads its own models and native bits reflectively.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_barcode.** { *; }
-dontwarn com.google.mlkit.**
-dontwarn com.google.android.gms.**
