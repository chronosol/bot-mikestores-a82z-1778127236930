# Keep socket.io client classes
-keep class io.socket.** { *; }
-keep class com.github.nkzawa.** { *; }

# Keep okhttp (used by socket.io)
-keep class okhttp3.** { *; }
-keep interface okhttp3.** { *; }

# Keep WebSocket related classes
-keep class org.java_websocket.** { *; }

# Preserve annotations
-keepclassmembers class * extends java.lang.annotation.Annotation { *; }

# Keep Dio (used for HTTP calls)
-keep class dio.** { *; }
-keep class com.squareup.okhttp.** { *; }
