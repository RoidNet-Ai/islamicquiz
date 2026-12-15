# R8 keeps for the release build. Every block here exists because the
# class is reached reflectively or from native code, so R8 full mode
# would otherwise strip it and the release app would die or silently
# lose the feature while debug builds stay green.

-keep class io.flutter.** { *; }
-dontwarn io.flutter.**
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
-dontwarn com.google.android.play.core.**
-keepclassmembers enum * { *; }

# WorkManager/Room are initialised by androidx.startup before Flutter
# starts; AdMob pulls in androidx.work. R8 full mode strips the Room
# generated WorkDatabase_Impl (looked up reflectively), so a release
# app dies on open with "Failed to create an instance of
# androidx.work.impl.WorkDatabase" (fleet crash report, securityplusprep
# 1.0.0+2; the debug emulator proof missed it).
-keep class androidx.work.** { *; }
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keepclasseswithmembernames class * { @androidx.room.* <methods>; }
-dontwarn androidx.work.**
-dontwarn androidx.room.**

# RevenueCat / purchases_flutter: the hybrid-common layer is reached
# through JNI and reflection from the Flutter plugin.
-keep class com.revenuecat.** { *; }
-dontwarn com.revenuecat.**
-keep class com.android.billingclient.** { *; }
-dontwarn com.android.billingclient.**

# google_mobile_ads and the Play services ads/measurement stack.
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-dontwarn com.google.android.gms.**
-dontwarn com.google.ads.**

# flutter_local_notifications receivers are named in the manifest and
# instantiated by the system after reboot / alarm delivery.
-keep class com.dexterous.** { *; }
-dontwarn com.dexterous.**

# Gson (pulled in by ads/billing) reads model fields reflectively.
-keepattributes Signature
-keep class sun.misc.Unsafe { *; }
-dontwarn sun.misc.**
