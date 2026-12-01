# ============================================================================
# R8 混淆规则（2026-11-30 启用）
#
# 对应 Google Play 技术质量要求：DEX 未压缩 > 10MB 的应用，
# 混淆 / 优化 / 缩减 三项各 ≥ 25%（2027 年 2 月起生效）。
#
# 原则：
#  - GMS / Firebase / AdMob / Billing / Facebook / WebView 等官方 SDK 的
#    AAR 自带 consumer proguard 规则，R8 会自动合并，不再手动 keep-all；
#    keep-all 范围越大，Play 统计的三项指标越低，非必要不 keep。
#  - 仅对反射 + JNI 严重的 SDK（MobSDK / ShareSDK / 阿里云）保留宽规则。
# ============================================================================

# ---------------- 通用属性 ----------------
-keepattributes *Annotation*
-keepattributes Signature,InnerClasses,EnclosingMethod
-keepattributes JavascriptInterface
-keepattributes SourceFile,LineNumberTable

# ---------------- JNI / 反射基础 ----------------
-keepclasseswithmembernames class * {
    native <methods>;
}

# ---------------- MobSDK / ShareSDK（反射 + JNI，必须宽 keep） ----------------
-keep class com.mob.** { *; }
-keep interface com.mob.** { *; }
-keep class cn.sharesdk.** { *; }
-keep interface cn.sharesdk.** { *; }
-keep class com.mob.tools.** { *; }
-keep class **.R$* { public static <fields>; }
-dontwarn com.mob.**
-dontwarn cn.sharesdk.**
-dontwarn com.mob.tools.**

# ---------------- 阿里云播放器（JNI） ----------------
-keep class com.alivc.** { *; }
-keep class com.aliyun.** { *; }
-keep class com.cicada.** { *; }
-dontwarn com.alivc.**
-dontwarn com.aliyun.**
-dontwarn com.cicada.**

# ---------------- Flutter ----------------
# 引擎与插件自带 consumer 规则；插件由 GeneratedPluginRegistrant 直接
# new 出来（无反射），无需 keep-all。
-dontwarn io.flutter.**

# ---------------- Facebook ----------------
-dontwarn com.facebook.**

# ---------------- GMS / Firebase / AdMob / Billing ----------------
-dontwarn com.google.android.gms.**
-dontwarn com.google.android.gms.ads.**
-dontwarn com.google.ads.**
-dontwarn com.google.firebase.**
-dontwarn com.android.billingclient.**
