# Names stay readable: the point here is the size, and a crash report should name real classes.
-dontobfuscate

# The whole of the app's own code. The recording helper is a second program inside the same APK:
# Android's app_process starts it by class name, and nothing in the app calls into it, so to a
# shrinker it looks unused.
-keep class local.recorder.callrec.** { *; }

# The ADB client and the TLS library under it: both are reached through reflection and from
# native code.
-keep class io.github.muntashirakon.adb.** { *; }
-keep class org.conscrypt.** { *; }

# The speech library: its native code reads and fills these classes by name.
-keep class com.k2fsa.sherpa.onnx.** { *; }

# The language model library: the same.
-keep class com.google.ai.edge.litertlm.** { *; }
-keep class com.google.ai.edge.litert.** { *; }
-dontwarn com.google.ai.edge.**

# Optional parts of the cryptography libraries that Android does not have.
-dontwarn javax.naming.**
-dontwarn org.bouncycastle.**
-dontwarn org.conscrypt.**
