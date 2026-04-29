# Flutter & Dart
-keep class io.flutter.** { *; }
-dontwarn io.flutter.embedding.**

# TensorFlow Lite — prevent R8 from stripping GPU delegate classes
-keep class org.tensorflow.lite.** { *; }
-dontwarn org.tensorflow.lite.**
-dontwarn org.tensorflow.lite.gpu.GpuDelegateFactory$Options

# Google ML Kit
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# Firebase
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# Keep annotations
-keepattributes *Annotation*
