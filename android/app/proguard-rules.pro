# Keep TF Lite Java + GPU classes
-keep class org.tensorflow.** { *; }
-dontwarn org.tensorflow.**

# FlatBuffers used by TF Lite
-keep class com.google.flatbuffers.** { *; }
-dontwarn com.google.flatbuffers.**
