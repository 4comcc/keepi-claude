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

  Widget _page1() {
    return _Slide(
      top: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: _amber, width: 3.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(29),
          child: Image.asset('assets/icon/icon.png', width: 110, height: 110),
        ),
      ),
      title: 'Keepi',
      subtitle: tr('احفظ كل شيء بلمسة واحدة!'),
      body: tx('مكان واحد منظّم لكل ما تريد أن تتذكره، تجده بسرعة وقت الحاجة.', 'One organized place for everything you want to remember, ready when you need it.'),
      extra: Wrap(
        alignment: WrapAlignment.center,
        runSpacing: 12,
        children: [
          for (final e in [
            [Icons.notes_rounded, tx('نصوص', 'Texts')],
            [Icons.link_rounded, tx('روابط', 'Links')],
            [Icons.image_outlined, tx('صور', 'Images')],
            [Icons.play_circle_outline_rounded, tx('روابط فيديو', 'Video links')],
          ])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9),
              child: Column(children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(e[0] as IconData, color: Colors.white, size: 23),
                ),
                const SizedBox(height: 6),
                Text(e[1] as String,
                    style: const TextStyle(color: Colors.white, fontSize: 12.5)),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _page2() {
    Widget step(IconData i, String t, {bool gold = false}) => Expanded(
          child: Column(children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: gold ? _teal : Colors.white.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: gold ? Border.all(color: _amber, width: 2.5) : null,
              ),
              child: Icon(i, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 8),
            Text(t,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white, fontSize: 13, height: 1.3)),
          ]),
        );
    Widget arrow() => Padding(
          padding: const EdgeInsets.only(bottom: 26),
          child: Icon(Icons.arrow_back_rounded,
              color: Colors.white.withValues(alpha: 0.6), size: 20),
        );
    return _Slide(
      top: _bubble(112),
      title: tx('الزر العائم', 'The floating button'),
      subtitle: tx('احفظ أي شيء بلمسة واحدة', 'Save anything with one touch'),
      body: tx('دائرة صغيرة تبقى فوق أي تطبيق. انسخ، المس، تم!', 'A small bubble stays above any app. Copy, touch, done!'),
      extra: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          step(Icons.content_copy_rounded, tx('انسخ نصاً أو رابطاً', 'Copy text or a link')),
          arrow(),
          step(Icons.touch_app_rounded, tx('المس الدائرة', 'Touch the bubble'), gold: true),
          arrow(),
          step(Icons.check_circle_rounded, tx('تم الحفظ!', 'Saved!')),
        ],
      ),
    );
  }

  Widget _page3() {
    Widget row(IconData i, String t) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Icon(i, color: _amber, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(t,
                  style: const TextStyle(color: Colors.white, fontSize: 14.5)),
            ),
          ]),
        );
    return _Slide(
      top: _bubble(112),
      title: tx('فعّلها الآن', 'Turn it on now'),
      subtitle: tx('تأخذ ثوانٍ وتوفّر عليك الكثير', 'It takes seconds and saves you a lot'),
      body: '',
      extra: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(children: [
          row(Icons.touch_app_rounded, tx('١) لمسة واحدة: تحفظ النص أو الصورة المنسوخة', '1) One tap: saves the copied text or image')),
          if (!kCapture)
          row(Icons.open_in_new_rounded, tx('٢) لمستان أو لمسة طويلة: تفتح Keepi', '2) Double tap or long press: opens Keepi'))
          else ...[
          row(Icons.screenshot_monitor_rounded, tx('٢) لمستان: تحفظان لقطة الشاشة الحالية', '2) Double tap: saves the current screen')),
          row(Icons.open_in_new_rounded, tx('٣) لمسة طويلة: تفتح Keepi', '3) Long press: opens Keepi')),
          ],
          row(Icons.open_with_rounded, tx('اسحبها حيث تريد', 'Drag it anywhere')),
          row(Icons.text_fields_rounded, tx('حدّد نصاً ثم ⋮ ثم Keepi: يُحفظ دون نسخ', 'Select text, then ⋮ then Keepi: saved without copying')),
          if (!kStore)
          row(Icons.screenshot_rounded, tx('تلوّن عند لقطة الشاشة لتحفظها', 'Lights up after a screenshot to save it')),
        ]),
      ),
    );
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
                                  tx('ابدأ دون تفعيل', 'Continue without it'),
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
  final Widget top;
  final String title, subtitle, body;
  final Widget extra;
  const _Slide(
      {required this.top,
      required this.title,
      required this.subtitle,
      required this.body,
      required this.extra});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Column(
        children: [
          const SizedBox(height: 18),
          top,
          const SizedBox(height: 22),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: _amber, fontSize: 17, fontWeight: FontWeight.w700)),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white, fontSize: 15, height: 1.55)),
          ],
          const SizedBox(height: 24),
          extra,
        ],
      ),
    );
  }
}
