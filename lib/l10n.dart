import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n_more.dart';

/// ترجمة خفيفة: العربي والإنجليزي في الكود، وبقية اللغات تُترجم من النص
/// الإنجليزي عبر [kMore] (lib/l10n_more.dart، مولَّد من tool/i18n).
class L {
  static final ValueNotifier<Locale> locale = ValueNotifier(const Locale('ar'));
  static const names = {
    'ar': 'العربية',
    'en': 'English',
    'fr': 'Français',
    'es': 'Español',
    'pt': 'Português',
    'id': 'Bahasa Indonesia',
    'tr': 'Türkçe',
  };
  static const rtl = {'ar', 'fa', 'ur', 'he'};

  static String get code => locale.value.languageCode;
  static bool get isAr => code == 'ar';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    var c = prefs.getString('lang');
    if (c == null || !names.containsKey(c)) {
      final dev = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      c = names.containsKey(dev) ? dev : 'en';
    }
    locale.value = Locale(c);
  }

  static Future<void> set(String c) async {
    locale.value = Locale(c);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', c);
  }
}

class ThemeCtl {
  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.system);
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString('theme');
    mode.value = ThemeMode.values.firstWhere((m) => m.name == v,
        orElse: () => ThemeMode.system);
  }

  static Future<void> set(ThemeMode m) async {
    mode.value = m;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme', m.name);
  }
}

/// يعيد ترجمة النص العربي حسب اللغة الحالية.
String tr(String ar) => tx(ar, _en[ar] ?? ar);

/// نص بلغتين في الكود؛ اللغات الأخرى تُترجم من الإنجليزي، وإلا يظهر الإنجليزي.
String tx(String ar, String en) {
  final c = L.code;
  if (c == 'ar') return ar;
  if (c == 'en') return en;
  return kMore[c]?[en] ?? en;
}

/// كل نصوص الإنجليزية المعروفة (لأداة الترجمة والاختبارات).
Iterable<String> get kEnStrings => _en.values;

const _en = <String, String>{
  'الزر العائم': 'Floating button',
  'ضغطة: حفظ الحافظة · ضغطتان أو مطوّلة: فتح Keepi': 'Tap: save clipboard · Double-tap or long press: open Keepi',
  'لقطات الشاشة': 'Screenshots',
  'اقتراح حفظ آخر لقطة وتلوين الزر العائم': 'Suggest saving the latest screenshot and light up the button',
  'اقتراح حفظ ما نسخته عند فتح التطبيق': 'Suggest saving what you copied when the app opens',
  'تعديل': 'Edit',
  'تجاهل التعديلات؟': 'Discard changes?',
  'لديك تعديلات غير محفوظة.': 'You have unsaved changes.',
  'متابعة التحرير': 'Keep editing',
  'أو بالبريد': 'or with email',
  'الحساب اختياري، ويفيد في مزامنة محفوظاتك بين أجهزتك': 'An account is optional; it only syncs your items across devices',
  'المتابعة بدون حساب': 'Continue without an account',
  'مشاركة': 'Share',
  'تعذّرت المشاركة': 'Could not share',
  'بحث في الإنترنت': 'Search the web',
  'تعذّر فتح البحث': 'Could not open search',
  'تعذّر فتح الرابط': 'Could not open the link',
  'حفظ في المعرض': 'Save to gallery',
  'حُفظت الصورة في المعرض': 'Image saved to gallery',
  'يلزم السماح بحفظ الصور': 'Permission to save images is required',
  'تعذّر حفظ الصورة': 'Could not save the image',
  'تعديل الصورة': 'Edit image',
  'كيف أستخدم Keepi؟': 'How do I use Keepi?',
  'شرح بسيط بالأمثلة في دقيقتين': 'A simple guide with examples, in two minutes',
  'ابدأ بأول حفظ': 'Start with your first save',
  'انسخ أي نص أو رابط من أي تطبيق': 'Copy any text or link from any app',
  'اضغط الزر الأصفر أسفل يمين الشاشة': 'Tap the yellow button at the bottom right',
  'يظهر هنا فوراً، وتجده متى احتجته': 'It shows up here instantly, ready whenever you need it',
  'نُقل إلى محفوظاتك': 'Moved to your items',
  'حُذف من الوارد': 'Removed from Inbox',
  'قسم الوارد مفعّل': 'Inbox on',
  'قسم الوارد متوقف': 'Inbox off',
  'الوارد': 'Inbox',
  'الوارد فارغ': 'Your Inbox is empty',
  'احتفظ': 'Keep',
  'قسم الوارد': 'Inbox',
  'يحتفظ مؤقتاً بما نسخته ولم تحفظه (7 أيام)': 'Temporarily keeps what you copied but didn\'t save (7 days)',
  'حُفظت التعديلات': 'Changes saved',
  'تعذّر تعديل الصورة': 'Could not edit the image',
  'سجّل للمزامنة': 'Sign in to sync',
  'لاحقاً': 'Later',
  'سجّل دخولك لتحفظ عناصرك على السحابة': 'Sign in to keep your items in the cloud',
  'عناصرك محفوظة حتى لو غيّرت هاتفك': 'Your items stay safe even if you change phones',
  'افتحها من أي جهاز ومن نسخة الويب': 'Open them on any device and on the web',
  'وتساعدنا في تحسين Keepi': 'And help us make Keepi better',
  'الدخول بالبريد الإلكتروني': 'Sign in with email',
  'سجّل دخولك لتُحفظ عناصرك على السحابة': 'Sign in so your items are saved to the cloud',
  'احفظ كل شيء بلمسة واحدة!': 'Save anything with one touch!',
  'حساب مختلف': 'Different account',
  'هذا الهاتف يحتوي عناصر محفوظة من حساب آخر. ماذا تريد أن تفعل بها؟': 'This phone has items saved from another account. What do you want to do with them?',
  'دمجها في هذا الحساب': 'Merge them into this account',
  'مسحها وتحميل عناصر هذا الحساب': 'Delete them and load the items of this account',
  'إلغاء وتسجيل الخروج': 'Cancel and sign out',
  'مسح البحث': 'Clear search',
  'تعذّر الحفظ': 'Could not save',
  'لقطة شاشة جديدة': 'New screenshot',
  'يلزم السماح بقراءة الصور': 'Photo access is required',
  'اسمح بالظهور فوق التطبيقات ثم ارجع إلى Keepi': 'Allow display over other apps, then return to Keepi',
  'تعذّر تشغيل النقطة العائمة': 'Could not start the floating bubble',
  'الإعدادات': 'Settings',
  'إغلاق': 'Close',
  'الحساب': 'Account',
  'المظهر واللغة': 'Appearance & language',
  'تلقائي': 'Auto',
  'فاتح': 'Light',
  'داكن': 'Dark',
  'اقتراح الحفظ': 'Save suggestions',
  'البيانات': 'Data',
  'المساعدة': 'Help',
  'ملاحظة': 'Note',
  'المتابعة بحساب جوجل': 'Continue with Google',
  'الحفظ السريع': 'Quick save',
  'اقتراح الحفظ مفعّل': 'Save suggestions on',
  'اقتراح الحفظ متوقف': 'Save suggestions off',
  'تم الحفظ': 'Saved',
  'الحافظة فارغة (النص فقط)': 'Clipboard is empty (text only)',
  'تم اللصق والحفظ': 'Pasted and saved',
  'تم الحذف': 'Deleted',
  'تراجع': 'Undo',
  'الوسوم (افصل بينها بفاصلة)': 'Tags (separate with commas)',
  'تم نسخ النسخة الاحتياطية (النصوص والروابط) إلى الحافظة':
      'Backup (texts and links) copied to clipboard',
  'انسخ أولاً نص النسخة الاحتياطية ثم أعد المحاولة':
      'Copy the backup text first, then try again',
  'جارٍ المزامنة…': 'Syncing…',
  'بلغت الحد المجاني': 'Free limit reached',
  'متزامن ✓': 'Synced ✓',
  'بلغت 500 عنصر (الحد المجاني)': 'You reached 500 items (free limit)',
  'تمت المزامنة': 'Sync complete',
  'تعذّرت المزامنة': 'Sync failed',
  'تعذّرت المزامنة، تحقق من الإنترنت': 'Sync failed, check your connection',
  'وصلت للحد المجاني': 'Free limit reached',
  'الخطة المجانية تتيح مزامنة 500 عنصر. باقي عناصرك محفوظة على هذا الهاتف. سنضيف خيارات أخرى لاحقاً.':
      'The free plan syncs up to 500 items. The rest stay saved on this phone. More options will be added later.',
  'حسناً': 'OK',
  'أدخل البريد وكلمة مرور (6 أحرف فأكثر)':
      'Enter your email and a password (6+ characters)',
  'أُرسلت رسالة تأكيد إلى بريدك. فعّله ثم سجّل الدخول.':
      'A confirmation email was sent. Confirm it, then sign in.',
  'الحساب والمزامنة': 'Account & sync',
  'مزامنة الآن': 'Sync now',
  'تسجيل الخروج': 'Sign out',
  'سجّل الدخول لمزامنة عناصرك بين أجهزتك':
      'Sign in to sync your items across devices',
  'البريد الإلكتروني': 'Email',
  'كلمة المرور': 'Password',
  'دخول': 'Sign in',
  'إنشاء حساب جديد': 'Create account',
  'الاسم': 'Name',
  'إلغاء': 'Cancel',
  'حفظ': 'Save',
  'مساحة عمل جديدة': 'New workspace',
  'إعادة تسمية': 'Rename',
  'حذف المساحة (تبقى عناصرها)': 'Delete workspace (items are kept)',
  'نقل إلى مساحة عمل': 'Move to workspace',
  'بدون مساحة': 'No workspace',
  'الكل': 'All',
  'المفضلة': 'Favorites',
  'تم النسخ': 'Copied',
  'إضافة': 'Add',
  'احفظ أي شيء بسرعة': 'Save anything, fast',
  'المزيد': 'More',
  'نسخ احتياطي (نسخ إلى الحافظة)': 'Backup (copy to clipboard)',
  'استعادة من الحافظة': 'Restore from clipboard',
  'اللغة': 'Language',
  'بحث': 'Search',
  'ابحث في محفوظاتك...': 'Search your items...',
  'نصوص': 'Texts',
  'فيديو': 'Videos',
  'رابط فيديو': 'Video link',
  'تعديل الكابشن': 'Edit caption',
  'سلة المهملات': 'Trash',
  'إفراغ السلة': 'Empty trash',
  'تُحذف العناصر نهائياً بعد 30 يوماً': 'Items are permanently deleted after 30 days',
  'السلة فارغة': 'Trash is empty',
  'استعادة': 'Restore',
  'حذف نهائي': 'Delete forever',
  'روابط': 'Links',
  'صور': 'Images',
  'رابط جديد في الحافظة': 'New link in clipboard',
  'نص جديد في الحافظة': 'New text in clipboard',
  'تجاهل': 'Dismiss',
  'احفظ': 'Save',
  'لا توجد نتائج': 'No results',
      'Copy a text or link then open the app, or select any text and choose “Keepi” from the selection menu, or share content to it directly.',
  'جرّب كلمة بحث أخرى أو غيّر التصنيف.':
      'Try another search term or change the filter.',
  'رابط': 'Link',
  'صورة': 'Image',
  'نص': 'Text',
  'نسخ': 'Copy',
  'إزالة من المفضلة': 'Remove from favorites',
  'مفضلة': 'Favorite',
  'إلغاء التثبيت': 'Unpin',
  'تثبيت': 'Pin',
  'وسوم': 'Tags',
  'حذف الحساب وبياناتي': 'Delete my account and data',
  'حذف الحساب؟': 'Delete account?',
  'سيُحذف حسابك وكل ما زامنته على خوادمنا نهائياً ولا يمكن التراجع. تبقى العناصر المحفوظة على هذا الهاتف.': 'Your account and everything you synced on our servers will be permanently deleted. This cannot be undone. Items saved on this phone stay.',
  'تم حذف الحساب': 'Account deleted',
  'تعذّر حذف الحساب، حاول لاحقاً أو راسلنا': 'Could not delete the account. Try again later or contact us.',
  'الخصوصية': 'Privacy',
  'إحصاءات مجهولة': 'Anonymous statistics',
  'عدّادات بلا هوية (أول تشغيل، أول حفظ، العودة). لا نصوص ولا روابط ولا بريد.': 'Identity-free counters (first open, first save, return). No texts, links or email.',
  'لون': 'Color',
  'لون البطاقة': 'Card color',
  'بدون لون': 'No color',
  'نقل': 'Move',
  'حذف': 'Delete',
  'إضافة جديدة': 'Add new',
  'لصق': 'Paste',
  'كتابة': 'Type',
  'معرض': 'Gallery',
  'كاميرا': 'Camera',
  'نص أو رابط': 'Text or link',
  'اكتب هنا أو الصق رابطاً...': 'Type here or paste a link...',
  'البريد أو كلمة المرور غير صحيحة': 'Wrong email or password',
  'هذا البريد مسجّل مسبقاً، سجّل الدخول': 'Email already registered, sign in',
  'كلمة المرور قصيرة (6 أحرف على الأقل)': 'Password too short (6+ characters)',
  'فعّل بريدك أولاً عبر الرسالة المرسلة': 'Confirm your email first',
  'تعذّر الاتصال، تحقق من الإنترنت': 'Connection failed, check your internet',
};
