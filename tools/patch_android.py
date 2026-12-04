"""Runs in CI after `flutter create` generates the android/ folder.

- sets the app name shown under the icon to "FeeSaathi"
- lets the app open WhatsApp, the dialer and web links on Android 11+
- signs release builds with your upload key when android/key.properties exists
"""
import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
android = root / "android"
if not android.exists():
    sys.exit("android/ folder missing: run `flutter create --platforms android .` first")

# ---- AndroidManifest ----
manifest = android / "app/src/main/AndroidManifest.xml"
m = manifest.read_text()
m = re.sub(r'android:label="[^"]*"', 'android:label="FeeSaathi"', m, count=1)
intents = """
        <intent><action android:name="android.intent.action.VIEW" /><data android:scheme="https" /></intent>
        <intent><action android:name="android.intent.action.DIAL" /><data android:scheme="tel" /></intent>
        <intent><action android:name="android.intent.action.SEND" /><data android:mimeType="*/*" /></intent>"""
if "android:scheme=\"https\"" not in m:
    if "<queries>" in m:
        m = m.replace("<queries>", "<queries>" + intents, 1)
    else:
        m = m.replace("<application", "<queries>" + intents + "\n    </queries>\n    <application", 1)
manifest.write_text(m)
print("manifest patched")

# ---- release signing ----
kts = android / "app/build.gradle.kts"
groovy = android / "app/build.gradle"
if kts.exists():
    g = kts.read_text()
    if "keystoreProperties" not in g:
        g = "import java.util.Properties\nimport java.io.FileInputStream\n\n" + g
        g = g.replace(
            "android {",
            """val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {""",
            1,
        )
        g = g.replace(
            "    buildTypes {",
            """    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {""",
            1,
        )
        g = g.replace(
            'signingConfig = signingConfigs.getByName("debug")',
            'signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")',
        )
        kts.write_text(g)
    print("build.gradle.kts patched")
elif groovy.exists():
    g = groovy.read_text()
    if "keystoreProperties" not in g:
        g = g.replace(
            "android {",
            """def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {""",
            1,
        )
        g = g.replace(
            "    buildTypes {",
            """    signingConfigs {
        release {
            if (keystorePropertiesFile.exists()) {
                keyAlias keystoreProperties['keyAlias']
                keyPassword keystoreProperties['keyPassword']
                storeFile file(keystoreProperties['storeFile'])
                storePassword keystoreProperties['storePassword']
            }
        }
    }

    buildTypes {""",
            1,
        )
        g = re.sub(
            r"signingConfig\s*=?\s*signingConfigs\.debug",
            "signingConfig keystorePropertiesFile.exists() ? signingConfigs.release : signingConfigs.debug",
            g,
        )
        groovy.write_text(g)
    print("build.gradle patched")
else:
    print("WARNING: no app build.gradle found; release will use debug signing")
