import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// مفتاح الرفع بيقرا من android/key.properties (مش بيتسجل في git).
// لو الملف مش موجود، البناء بيكمل بمفتاح الديباج مع تحذير.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasUploadKey = keystorePropertiesFile.exists()
if (hasUploadKey) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

// بناء الإصدار ممنوع يتوقّع بمفتاح الديباج. لو المطلوب task بتاع release
// وkey.properties مش موجود، البناء بيقف هنا برسالة واضحة بدل ما يطلّع AAB
// موقّع بمفتاح الديباج وحد يرفعه على Play بالغلط. بناءات الديباج مش متأثرة.
val releaseRequested = gradle.startParameter.taskNames.any {
    it.endsWith("Release", ignoreCase = true)
}
if (releaseRequested && !hasUploadKey) {
    throw GradleException(
        "android/key.properties is missing: a release build must be signed with the upload key. " +
            "See android/SIGNING.md. Release builds are never signed with the debug key."
    )
}
if (releaseRequested) {
    val required = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    val missing = required.filter { keystoreProperties.getProperty(it).isNullOrBlank() }
    if (missing.isNotEmpty()) {
        throw GradleException(
            "android/key.properties is missing: ${missing.joinToString(", ")}"
        )
    }
    val store = file(keystoreProperties.getProperty("storeFile"))
    if (!store.exists()) {
        throw GradleException("The keystore key.properties points at does not exist: ${store.absolutePath}")
    }
}

android {
    namespace = "com.omranco.customer"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.omranco.customer"
        minSdk = 26
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasUploadKey) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        debug {
            // الديباج بس: بيسمح بتثبيت نسخة الديباج جنب نسخة المتجر على نفس
            // الجهاز. الريبليز مش بيتأثر — الـsuffix ده جوه بلوك الديباج لوحده.
            applicationIdSuffix = ".debug"
        }
        release {
            // لو key.properties مش موجود، البناء بيقف فوق قبل ما يوصل هنا.
            // مفيش fallback على مفتاح الديباج.
            signingConfig = if (hasUploadKey) signingConfigs.getByName("release") else null
        }
    }
}

flutter {
    source = "../.."
}
