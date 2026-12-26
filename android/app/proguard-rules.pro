# AWBAH R8 rules (T-07).
# Manifest components (activities, receivers, widget providers, services) are kept by AAPT automatically.
# Flutter embedding and plugins ship their own consumer rules; these cover the rest.
-keep class io.flutter.** { *; }
-dontwarn io.flutter.embedding.**
-keep class app.sakina.app.** { *; }
-keep class com.google.android.gms.wearable.** { *; }
-dontwarn com.google.android.play.core.**
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod

# T-77: ONNX Runtime's native code looks its Java classes up by name. Without this
# R8 strips them and AWBAH closes the moment the recitation model runs (in-app
# Tasmee and «صحّح تجويدك»); it only shows in release builds.
-keep class ai.onnxruntime.** { *; }
-dontwarn ai.onnxruntime.**
