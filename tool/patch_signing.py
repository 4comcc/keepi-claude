"""توقيع release: مفتاح رفع خاص (من سرّ KEEPI_UPLOAD_PASS) إن وُجد، وإلا المفتاح القديم للتجربة."""
import glob, os, re, shutil, subprocess, sys

path = glob.glob("android/app/build.gradle.kts")
if not path:
    sys.exit("build.gradle.kts not found")
path = path[0]
s = open(path, encoding="utf-8").read()

pw = os.environ.get("KEEPI_UPLOAD_PASS", "").strip()
if pw and os.path.exists("tool/upload.jks.enc"):
    subprocess.check_call(["openssl", "enc", "-d", "-aes-256-cbc", "-pbkdf2", "-iter", "200000",
                           "-in", "tool/upload.jks.enc", "-out", "android/app/upload.jks",
                           "-pass", "env:KEEPI_UPLOAD_PASS"])
    block = '''    signingConfigs {
        create("keepi") {
            storeFile = file("upload.jks")
            storePassword = System.getenv("KEEPI_UPLOAD_PASS")
            keyAlias = "upload"
            keyPassword = System.getenv("KEEPI_UPLOAD_PASS")
        }
    }

'''
    print("signing with PRIVATE upload key")
else:
    shutil.copy("tool/keepi-sideload.jks", "android/app/keepi-sideload.jks")
    block = '''    signingConfigs {
        create("keepi") {
            storeFile = file("keepi-sideload.jks")
            storePassword = "keepi-sideload"
            keyAlias = "keepi"
            keyPassword = "keepi-sideload"
        }
    }

'''
    print("WARNING: signing with the public sideload key (KEEPI_UPLOAD_PASS not set)")

if 'create("keepi")' not in s:
    assert re.search(r"^\s*buildTypes\s*\{", s, re.M), "buildTypes not found"
    s = re.sub(r"^(\s*)buildTypes\s*\{", block + r"\1buildTypes {", s, count=1, flags=re.M)

assert 'signingConfigs.getByName("debug")' in s, "debug signing line not found"
s = s.replace('signingConfigs.getByName("debug")', 'signingConfigs.getByName("keepi")')

# معرّف الحزمة النهائي (لا يتغيّر بعد النشر)
s = s.replace('com.egyptweb.quick_keep', 'com.egyptweb.keepi')
open(path, "w", encoding="utf-8").write(s)
print("signing + package patched")
