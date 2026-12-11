import 'build_flags.dart';
import 'package:flutter/material.dart';

import 'l10n.dart';

const _amber = Color(0xFFFFB703);
const _teal = Color(0xFF1E6F5C);

/// شاشة الإنترو: تُعرض مرة واحدة عند أول تشغيل.
class IntroView extends StatefulWidget {
  final VoidCallback onFinish; // متابعة دون تفعيل
  final VoidCallback onEnableBubble; // متابعة مع تفعيل الزر العائم
  const IntroView(
      {super.key, required this.onFinish, required this.onEnableBubble});

  @override
  State<IntroView> createState() => _IntroViewState();
}

class _IntroViewState extends State<IntroView> {
  final _pc = PageController();
  int _page = 0;
  static const _count = 3;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _count - 1) {
      widget.onFinish();
    } else {
      _pc.nextPage(
          duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
    }
  }

  Widget _bubble(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _teal,
          border: Border.all(color: _amber, width: size * 0.045),
          boxShadow: const [
            BoxShadow(color: Color(0x55000000), blurRadius: 14, offset: Offset(0, 6))
          ],
        ),
        child: Icon(Icons.assignment_rounded,
            size: size * 0.5, color: Colors.white),
      );

  Widget _card({required Widget child, EdgeInsets? padding}) => Container(
        width: double.infinity,
        padding: padding ?? const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
        ),
        child: child,
      );

  Widget _iconDot(IconData i, {double size = 42, Color? bg, bool gold = false}) =>
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg ?? const Color(0x33000000),
          shape: BoxShape.circle,
          border: gold ? Border.all(color: _amber, width: 2.5) : null,
        ),
        child: Icon(i, color: gold || bg != null ? Colors.white : _amber, size: size * 0.5),
      );

  Widget _gestureRow(IconData i, String title, String sub) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: _card(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            _iconDot(i),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(sub,
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 13.5,
                          height: 1.35)),
                ],
              ),
            ),
          ]),
        ),
      );

  static const _white = TextStyle(color: Colors.white);
  static const _gold = TextStyle(color: _amber);

  /// يلوّن جزءاً من الجملة بالذهبي إن وُجد فيها (يناسب ترتيب كل لغة).
  List<TextSpan> _hl(String full, String hi) {
    final i = full.toLowerCase().indexOf(hi.toLowerCase());
    if (hi.isEmpty || i < 0) return [TextSpan(text: full, style: _white)];
    return [
      if (i > 0) TextSpan(text: full.substring(0, i), style: _white),
      TextSpan(text: full.substring(i, i + hi.length), style: _gold),
      if (i + hi.length < full.length)
        TextSpan(text: full.substring(i + hi.length), style: _white),
    ];
  }

  Widget _page1() {
    return _Slide(children: [
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: _amber, width: 3.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: Image.asset('assets/icon/icon.png', width: 92, height: 92),
        ),
      ),
      const SizedBox(height: 14),
      const Text('Keepi',
          style: TextStyle(
              color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      Text.rich(
        TextSpan(children: [
          ..._hl(tx('احفظ ما تريد.. في مكان واحد', 'Save what you want, in one place'),
              tx('في مكان واحد', 'in one place')),
          const TextSpan(text: '\n'),
          TextSpan(
              text: tx('بلمسة واحدة!', 'with one touch!'),
              style: const TextStyle(color: _amber, fontSize: 23)),
        ]),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.45),
      ),
      const SizedBox(height: 8),
      Text(
          tx('زر عائم ذكي.. يحفظ لك دون أن تغادر تطبيقك!', 'A smart floating button... it saves for you without leaving your app!'),
          textAlign: TextAlign.center,
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9), fontSize: 14.5, height: 1.5)),
      const SizedBox(height: 16),
      _gestureRow(Icons.touch_app_rounded, tx('لمسة واحدة', 'One tap'),
          tx('تحفظ النص أو الصورة المنسوخة', 'Saves the copied text or image')),
      if (kCapture) ...[
        _gestureRow(Icons.photo_camera_outlined, tx('لمستان', 'Double tap'),
            tx('تحفظان لقطة للشاشة الحالية', 'Saves a screenshot of the current screen')),
        _gestureRow(Icons.open_in_new_rounded, tx('لمسة مطوّلة', 'Long press'),
            tx('تفتح Keepi وكل ما حفظته', 'Opens Keepi and everything you saved')),
      ] else
        _gestureRow(Icons.open_in_new_rounded, tx('لمستان أو لمسة مطوّلة', 'Double tap or long press'),
            tx('تفتح Keepi وكل ما حفظته', 'Opens Keepi and everything you saved')),
      const SizedBox(height: 14),
      const Text('Save it. Keep it. Find it.',
          textDirection: TextDirection.ltr,
          style: TextStyle(color: _amber, fontSize: 15, fontWeight: FontWeight.w800)),
    ]);
  }

  Widget _page2() {
    Widget type(IconData i, String t, String sub) => _card(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          child: Column(children: [
            Icon(i, color: _amber, size: 28),
            const SizedBox(height: 6),
            Text(t,
                style: const TextStyle(
                    color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5, height: 1.3)),
          ]),
        );
    Widget chip(IconData i, String t) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 15, color: _amber),
            const SizedBox(width: 4),
            Text(t, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
          ]),
        );
    return _Slide(children: [
      const SizedBox(height: 18),
      Text.rich(
        TextSpan(children: [
          TextSpan(text: tx('كل ما يهمك..', 'Everything that matters...'), style: _white),
          const TextSpan(text: '\n'),
          TextSpan(
              text: tx('محفوظ ومرتّب تلقائيًا', 'saved and sorted automatically'),
              style: const TextStyle(color: _amber, fontSize: 23)),
        ]),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.45),
      ),
      const SizedBox(height: 8),
      Text(tx('يُفرز كل ما تحفظه في تبويبه الصحيح فورًا', 'Everything you save goes straight into the right tab'),
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14.5, height: 1.5)),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: type(Icons.notes_rounded, tx('نصوص', 'Texts'), tx('معلومات وملاحظات', 'Info and notes'))),
        const SizedBox(width: 10),
        Expanded(child: type(Icons.link_rounded, tx('روابط', 'Links'), tx('مواقع ومقالات', 'Sites and articles'))),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: type(Icons.image_outlined, tx('صور', 'Images'), tx('صور ولقطات شاشة', 'Photos and screenshots'))),
        const SizedBox(width: 10),
        Expanded(child: type(Icons.play_circle_outline_rounded, tx('فيديو', 'Video'), tx('روابط مقاطع الفيديو', 'Video links'))),
      ]),
      const SizedBox(height: 16),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: [
          chip(Icons.search_rounded, tx('بحث فوري', 'Instant search')),
          chip(Icons.star_border_rounded, tx('مفضلة', 'Favorites')),
          chip(Icons.folder_open_rounded, tx('مساحات', 'Workspaces')),
          chip(Icons.tag_rounded, tx('وسوم', 'Tags')),
        ],
      ),
      const SizedBox(height: 18),
      Text(tx('تحفظه الآن.. وتجده حين تحتاجه', 'Save it now... find it when you need it'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: _amber, fontSize: 16, fontWeight: FontWeight.w800)),
    ]);
  }

  Widget _page3() {
    Widget step(Widget dot, String t) => Expanded(
          child: Column(children: [
            dot,
            const SizedBox(height: 7),
            Text(t,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3)),
          ]),
        );
    Widget arrow() => Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Icon(Icons.chevron_left_rounded,
              color: Colors.white.withValues(alpha: 0.55), size: 20),
        );
    return _Slide(children: [
      const SizedBox(height: 18),
      _bubble(96),
      const SizedBox(height: 18),
      Text.rich(
        TextSpan(children: [
          ..._hl(tx('فعّل الزر العائم الآن', 'Turn on the floating button now'),
              tx('الزر العائم', 'the floating button')),
        ]),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.4),
      ),
      const SizedBox(height: 6),
      Text(tx('ثوانٍ قليلة.. توفّر عليك الكثير كل يوم', 'A few seconds... that save you a lot every day'),
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14.5)),
      const SizedBox(height: 18),
      _card(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          step(_iconDot(Icons.content_copy_rounded, bg: const Color(0x33000000)), tx('انسخ', 'Copy')),
          arrow(),
          step(_iconDot(Icons.assignment_rounded, bg: _teal, gold: true), tx('المس الزر', 'Tap the button')),
          arrow(),
          step(_iconDot(Icons.check_rounded, bg: const Color(0xFF2FA36B)), tx('تم الحفظ', 'Saved')),
        ]),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0x33000000),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.verified_user_outlined, color: _amber, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
                tx('سيطلب أندرويد إذن «الظهور فوق التطبيقات»، ويستخدمه Keepi لإظهار الزر العائم فقط، لا لقراءة شاشتك.', 'Android will ask for “Display over other apps”. Keepi uses it only to show the floating button, not to read your screen.'),
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9), fontSize: 13, height: 1.55)),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.open_with_rounded, color: _amber, size: 16),
        const SizedBox(width: 6),
        Flexible(
          child: Text(tx('اسحبه إلى أي مكان، وأوقفه متى شئت من الإعدادات', 'Drag it anywhere, and turn it off anytime in Settings'),
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5)),
        ),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _count - 1;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2BA58A), Color(0xFF0F4A3D)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: widget.onFinish,
                  child: Text(tx('تخطي', 'Skip'),
                      style: const TextStyle(color: Colors.white, fontSize: 15)),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pc,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [_page1(), _page2(), _page3()],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _count; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? _amber
                            : Colors.white.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 18),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _amber,
                          foregroundColor: const Color(0xFF3B2A00),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: last ? widget.onEnableBubble : _next,
                        child: Text(
                          last
                              ? (tx('فعّل الزر العائم', 'Turn on the floating button'))
                              : (tx('التالي', 'Next')),
                          style: const TextStyle(
                              fontSize: 16.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 44,
                      child: last
                          ? TextButton(
                              onPressed: widget.onFinish,
                              child: Text(
                                  tx('ليس الآن', 'Not now'),
                                  style: const TextStyle(color: Colors.white)),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  final List<Widget> children;
  const _Slide({required this.children});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
      child: Column(children: children),
    );
  }
}
