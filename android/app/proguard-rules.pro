# Firebase / Firestore model classes are accessed via reflection; keep them.
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
