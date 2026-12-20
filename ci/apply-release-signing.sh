#!/usr/bin/env bash
# Signs the release build with the real keystore from CI secrets instead of
# the Android debug key. Runs on the runner only; the committed gradle file
# keeps the debug signing config.
set -euo pipefail
cd "$(dirname "$0")/.."

python3 - <<'PY'
path = 'android/app/build.gradle.kts'
src = open(path).read()

signing = '''    // Real release key from CI secrets (fallback: debug key when absent).
    signingConfigs {
        create("release") {
            val storePath = System.getenv("KEYSTORE_PATH")
            if (storePath != null) {
                storeFile = file(storePath)
                storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    buildTypes {'''

src = src.replace('    buildTypes {', signing, 1)
src = src.replace(
    'signingConfig = signingConfigs.getByName("debug")',
    'signingConfig = if (System.getenv("KEYSTORE_PATH") != null) signingConfigs.getByName("release") else signingConfigs.getByName("debug")',
    1,
)
open(path, 'w').write(src)
print('release signing applied')
PY
grep -n 'release\|debug' android/app/build.gradle.kts | head -20
