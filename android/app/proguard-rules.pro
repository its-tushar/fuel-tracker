# Flutter's own embedding/plugin-registrant classes are already covered by
# the Flutter Gradle plugin's default consumer rules.

# supabase_flutter and its transitive dependencies (gotrue, postgrest,
# storage, realtime, web_socket_channel) do JSON (de)serialization via
# reflection-free generated code, but keep their public API shape stable
# in case any part relies on runtime type checks.
-keep class io.supabase.** { *; }

# Keep Gson/JSON model-adjacent annotations if any transitive dependency
# pulls them in.
-keepattributes Signature
-keepattributes *Annotation*

# If `flutter build apk --release` (or --analyze-size) surfaces
# ClassNotFoundException/NoSuchMethodError after this file is enabled,
# add a targeted -keep rule for the specific class rather than disabling
# minification.
