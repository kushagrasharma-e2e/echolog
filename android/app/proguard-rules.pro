# Keep Flutter engine classes referenced via reflection.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Android components discovered from the manifest.
-keep class ** extends android.app.Activity { *; }
-keep class ** extends android.app.Service { *; }
