#!/usr/bin/env bash
set -e
SDK=${ANDROID_HOME:-/usr/local/lib/android/sdk}
BT=$(ls -d $SDK/build-tools/* | sort -V | tail -1)
AJ=$(ls -d $SDK/platforms/android-* | sort -V | tail -1)/android.jar
NDK=${ANDROID_NDK_HOME:-$(ls -d $SDK/ndk/* | sort -V | tail -1)}
export PATH=$BT:$PATH

(cd jni && $NDK/ndk-build -j4)

aapt2 link -o base.apk -I $AJ --manifest AndroidManifest.xml

mkdir -p classes
javac -source 8 -target 8 -bootclasspath $AJ -classpath $AJ -d classes $(find java -name '*.java')
d8 --lib $AJ --output dexout $(find classes -name '*.class')

cp base.apk unsigned.apk
(cd dexout && zip -q ../unsigned.apk classes.dex)
mkdir -p lib/arm64-v8a
cp jni/obj/local/arm64-v8a/liboxmod.so lib/arm64-v8a/
zip -q -r unsigned.apk lib

zipalign -f 4 unsigned.apk aligned.apk
keytool -genkeypair -keystore ks.jks -alias a -storepass 123456 -keypass 123456 \
  -dname CN=ox -keyalg RSA -keysize 2048 -validity 10000 >/dev/null 2>&1
apksigner sign --ks ks.jks --ks-pass pass:123456 --key-pass pass:123456 \
  --out OXMOD.apk aligned.apk
ls -l OXMOD.apk
