import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'l10n.dart';

/// عارض بسيط لصور بطاقة النص المُرفقة: تمرير بين الصور، تكبير، ومشاركة.
class AttachViewPage extends StatefulWidget {
  final List<File> files;
  final int initial;
  const AttachViewPage({super.key, required this.files, this.initial = 0});

  @override
  State<AttachViewPage> createState() => _AttachViewPageState();
}

class _AttachViewPageState extends State<AttachViewPage> {
  late final PageController _pc = PageController(initialPage: widget.initial);
  late int _i = widget.initial;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.files.length;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: n > 1 ? Text('${_i + 1} / $n') : null,
        actions: [
          IconButton(
            tooltip: tr('مشاركة'),
            icon: const Icon(Icons.share_outlined),
            onPressed: () =>
                Share.shareXFiles([XFile(widget.files[_i].path)]),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pc,
        itemCount: n,
        onPageChanged: (v) => setState(() => _i = v),
        itemBuilder: (_, k) => InteractiveViewer(
          maxScale: 5,
          child: Center(child: Image.file(widget.files[k])),
        ),
      ),
    );
  }
}
