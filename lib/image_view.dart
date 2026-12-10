import 'dart:io';

import 'package:flutter/material.dart';

import 'bottom_actions.dart';
import 'l10n.dart';

/// عرض صورة محفوظة بحجم كامل. السهم العلوي ثابت للرجوع، وشريط الإجراءات
/// أسفل الشاشة يظهر ويختفي مع كل لمسة على الصورة.
class ImageViewPage extends StatefulWidget {
  final File file;
  final int cacheWidth;
  final VoidCallback onEdit;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  const ImageViewPage({
    super.key,
    required this.file,
    required this.cacheWidth,
    required this.onEdit,
    required this.onShare,
    required this.onSave,
    required this.onDuplicate,
    required this.onDelete,
  });

  @override
  State<ImageViewPage> createState() => _ImageViewPageState();
}

class _ImageViewPageState extends State<ImageViewPage> {
  bool _bar = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _bar = !_bar),
        child: Center(
          child: InteractiveViewer(
            child: Image.file(
              widget.file,
              cacheWidth: widget.cacheWidth,
              errorBuilder: (_, __, ___) => const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white54,
                  size: 64),
            ),
          ),
        ),
      ),
      bottomNavigationBar: AnimatedSlide(
        duration: const Duration(milliseconds: 180),
        offset: _bar ? Offset.zero : const Offset(0, 1),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: _bar ? 1 : 0,
          child: IgnorePointer(
            ignoring: !_bar,
            child: BottomActionBar(
              dark: true,
              actions: [
                BarAction(Icons.crop_rotate_rounded, tr('تعديل الصورة'),
                    widget.onEdit),
                BarAction(Icons.share_outlined, tr('مشاركة'), widget.onShare),
                BarAction(Icons.download_rounded, tr('حفظ في المعرض'),
                    widget.onSave),
                BarAction(Icons.library_add_rounded,
                    tx('تكرار', 'Duplicate'), widget.onDuplicate),
                BarAction(Icons.delete_outline_rounded, tr('حذف'),
                    widget.onDelete,
                    danger: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
