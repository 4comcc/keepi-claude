/// نسخة Google Play: بلا لقطات الشاشة وبلا إذن قراءة الصور.
/// تُفعَّل بـ --dart-define=KEEPI_STORE=true (انظر build.yml).
const bool kStore = bool.fromEnvironment('KEEPI_STORE');

/// التقاط الشاشة باللمستين على الزر العائم (MediaProjection). يعمل في كل النسخ؛
/// أطفئه لنسخة المتجر بـ --dart-define=KEEPI_CAPTURE=false مع KEEPI_NO_CAPTURE=1 للمانيفست.
const bool kCapture = bool.fromEnvironment('KEEPI_CAPTURE', defaultValue: true);
