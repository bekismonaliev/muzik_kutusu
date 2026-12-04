# Arka planda çalma için Android ayarları (Aşama 8)

## 1) android/app/src/main/AndroidManifest.xml
`<application` satırından ÖNCE (manifest etiketinin içine) şunları ekle:

```xml
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
```

`<application ...>` etiketinin İÇİNE, `</activity>` satırından sonra şunları ekle:

```xml
<service
    android:name="com.ryanheise.audioservice.AudioService"
    android:foregroundServiceType="mediaPlayback"
    android:exported="true">
    <intent-filter>
        <action android:name="android.media.browse.MediaBrowserService" />
    </intent-filter>
</service>

<receiver
    android:name="com.ryanheise.audioservice.MediaButtonReceiver"
    android:exported="true">
    <intent-filter>
        <action android:name="android.intent.action.MEDIA_BUTTON" />
    </intent-filter>
</receiver>
```

## 2) MainActivity.kt
Dosya: android/app/src/main/kotlin/com/ornek/muzik_kutusu/MainActivity.kt
İçeriğini tamamen şununla değiştir:

```kotlin
package com.ornek.muzik_kutusu

import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity()
```

## 3) iOS (ios/Runner/Info.plist)
```xml
<key>UIBackgroundModes</key>
<array><string>audio</string></array>
```
