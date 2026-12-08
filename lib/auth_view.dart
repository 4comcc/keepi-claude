import 'package:flutter/material.dart';

import 'l10n.dart';
import 'sync.dart';

/// شاشة الدخول الكاملة (تظهر قبل عرض المحفوظات).
class AuthView extends StatefulWidget {
  final VoidCallback onLang;
  final VoidCallback onDone;

  /// عند تمريرها يظهر خيار «المتابعة بدون حساب» (تسجيل الدخول اختياري).
  final VoidCallback? onSkip;

  /// وضع الترحيب (بعد المقدمة وفي التذكير): مزايا الحساب وزر جوجل بارز،
  /// والبريد مطوي خلف رابط، وزر التخطي «لاحقاً».
  final bool welcome;
  const AuthView(
      {super.key,
      required this.onLang,
      required this.onDone,
      this.onSkip,
      this.welcome = false});

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  final _email = TextEditingController();
  final _pw = TextEditingController();
  bool _busy = false;
  bool _show = false;
  bool _emailOpen = false;
  String? _err;

  @override
  void dispose() {
    _email.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _google() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final r = await SyncService.signInGoogle();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _err = r;
    });
  }

  Future<void> _go(bool signup) async {
    final e = _email.text.trim();
    if (e.isEmpty || _pw.text.length < 6) {
      setState(() => _err = tr('أدخل البريد وكلمة مرور (6 أحرف فأكثر)'));
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    String? res;
    if (signup) {
      final r = await SyncService.signUp(e, _pw.text);
      if (r == 'confirm') {
        if (mounted) {
          setState(() {
            _busy = false;
            _err = tr('أُرسلت رسالة تأكيد إلى بريدك. فعّله ثم سجّل الدخول.');
          });
        }
        return;
      }
      res = r == 'ok' ? null : r;
    } else {
      res = await SyncService.signIn(e, _pw.text);
    }
    if (!mounted) return;
    if (res != null) {
      setState(() {
        _busy = false;
        _err = res;
      });
      return;
    }
    setState(() => _busy = false);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    const amber = Color(0xFFFFB703);

    final header = Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2BA58A), Color(0xFF145A4A)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(color: amber, width: 2.2),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.asset('assets/icon/icon.png',
                            width: 52, height: 52),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('Keepi',
                        style: TextStyle(fontFamily: 'Tajawal', 
                            color: Colors.white,
                            fontSize: 26,
                            height: 1.1,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(tr('احفظ كل شيء بلمسة واحدة!'),
                        style: const TextStyle(
                            color: amber,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    const Text('Save it. Keep it. Find it.',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
            ),
            PositionedDirectional(
              top: 0,
              end: 4,
              child: IconButton(
                color: Colors.white,
                tooltip: tr('اللغة'),
                icon: const Icon(Icons.language_rounded),
                onPressed: widget.onLang,
              ),
            ),
          ],
        ),
      ),
    );

    final googleBtn = SizedBox(
      height: 52,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: dark ? const Color(0xFF1C2B26) : Colors.white,
          side: BorderSide(color: cs.onSurface.withValues(alpha: 0.25)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: _busy ? null : _google,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 22, height: 22, child: _GoogleG()),
            const SizedBox(width: 12),
            Text(tr('المتابعة بحساب جوجل'),
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface)),
          ],
        ),
      ),
    );

    final divider = Row(children: [
      Expanded(child: Divider(color: cs.onSurface.withValues(alpha: 0.2))),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(tr('أو بالبريد'),
            style: TextStyle(
                fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6))),
      ),
      Expanded(child: Divider(color: cs.onSurface.withValues(alpha: 0.2))),
    ]);

    InputDecoration deco(String label, IconData icon, [Widget? suffix]) =>
        InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 21),
          suffixIcon: suffix,
          filled: true,
          fillColor: cs.primary.withValues(alpha: 0.06),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        );

    return Scaffold(
      body: Column(
        children: [
          header,
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.welcome) ...[
                    Text(tr('سجّل دخولك لتحفظ عناصرك على السحابة'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 14),
                    for (final b in [
                      (Icons.cloud_done_outlined,
                          tr('عناصرك محفوظة حتى لو غيّرت هاتفك')),
                      (Icons.devices_outlined,
                          tr('افتحها من أي جهاز ومن نسخة الويب')),
                      (Icons.favorite_outline_rounded,
                          tr('وتساعدنا في تحسين Keepi')),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(children: [
                          Icon(b.$1, size: 22, color: cs.primary),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Text(b.$2,
                                  style: const TextStyle(fontSize: 14.5))),
                        ]),
                      ),
                    const SizedBox(height: 12),
                  ],
                  googleBtn,
                  if (widget.welcome && !_emailOpen && _err != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(_err!,
                          style: const TextStyle(color: Colors.red)),
                    ),
                  if (widget.welcome && !_emailOpen)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() => _emailOpen = true),
                      child: Text(tr('الدخول بالبريد الإلكتروني'),
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w600)),
                    ),
                  if (!widget.welcome || _emailOpen) ...[
                    const SizedBox(height: 14),
                    divider,
                    const SizedBox(height: 14),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      decoration:
                          deco(tr('البريد الإلكتروني'), Icons.mail_outline_rounded),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _pw,
                      obscureText: !_show,
                      textDirection: TextDirection.ltr,
                      decoration: deco(
                        tr('كلمة المرور'),
                        Icons.lock_outline_rounded,
                        IconButton(
                          icon: Icon(_show
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined),
                          onPressed: () => setState(() => _show = !_show),
                        ),
                      ),
                    ),
                    if (_err != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(_err!,
                            style: const TextStyle(color: Colors.red)),
                      ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: _busy ? null : () => _go(false),
                        child: _busy
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(tr('دخول'),
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    TextButton(
                      onPressed: _busy ? null : () => _go(true),
                      child: Text(tr('إنشاء حساب جديد'),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  ],
                  if (widget.onSkip != null)
                    TextButton(
                      onPressed: _busy ? null : widget.onSkip,
                      child: Text(
                          widget.welcome
                              ? tr('لاحقاً')
                              : tr('المتابعة بدون حساب'),
                          style: TextStyle(
                              fontSize: 14.5,
                              color: cs.onSurface.withValues(alpha: 0.7))),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 15,
                          color: cs.onSurface.withValues(alpha: 0.55)),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          tr('الحساب اختياري، ويفيد في مزامنة محفوظاتك بين أجهزتك'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12.5,
                              color: cs.onSurface.withValues(alpha: 0.6)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// شعار جوجل «G» مبسّط بألوانه الأربعة.
class _GoogleG extends StatelessWidget {
  const _GoogleG();
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _GPainter());
}

class _GPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final w = s * 0.2;
    final r = (s - w) / 2;
    final c = Offset(s / 2, s / 2);
    final rect = Rect.fromCircle(center: c, radius: r);
    Paint p(Color col) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.butt;
    double d(double deg) => deg * 3.141592653589793 / 180;
    canvas.drawArc(rect, d(-45), d(-90 - 0), false, p(const Color(0xFFEA4335)));
    canvas.drawArc(rect, d(-135), d(-90), false, p(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, d(135), d(-90), false, p(const Color(0xFF34A853)));
    canvas.drawArc(rect, d(45), d(-45), false, p(const Color(0xFF4285F4)));
    // الشريط الأزرق الأفقي
    canvas.drawRect(
      Rect.fromLTWH(s / 2, s / 2 - w / 2, s / 2 - 0.5, w),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
