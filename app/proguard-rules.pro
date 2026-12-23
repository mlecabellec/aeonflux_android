# ==============================================================================
# [CS-0010] [CS-0040.5] AeonFlux Release R8 / ProGuard Rules
# Reference: TSK-20261223-001
# ==============================================================================

# Preserve line numbers and source file names for Google Play Android Vitals deobfuscation
-keepattributes SourceFile,LineNumberTable,Signature,InnerClasses,EnclosingMethod,*Annotation*

# --- Native JNI Bridge (whisper.cpp) ---
# Must keep exact class and native method names for C++ JNI symbol binding
-keep class com.aeonflux.app.core.media.whisper.WhisperNativeBridge {
    native <methods>;
}
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}

# --- Room Database Entities, DAOs, and Models ---
-keep class com.aeonflux.app.core.database.entities.** { *; }
-keep class com.aeonflux.app.core.database.models.** { *; }
-keep class * extends androidx.room.RoomDatabase { *; }
-keep @androidx.room.Dao interface * { *; }

# --- WorkManager Workers ---
-keep class com.aeonflux.app.core.fetch.RssFetchWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}

# --- Retrofit / OkHttp / Gson ---
-keepattributes RuntimeVisibleAnnotations,RuntimeVisibleParameterAnnotations
-keepclassmembers,allowshrinking,allowobfuscation interface * {
    @retrofit2.http.* <methods>;
}
-dontwarn org.codehaus.mojo.animal_sniffer.IgnoreJRERequirement
-dontwarn javax.annotation.**
-dontwarn kotlin.Unit
-dontwarn retrofit2.KotlinExtensions
-dontwarn retrofit2.KotlinExtensions$*

# --- Dagger Hilt ---
-keep class dagger.hilt.** { *; }
-keep class javax.inject.** { *; }
-keep class * extends dagger.hilt.android.internal.managers.ViewComponentManager$FragmentContextWrapper { *; }

# --- AndroidX Media3 ---
-keep class androidx.media3.** { *; }
-dontwarn androidx.media3.**
