# OCR (google_mlkit_text_recognition): Uygulama yalnizca Latin alfabesini
# (Turkce) kullanir. Cince, Japonca, Korece ve Hintce tanima modulleri bilerek
# eklenmedi; derleyicinin bunlari aramamasi icin:
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit ic siniflari yansima (reflection) ile calisir; R8 bunlari
# kucultup yeniden adlandirirsa yazi tanima "null object reference" ile coker.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }
-keep class com.google.android.gms.internal.mlkit_common.** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
-keep class com.google_mlkit_commons.** { *; }
