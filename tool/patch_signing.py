"""توقيع release بمفتاح الرفع الخاص فقط.

- الإنتاج: يلزم السرّ KEEPI_UPLOAD_PASS ليُفكّ تشفير tool/upload.jks.enc.
  بدونه يفشل البناء ولا يُوقَّع بأي مفتاح عام.
- التجربة على الفروع: KEEPI_EPHEMERAL=1 ينشئ مفتاحاً مؤقتاً داخل البناء (لا يُحفظ في أي مكان)،
  فلا يصلح لتحديث نسخة مثبّتة بتوقيع مختلف ولا يُنشر.
"""
import glob, os, re, subprocess, sys

path = glob.glob("android/app/build.gradle.kts")
if not path:
    sys.exit("build.gradle.kts not found")
path = path[0]
s = open(path, encoding="utf-8").read()

pw = os.environ.get("KEEPI_UPLOAD_PASS", "").strip()
ephemeral = os.environ.get("KEEPI_EPHEMERAL", "") == "1"

if not pw:
    sys.exit("ERROR: KEEPI_UPLOAD_PASS is not set. Refusing to build with a public or missing signing key.")

if ephemeral:
    subprocess.check_call([
        "keytool", "-genkeypair", "-keystore", "android/app/upload.jks", "-alias", "upload",
        "-keyalg", "RSA", "-keysize", "2048", "-validity", "30",
        "-storepass", pw, "-keypass", pw, "-dname", "CN=Keepi Test, O=Keepi Test, C=EG"])
    print("signing with an EPHEMERAL test key")
else:
    if not os.path.exists("tool/upload.jks.enc"):
        sys.exit("ERROR: tool/upload.jks.enc is missing")
    subprocess.check_call(["openssl", "enc", "-d", "-aes-256-cbc", "-pbkdf2", "-iter", "600000",
                           "-in", "tool/upload.jks.enc", "-out", "android/app/upload.jks",
                           "-pass", "env:KEEPI_UPLOAD_PASS"])
    print("signing with the PRIVATE upload key")

block = '''    signingConfigs {
        create("keepi") {
            storeFile = file("upload.jks")
            storePassword = System.getenv("KEEPI_UPLOAD_PASS")
            keyAlias = "upload"
            keyPassword = System.getenv("KEEPI_UPLOAD_PASS")
        }
    }

'''
if 'create("keepi")' not in s:
    assert re.search(r"^\s*buildTypes\s*\{", s, re.M), "buildTypes not found"
    s = re.sub(r"^(\s*)buildTypes\s*\{", block + r"\1buildTypes {", s, count=1, flags=re.M)

assert 'signingConfigs.getByName("debug")' in s, "debug signing line not found"
s = s.replace('signingConfigs.getByName("debug")', 'signingConfigs.getByName("keepi")')

# معرّف الحزمة النهائي (لا يتغيّر بعد النشر)
s = s.replace('com.egyptweb.quick_keep', 'com.egyptweb.keepi')
open(path, "w", encoding="utf-8").write(s)
print("signing + package patched")
