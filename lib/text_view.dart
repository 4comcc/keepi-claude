import 'package:flutter/material.dart';

import 'l10n.dart';

/// عرض نص محفوظ كاملاً (بدل أن يُنسخ بمجرد لمس البطاقة).
/// النص قابل للتحديد، والأزرار: نسخ، مشاركة، تعديل.
class TextViewPage extends StatelessWidget {
  final String text;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onEdit;

  const TextViewPage({
    super.key,
    required this.text,
    required this.onCopy,
    required this.onShare,
    required this.onEdit,
  });

  static final _rtl = RegExp(r'[֐-ࣿ]');

  @override
  Widget build(BuildContext context) {
    // اتجاه النص حسب أول حرف ذي اتجاه فيه، لا حسب لغة الواجهة.
    final first = RegExp(r'[A-Za-z֐-ࣿ]').firstMatch(text)?.group(0);
    final dir = first != null && _rtl.hasMatch(first)
        ? TextDirection.rtl
        : TextDirection.ltr;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: tr('نسخ'),
            icon: const Icon(Icons.copy_rounded),
            onPressed: onCopy,
          ),
          IconButton(
            tooltip: tr('مشاركة'),
            icon: const Icon(Icons.share_outlined),
            onPressed: onShare,
          ),
          IconButton(
            tooltip: tr('تعديل'),
            icon: const Icon(Icons.edit_note_rounded),
            onPressed: onEdit,
          ),
        ],
      ),
      body: SafeArea(
        child: Scrollbar(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: SelectableText(
              text,
              textDirection: dir,
              style: const TextStyle(
                  fontFamily: 'NotoArabic', fontSize: 16.5, height: 1.75),
            ),
          ),
        ),
      ),
    );
  }
}
