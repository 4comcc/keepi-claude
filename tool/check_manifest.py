"""يفحص AndroidManifest (المصدر أو المدمج بعد البناء) وفق قواعد Keepi.

الاستعمال: python3 tool/check_manifest.py <variant> <path-to-AndroidManifest.xml>
يخرج برمز غير صفري عند أي مخالفة.
"""
import sys
import xml.etree.ElementTree as ET

A = "{http://schemas.android.com/apk/res/android}"


def comps(root):
    app = root.find("application")
    for tag in ("activity", "activity-alias", "service", "receiver"):
        for c in app.findall(tag):
            yield tag, c.get(A + "name", ""), c


def filters(c):
    for f in c.findall("intent-filter"):
        actions = {a.get(A + "name") for a in f.findall("action")}
        data = [(d.get(A + "scheme"), d.get(A + "mimeType"), d.get(A + "host")) for d in f.findall("data")]
        yield actions, data


def check(variant, path):
    root = ET.parse(path).getroot()
    errors = []
    perms = {p.get(A + "name") for p in root.findall("uses-permission")}
    names = [n for _, n, _ in comps(root)]

    for p in root.findall("uses-permission"):
        if p.get(A + "name") == "android.permission.WRITE_EXTERNAL_STORAGE":
            mx = p.get(A + "maxSdkVersion")
            if mx is None or int(mx) > 28:
                errors.append("WRITE_EXTERNAL_STORAGE بلا maxSdkVersion<=28")

    # محرر قص الصور (image_cropper) يحتاج تعريف UCropActivity
    if not any(n == "com.yalantis.ucrop.UCropActivity" for n in names):
        errors.append("UCropActivity مفقود (تعديل الصور)")

    # 1) التطبيق ليس فاتحاً لروابط الويب
    for tag, name, c in comps(root):
        for actions, data in filters(c):
            if "android.intent.action.VIEW" in actions and any(s in ("http", "https") for s, _, _ in data):
                errors.append(f"{name}: يعلن فتح روابط http/https")

    # 2) هدف مشاركة واحد فقط لكل نوع
    for mime in ("text/plain", "image/*"):
        owners = [
            name
            for tag, name, c in comps(root)
            for actions, data in filters(c)
            if "android.intent.action.SEND" in actions and any(m == mime for _, m, _ in data)
        ]
        if len(set(owners)) > 1:
            errors.append(f"المشاركة {mime} تظهر أكثر من مرة: {sorted(set(owners))}")

    # 3) استدعاء OAuth
    if not any(
        "android.intent.action.VIEW" in actions and any(s == "io.supabase.keepi" for s, _, _ in data)
        for _, _, c in comps(root)
        for actions, data in filters(c)
    ):
        errors.append("لا يوجد مستقبِل لعودة تسجيل الدخول io.supabase.keepi")

    if "android.permission.INTERNET" not in perms:
        errors.append("INTERNET مفقود")

    app = root.find("application")
    if app.get(A + "allowBackup") != "false":
        errors.append("allowBackup ليس false")
    if not app.get(A + "dataExtractionRules"):
        errors.append("dataExtractionRules مفقود")

    # 4) نسخة المتجر بلا لقطات الشاشة وبلا إذن قراءة الصور
    if variant == "store":
        for bad in ("android.permission.READ_MEDIA_IMAGES", "android.permission.READ_EXTERNAL_STORAGE",
                    "android.permission.READ_MEDIA_VIDEO", "android.permission.MANAGE_EXTERNAL_STORAGE"):
            if bad in perms:
                errors.append(f"إذن ممنوع في نسخة المتجر: {bad}")
        if any(n.endswith("ScreenshotSaveActivity") for n in names):
            errors.append("ScreenshotSaveActivity موجود في نسخة المتجر")
        if any(n.endswith("ScreenCaptureService") or n.endswith("ScreenCaptureActivity") for n in names):
            errors.append("مكوّنات التقاط الشاشة موجودة في نسخة المتجر")
        if "android.permission.FOREGROUND_SERVICE_MEDIA_PROJECTION" in perms:
            errors.append("إذن MEDIA_PROJECTION ممنوع في نسخة المتجر")

    return errors


if __name__ == "__main__":
    variant, path = sys.argv[1], sys.argv[2]
    errs = check(variant, path)
    if errs:
        print(f"[{variant}] FAIL")
        for e in errs:
            print("  -", e)
        sys.exit(1)
    print(f"[{variant}] manifest OK")
