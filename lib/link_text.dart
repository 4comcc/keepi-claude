// روابط قابلة للمس داخل النصوص (البطاقة وشاشة العرض).
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// نص تُصبح فيه الروابط قابلة للمس وتُفتح في المتصفح، وبقية النص عادي
/// (اللمس خارج الرابط يصل إلى البطاقة كالمعتاد).
class LinkText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool selectable;
  final TextDirection? textDirection;

  const LinkText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.selectable = false,
    this.textDirection,
  });

  static final _re = RegExp(r'(?:https?://|www\.)[^\s<>"]+', caseSensitive: false);
  static final _trail = RegExp(r'[.,;:!?؟،)\]»”’]+$');

  static bool hasLink(String s) => _re.hasMatch(s);

  @override
  State<LinkText> createState() => _LinkTextState();
}

class _LinkTextState extends State<LinkText> {
  final _recognizers = <TapGestureRecognizer>[];

  void _clear() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  Future<void> _launch(String u) async {
    final url = u.toLowerCase().startsWith('www.') ? 'https://$u' : u;
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  List<InlineSpan> _spans(Color linkColor) {
    _clear();
    final t = widget.text;
    final out = <InlineSpan>[];
    var i = 0;
    for (final m in LinkText._re.allMatches(t)) {
      var url = m.group(0)!;
      final tm = LinkText._trail.firstMatch(url);
      if (tm != null) url = url.substring(0, tm.start);
      if (url.isEmpty) continue;
      if (m.start > i) out.add(TextSpan(text: t.substring(i, m.start)));
      final r = TapGestureRecognizer()..onTap = () => _launch(url);
      _recognizers.add(r);
      out.add(TextSpan(
        text: url,
        recognizer: r,
        mouseCursor: SystemMouseCursors.click,
        style: TextStyle(
          color: linkColor,
          decoration: TextDecoration.underline,
          decorationColor: linkColor,
        ),
      ));
      i = m.start + url.length;
    }
    if (i < t.length) out.add(TextSpan(text: t.substring(i)));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final span = TextSpan(style: widget.style, children: _spans(cs.primary));
    if (widget.selectable) {
      return SelectableText.rich(span,
          textDirection: widget.textDirection, maxLines: widget.maxLines);
    }
    return Text.rich(span,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
        textDirection: widget.textDirection);
  }
}
