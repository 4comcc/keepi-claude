import 'package:flutter/material.dart';

import 'bottom_actions.dart';
import 'l10n.dart';
import 'link_text.dart';

/// عرض نص محفوظ كاملاً (بدل أن يُنسخ بمجرد لمس البطاقة).
/// النص قابل للتحديد، والأزرار في شريط سفلي: تعديل، مشاركة، نسخ، حذف.
class TextViewPage extends StatelessWidget {
  final String text;
  final String title;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const TextViewPage({
    super.key,
    required this.text,
    this.title = '',
    required this.onCopy,
    required this.onShare,
    required this.onEdit,
    required this.onDelete,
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
      appBar: AppBar(),
      bottomNavigationBar: BottomActionBar(
        actions: [
          BarAction(Icons.edit_outlined, tr('تعديل'), onEdit),
          BarAction(Icons.share_outlined, tr('مشاركة'), onShare),
          BarAction(Icons.copy_rounded, tr('نسخ'), onCopy),
          BarAction(Icons.delete_outline_rounded, tr('حذف'), onDelete,
              danger: true),
        ],
      ),
      body: SafeArea(
        child: Scrollbar(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SelectableText(
                      title,
                      textDirection: dir,
                      style: const TextStyle(
                          fontSize: 21, fontWeight: FontWeight.w800, height: 1.4),
                    ),
                  ),
                LinkText(
                  text,
                  selectable: true,
                  textDirection: dir,
                  style: const TextStyle(fontSize: 17, height: 1.7),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
