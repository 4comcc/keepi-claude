import 'build_flags.dart';
import 'package:flutter/material.dart';

import 'l10n.dart';

class _Line {
  final IconData? icon;
  final String ar, en;
  const _Line(this.ar, this.en, [this.icon]);
}

class _Sec {
  final IconData icon;
  final String ar, en;
  final List<_Line> lines;
  const _Sec(this.icon, this.ar, this.en, this.lines);
}

const _secs = <_Sec>[
  _Sec(Icons.bookmark_add_rounded, 'ثلاث طرق للحفظ', 'Three ways to save', [
    _Line('الزر الأصفر: انسخ أي نص أو رابط، ثم افتح Keepi واضغط الزر الأصفر أسفل يمين الشاشة. ويظهر «تراجع» لثوانٍ إن ضغطته بالخطأ.',
        'The yellow button: copy any text or link, then open Keepi and tap the yellow button at the bottom right. Undo appears for a few seconds if it was a mistake.',
        Icons.content_paste_go_rounded),
    _Line('الزر العائم (الأسرع): فعّله من الإعدادات فيظهر زر صغير فوق أي تطبيق. انسخ ثم المسه، فيُحفظ دون أن تفتح Keepi.',
        'The floating button (fastest): turn it on in Settings and a small button appears over any app. Copy, then tap it, and it is saved without opening Keepi.',
        Icons.bubble_chart_rounded),
    _Line('المشاركة: من أي تطبيق اضغط «مشاركة» واختر Keepi (صور وروابط ونصوص وفيديو).',
        'Share: in any app tap Share and choose Keepi (images, links, text and videos).',
        Icons.share_rounded),
    _Line('حدّد نصاً في أي تطبيق، ثم المس ⋮ (النقاط الثلاث) في شريط التحديد واختر Keepi: يُحفظ النص مباشرة دون نسخ.',
        'Select text in any app, then tap ⋮ (the three dots) in the selection bar and choose Keepi: the text is saved right away, no copying needed.',
        Icons.text_fields_rounded),
    _Line('وأيضاً: حدّد نصاً في أي تطبيق واختر Keepi من القائمة، أو اضغط الزر الأبيض + لتكتب نصاً أو تختار صورة أو عدة صور من معرضك (دون أي إذن).',
        'Also: select text in any app and choose Keepi from the menu, or tap the white + button to type text or pick one or more photos from your gallery (no permission needed).',
        Icons.add_rounded),
  ]),
  _Sec(Icons.manage_search_rounded, 'أين أجد ما حفظته؟', 'Where do I find what I saved?', [
    _Line('كل ما تحفظه تجده داخل Keepi نفسه، في الشاشة الرئيسية على شكل بطاقات، والأحدث في الأعلى. ليس في المعرض ولا في الملفات.',
        'Everything you save is inside Keepi itself, on the main screen as cards, newest first. Not in your gallery or files.',
        Icons.view_agenda_outlined),
    _Line('التصنيفات أعلى الشاشة تعرض النصوص أو الروابط أو الصور أو الفيديو وحدها.',
        'The categories at the top show only texts, links, images or videos.',
        Icons.filter_list_rounded),
    _Line('البحث يشمل النصوص والوسوم والملاحظات. ويُمسح تلقائياً بعد غيابك 5 دقائق.',
        'Search covers text, tags and notes, and clears itself after 5 minutes away.',
        Icons.search_rounded),
    _Line('لمس البطاقة يفتحها: النص كاملاً، والرابط في المتصفح، والصورة بحجمها الكامل، والفيديو في تطبيقه.',
        'Tap a card to open it: the full text, the link in your browser, the image full size, the video in its app.',
        Icons.touch_app_rounded),
  ]),
  _Sec(Icons.bubble_chart_rounded, 'الزر العائم بالتفصيل', 'The floating button in detail', [
    _Line('١) لمسة واحدة: تحفظ النص أو الصورة المنسوخة ويومض الزر للتأكيد؛ وإن كانت الحافظة فارغة تفتح Keepi.',
        '1) One tap: saves the copied text or image and the button flashes to confirm; if the clipboard is empty, it opens Keepi.',
        Icons.touch_app_rounded),
    if (!kCapture)
    _Line('٢) لمستان متتاليتان أو لمسة طويلة: تفتح Keepi.',
        '2) Double tap or long press: opens Keepi.',
        Icons.open_in_new_rounded)
    else ...[
    _Line('٢) لمستان متتاليتان: تحفظان لقطة الشاشة الحالية (يطلب النظام إذناً أول مرة).',
        '2) Double tap: saves a screenshot of the current screen (the system asks for permission the first time).',
        Icons.screenshot_monitor_rounded),
    _Line('٣) لمسة طويلة: تفتح Keepi.',
        '3) Long press: opens Keepi.',
        Icons.open_in_new_rounded),
    ],
    _Line('اسحبه إلى المكان الذي يريحك، ويلتصق بأقرب حافة.',
        'Drag it anywhere you like; it snaps to the nearest edge.',
        Icons.open_with_rounded),
    _Line('داخل Keepi نفسه تعيدك الضغطة إلى التطبيق السابق.',
        'Inside Keepi itself, a tap takes you back to your previous app.',
        Icons.undo_rounded),
  ]),
  if (!kStore)
  _Sec(Icons.screenshot_rounded, 'لقطات الشاشة', 'Screenshots', [
    _Line('فعّل «اقتراح حفظ لقطة الشاشة» من الإعدادات.',
        'Turn on “Suggest saving screenshots” in Settings.',
        Icons.toggle_on_rounded),
    _Line('بعد أي لقطة يتحول الزر إلى اللون الكهرماني؛ اضغطه لتحفظ اللقطة.',
        'After a screenshot the button turns amber; tap it to save the screenshot.',
        Icons.bubble_chart_rounded),
    _Line('عند فتح Keepi تظهر بطاقة «لقطة شاشة جديدة» فيها احفظ أو تجاهل، إلا إن حفظتها بالزر العائم أو بالمشاركة.',
        'When you open Keepi, a “New screenshot” card offers Save or Dismiss, unless you already saved it with the floating button or Share.',
        Icons.bookmark_add_rounded),
  ]),
  _Sec(Icons.folder_open_rounded, 'التنظيم', 'Organizing', [
    _Line('المفضلة والتثبيت للأشياء المهمة: المفضلة تجدها في تبويبها، والمثبَّت يبقى أعلى القائمة.',
        'Favorites and pins for important things: favorites have their own tab, and pinned cards stay at the top.',
        Icons.star_outline_rounded),
    _Line('المساحات (عمل، دراسة…) تنظّم بطاقاتك؛ أنشئها من زر المجلد في شريط المساحات تحت الرأس.',
        'Workspaces (Work, Study…) organize your cards; create them with the folder button in the workspace bar below the header.',
        Icons.create_new_folder_outlined),
    _Line('الوسوم #: اكتبها مفصولة بفاصلة، وبالضغط على وسم ترى كل ما يحمله.',
        'Tags #: type them separated by commas; tap a tag to see everything with it.',
        Icons.sell_outlined),
    _Line('ملاحظة: اكتب تعليقك الخاص (وللفيديو: تعديل الكابشن).',
        'Note: write your own comment (for videos: edit the caption).',
        Icons.edit_note_rounded),
    _Line('اقتراح الحفظ: يعرض Keepi ما نسخته حديثاً لتحفظه بضغطة.',
        'Save suggestions: Keepi shows what you just copied so you can save it in one tap.',
        Icons.lightbulb_outline_rounded),
  ]),
  _Sec(Icons.touch_app_rounded, 'أيقونات البطاقة', 'Card icons', [
    _Line('نسخ المحتوى إلى الحافظة (للنصوص والروابط والفيديو).',
        'Copy the content to the clipboard (text, links and videos).',
        Icons.copy_rounded),
    _Line('تعديل الصورة: قص وتدوير، والنسخة المعدّلة تحل محل الأصل.',
        'Edit image: crop and rotate; the edited copy replaces the original.',
        Icons.crop_rotate_rounded),
    _Line('حفظ في المعرض: تُحفظ الصورة في مجلد Pictures/Keepi.',
        'Save to gallery: the image is saved to the Pictures/Keepi folder.',
        Icons.download_rounded),
    _Line('مشاركة: أرسل النص أو الرابط أو الصورة إلى أي تطبيق.',
        'Share: send the text, link or image to any app.', Icons.share_rounded),
    _Line('المزيد: الوسوم 🏷️ ونقل البطاقة إلى مساحة 📁.',
        'More: tags and moving the card to a workspace.', Icons.more_horiz_rounded),
    _Line('حذف: ينقل البطاقة إلى سلة المهملات، ويظهر زر «تراجع» لثوانٍ قليلة.',
        'Delete: moves the card to Trash, with an Undo button for a few seconds.',
        Icons.delete_outline_rounded),
    _Line('السحب يميناً أو يساراً على البطاقة يحذفها أيضاً.',
        'Swiping a card left or right deletes it too.', Icons.swipe_rounded),
  ]),
  _Sec(Icons.delete_outline_rounded, 'سلة المهملات', 'Trash', [
    _Line('المحذوفات تبقى 30 يوماً: استعدها أو احذفها نهائياً أو أفرغ السلة من الإعدادات.',
        'Deleted items stay for 30 days: restore them, delete forever, or empty the trash from Settings.',
        Icons.restore_rounded),
  ]),
  _Sec(Icons.cloud_sync_outlined, 'الحساب والمزامنة', 'Account & sync', [
    _Line('ادخل بحساب جوجل أو بالبريد لمزامنة عناصرك بين أجهزتك ونسخة الويب.',
        'Sign in with Google or email to sync your items across your devices and the web.',
        Icons.login_rounded),
    _Line('إن لم تكن مسجّلاً، المس الرقم بجانب «Keepi» في أعلى الشاشة، أو «دخول» في بطاقة التذكير.',
        'If you are not signed in, tap the number next to “Keepi” at the top, or “Sign in” on the reminder card.',
        Icons.touch_app_rounded),
    _Line('الرقم بجانب «Keepi» هو عدد عناصرك (أو عناصر المساحة المفتوحة)، وبعده علامة المزامنة: ✓ متزامن، ⟳ جارٍ التزامن، ⚠ تعذّرت المزامنة، ولا علامة إن لم تكن مسجّلاً.',
        'The number next to “Keepi” is how many items you have (or in the open workspace), followed by the sync mark: ✓ synced, ⟳ syncing, ⚠ sync failed, no mark if not signed in.',
        Icons.cloud_done_outlined),
    _Line('المس الرقم لترى التفاصيل وآخر وقت مزامنة، وعند الخطأ يعيد المحاولة.',
        'Tap the number to see details and the last sync time; after an error it retries.',
        Icons.info_outline_rounded),
    _Line('المزامنة تشمل حتى 500 عنصر حالياً، والصور تبقى على الهاتف.',
        'Sync currently covers up to 500 items; images stay on the phone.',
        Icons.photo_library_outlined),
    _Line('عند تبديل الحساب يسألك Keepi: دمج عناصر الهاتف أو مسحها.',
        'When you switch accounts, Keepi asks whether to merge or clear the items on the phone.',
        Icons.swap_horiz_rounded),
  ]),
  _Sec(Icons.settings_rounded, 'المظهر والبيانات', 'Appearance & data', [
    _Line('الوضع الداكن أو الفاتح أو التلقائي، واختيار لغة التطبيق.',
        'Dark, light or automatic mode, and the app language.',
        Icons.dark_mode_rounded),
    _Line('اللغات: العربية والإنجليزية والفرنسية والإسبانية والبرتغالية والإندونيسية والتركية.',
        'Languages: Arabic, English, French, Spanish, Portuguese, Indonesian and Turkish.',
        Icons.translate_rounded),
    _Line('نسخ احتياطي: انسخ بياناتك إلى الحافظة واحفظها في أي مكان، واستعدها لاحقاً.',
        'Backup: copy your data to the clipboard, keep it anywhere, and restore it later.',
        Icons.upload_rounded),
    _Line('رقم النسخة يظهر أسفل الإعدادات.',
        'The version number is shown at the bottom of Settings.',
        Icons.info_outline_rounded),
  ]),
];

const _faq = <List<String>>[
  [
    'هل يحفظ الفيديو نفسه؟',
    'Does it save the video itself?',
    'لا، يحفظ رابط الفيديو وكابشنه فقط، فلا يستهلك مساحة هاتفك. وبالضغط على البطاقة يُفتح الفيديو في تطبيقه.',
    'No. It saves the video link and its caption only, so it does not use your phone storage. Tap the card to open the video in its app.'
  ],
  [
    'هل بياناتي آمنة؟',
    'Is my data safe?',
    'بياناتك محفوظة على هاتفك، وإن سجّلت الدخول تُحمى في حسابك بسياسات وصول خاصة بك وحدك.',
    'Your data lives on your phone, and if you sign in it is protected in your account with access rules that are yours alone.'
  ],
  [
    'هل يعمل بلا إنترنت؟',
    'Does it work offline?',
    'نعم، الحفظ والتعديل والبحث تعمل دون إنترنت، وتتزامن عند عودته.',
    'Yes. Saving, editing and search work offline and sync when you are back online.'
  ],
  [
    'لماذا لا تظهر صوري على جهاز آخر؟',
    'Why are my images not on another device?',
    'الصور تُحفظ على هاتفك فقط حفاظاً على خصوصيتك وحجم حسابك. ويمكنك حفظ أي صورة في معرض الهاتف من أيقونة التنزيل في بطاقتها.',
    'Images are kept on your phone only, to protect your privacy and keep your account light. You can save any image to your gallery with the download icon on its card.'
  ],
  [
    'هل يجب أن أسجّل الدخول؟',
    'Do I have to sign in?',
    'لا، Keepi يعمل كاملاً بدون حساب. لكن تسجيل الدخول يحفظ عناصرك على السحابة فلا تضيع إن غيّرت هاتفك أو حذفت التطبيق.',
    'No, Keepi works fully without an account. Signing in keeps your items in the cloud, so they are not lost if you change phones or uninstall the app.'
  ],
  [
    'الزر العائم توقف عن العمل؟',
    'The floating button stopped working?',
    'على بعض الأجهزة يوقفه توفير البطارية. ثبّت Keepi في التطبيقات الأخيرة واسمح له بالعمل في الخلفية.',
    'On some phones battery saving stops it. Lock Keepi in recent apps and allow background activity.'
  ],
];

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = dark
        ? Colors.white.withValues(alpha: 0.06)
        : cs.primary.withValues(alpha: 0.06);

    Widget lines(_Sec s) => Column(
          children: [
            for (final l in s.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(l.icon ?? Icons.circle,
                          size: l.icon == null ? 6 : 19,
                          color: cs.primary.withValues(alpha: 0.85)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(tx(l.ar, l.en),
                          style: const TextStyle(fontSize: 14, height: 1.5)),
                    ),
                  ],
                ),
              ),
          ],
        );

    Widget secIcon(IconData i) => Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle),
          child: Icon(i, size: 19, color: cs.primary),
        );

    // الأقسام الأساسية مفتوحة، والتفاصيل مطوية حتى لا تكون الصفحة جداراً من النص.
    Widget folded(_Sec s) => Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          decoration: BoxDecoration(
              color: card, borderRadius: BorderRadius.circular(18)),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              shape: const RoundedRectangleBorder(),
              leading: secIcon(s.icon),
              title: Text(tx(s.ar, s.en),
                  style: const TextStyle(
                      fontSize: 15.5, fontWeight: FontWeight.w800)),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              children: [lines(s)],
            ),
          ),
        );

    Widget secCard(_Sec s) => Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          decoration: BoxDecoration(
              color: card, borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle),
                  child: Icon(s.icon, size: 19, color: cs.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(tx(s.ar, s.en),
                      style: const TextStyle(
                          fontSize: 16.5, fontWeight: FontWeight.w800)),
                ),
              ]),
              const SizedBox(height: 8),
              lines(s),
            ],
          ),
        );

    // ابدأ في 3 خطوات: صورة ذهنية سريعة قبل أي شرح.
    Widget step(String n, IconData i, Color bg, Color fg, String t, String sub) =>
        Expanded(
          child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(i, size: 28, color: fg),
              ),
              PositionedDirectional(
                top: -4,
                start: -4,
                child: CircleAvatar(
                  radius: 11,
                  backgroundColor: cs.primary,
                  child: Text(n,
                      style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            Text(t,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65))),
          ]),
        );
    Widget arrow() => Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Icon(Icons.arrow_forward_rounded,
              size: 20,
              color: cs.primary.withValues(alpha: 0.6),
              textDirection: Directionality.of(context)),
        );
    Widget aboutBlock(String title, String body) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800, height: 1.4)),
              const SizedBox(height: 3),
              Text(body, style: const TextStyle(fontSize: 14, height: 1.55)),
            ],
          ),
        );
    final about = Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: card, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              tx('بلمسة واحدة.. احتفظ بكل ما تريد العودة إليه لاحقا!', 'With one touch... keep everything you want to come back to later!'),
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w800, height: 1.4)),
          const SizedBox(height: 8),
          for (final t in [
            tx('نصوص ومعلومات مهمة..', 'Texts and important information...'),
            tx('روابط ومواقع مفيدة..', 'Useful links and websites...'),
            tx('صور ولقطات شاشة..', 'Photos and screenshots...'),
            tx('روابط مقاطع الفيديو!', 'Video links!'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_circle_rounded,
                      size: 18, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(t,
                          style: const TextStyle(fontSize: 14, height: 1.5))),
                ],
              ),
            ),
          aboutBlock(
              tx('لا حاجة إلى مغادرة التطبيق الذي تستخدمه!', 'No need to leave the app you are using!'),
              tx('شارك ما تريد حفظه مع Keepi، أو المس زر الحفظ العائم، ليُحفظ فورًا ويُصنَّف تلقائيًا في تبويبه المناسب: نصوص، روابط، صور، وفيديو.', 'Share what you want to save with Keepi, or tap the floating save button, and it is saved at once and sorted automatically into the right tab: texts, links, images and video.')),
          aboutBlock(
              tx('ما تحفظه.. تجده وقتما تحتاج إليه!', 'What you save... you find when you need it!'),
              tx('بحث فوري، وتصنيفات، ومجلدات، ووسوم، ومفضلة، وتثبيت؛ لتصل إلى ما تبحث عنه بسهولة وسرعة.', 'Instant search, categories, folders, tags, favorites and pinning, so you reach what you are looking for easily and fast.')),
          aboutBlock(
              tx('محفوظاتك ملكك!', 'What you save is yours!'),
              tx('احتفظ بنسخة احتياطية من نصوصك وروابطك، واستعدها متى شئت بكل سهولة!', 'Keep a backup of your texts and links, and restore it whenever you like, easily!')),
          aboutBlock(
              tx('خصوصيتك أولًا!', 'Your privacy comes first!'),
              tx('استخدم Keepi دون حساب ودون إنترنت. تبقى صورك على هاتفك، والمزامنة بين أجهزتك ونسخة الويب متاحتان اختياريًا.', 'Use Keepi without an account and without internet. Your images stay on your phone, and sync between your devices and the web version is optional.')),
          const SizedBox(height: 12),
          Text(tx('🌍 متاح بسبع لغات.', '🌍 Available in seven languages.'),
              style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 6),
          Text(tx('Keepi.. لا تفقد شيئًا يهمك!', 'Keepi... never lose anything that matters!'),
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: cs.primary)),
        ],
      ),
    );
    final steps = Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
      decoration:
          BoxDecoration(color: card, borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Text(tx('ابدأ في 3 خطوات', 'Start in 3 steps'),
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          step('1', Icons.copy_rounded, cs.primary.withValues(alpha: 0.15),
              cs.primary, tx('انسخ', 'Copy'),
              tx('نصاً أو رابطاً من أي تطبيق', 'text or a link in any app')),
          arrow(),
          step('2', Icons.content_paste_go_rounded, const Color(0xFFFFB703),
              const Color(0xFF3B2A00), tx('المس الزر', 'Tap the button'),
              tx('الأصفر أو العائم', 'yellow or floating')),
          arrow(),
          step('3', Icons.check_rounded, const Color(0xFF2BA58A), Colors.white,
              tx('تجده هنا', 'Find it here'),
              tx('في الشاشة الرئيسية', 'on the main screen')),
        ]),
      ]),
    );

    // خريطة مبسطة للشاشة الرئيسية بأرقام، تجيب عن «أين أجد ما حفظته؟».
    Widget badge(String n) => CircleAvatar(
          radius: 10,
          backgroundColor: const Color(0xFFFFB703),
          child: Text(n,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF3B2A00))),
        );
    Widget mockCard() => Container(
          height: 26,
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF243530) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: BorderDirectional(
                start: BorderSide(color: cs.primary, width: 3)),
          ),
        );
    final map = Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      padding: const EdgeInsets.all(14),
      decoration:
          BoxDecoration(color: card, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tx('خريطة الشاشة الرئيسية', 'Main screen map'),
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // الرسم المصغّر
          Container(
            width: 120,
            height: 190,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF16201D) : const Color(0xFFF2F8F6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Stack(children: [
              Column(children: [
                Container(
                  height: 52,
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF2BA58A), Color(0xFF145A4A)]),
                  ),
                  child: Column(children: [
                    Row(children: [
                      const Text('Keepi',
                          style: TextStyle(fontFamily: 'Tajawal', 
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800)),
                      const Spacer(),
                      const Icon(Icons.search_rounded,
                          size: 12, color: Colors.white),
                      const SizedBox(width: 4),
                      const Icon(Icons.settings_outlined,
                          size: 12, color: Colors.white),
                    ]),
                    const SizedBox(height: 6),
                    Row(children: [
                      for (var i = 0; i < 4; i++)
                        Expanded(
                          child: Container(
                            height: 9,
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            decoration: BoxDecoration(
                              color: Colors.white
                                  .withValues(alpha: i == 0 ? 1 : 0.3),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                    ]),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Column(
                      children: [mockCard(), mockCard(), mockCard()]),
                ),
              ]),
              PositionedDirectional(
                bottom: 8,
                end: 8,
                child: Row(children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: cs.outlineVariant)),
                    child:
                        Icon(Icons.add_rounded, size: 12, color: cs.primary),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                        color: Color(0xFFFFB703), shape: BoxShape.circle),
                    child: const Icon(Icons.content_paste_go_rounded,
                        size: 13, color: Color(0xFF3B2A00)),
                  ),
                ]),
              ),
              PositionedDirectional(
                  top: 4, start: 44, child: badge('1')),
              PositionedDirectional(
                  top: 40, start: 4, child: badge('2')),
              PositionedDirectional(
                  top: 92, start: 4, child: badge('3')),
              PositionedDirectional(
                  bottom: 30, end: 4, child: badge('4')),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(children: [
              for (final (n, t) in [
                ('1', tx('البحث والإعدادات', 'Search and Settings')),
                ('2', tx('التصنيفات: نصوص، روابط، صور، فيديو',
                    'Categories: texts, links, images, videos')),
                ('3', tx('بطاقاتك المحفوظة، الأحدث أولاً',
                    'Your saved cards, newest first')),
                ('4', tx('الزر الأصفر للصق والحفظ، والزر + للإضافة',
                    'Yellow button to paste and save, + to add')),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        badge(n),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(t,
                                style: const TextStyle(
                                    fontSize: 13.5, height: 1.4))),
                      ]),
                ),
            ]),
          ),
        ]),
      ]),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(tx('المساعدة', 'Help'),
            style: const TextStyle(fontWeight: FontWeight.w800)),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(14, 6, 14, 12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF2BA58A), Color(0xFF145A4A)]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Keepi',
                    style: TextStyle(fontFamily: 'Tajawal', 
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
                const SizedBox(height: 2),
                Text(
                    tx('ذاكرة مساعدة داخل هاتفك.. لحفظ كل ما يهمك بلمسة واحدة!', 'A helper memory inside your phone... to keep everything that matters with one touch!'),
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                        color: Color(0xFFFFB703))),
                const SizedBox(height: 4),
                const Text('Save it. Keep it. Find it.',
                    style: TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: Colors.white70)),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFB703), width: 1.5)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx('الزر العائم.. أسرع طريقة للحفظ', 'The floating button... the fastest way to save'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                for (final g in [
                  [Icons.touch_app_rounded, tx('لمسة واحدة', 'One tap'), tx('تحفظ النص أو الصورة المنسوخة', 'Saves the copied text or image')],
                  if (kCapture) ...[
                    [Icons.photo_camera_outlined, tx('لمستان', 'Double tap'), tx('تحفظان لقطة للشاشة الحالية', 'Saves a screenshot of the current screen')],
                    [Icons.open_in_new_rounded, tx('لمسة مطوّلة', 'Long press'), tx('تفتح Keepi وكل ما حفظته', 'Opens Keepi and everything you saved')],
                  ] else
                    [Icons.open_in_new_rounded, tx('لمستان أو لمسة مطوّلة', 'Double tap or long press'), tx('تفتح Keepi وكل ما حفظته', 'Opens Keepi and everything you saved')],
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.13),
                            shape: BoxShape.circle),
                        child: Icon(g[0] as IconData, size: 19, color: cs.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text.rich(TextSpan(children: [
                          TextSpan(
                              text: '${g[1]}: ',
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                          TextSpan(text: g[2] as String),
                        ]), style: const TextStyle(fontSize: 14.5, height: 1.4)),
                      ),
                    ]),
                  ),
              ],
            ),
          ),
          about,
          steps,
          for (final s in _secs.take(1)) secCard(s),
          map,
          secCard(_secs[1]),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
            child: Text(tx('المزيد من التفاصيل', 'More details'),
                style: const TextStyle(
                    fontSize: 16.5, fontWeight: FontWeight.w800)),
          ),
          for (final s in _secs.skip(2)) folded(s),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
            child: Text(tx('أسئلة شائعة', 'FAQ'),
                style: const TextStyle(
                    fontSize: 16.5, fontWeight: FontWeight.w800)),
          ),
          for (final f in _faq)
            Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              decoration: BoxDecoration(
                  color: card, borderRadius: BorderRadius.circular(16)),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  shape: const RoundedRectangleBorder(),
                  title: Text(tx(f[0], f[1]),
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w700)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tx(f[2], f[3]),
                        style: const TextStyle(fontSize: 13.5, height: 1.5)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
