import 'dart:io';

import 'package:flutter/material.dart';

import 'l10n.dart';

/// نتيجة التحرير: العنوان (اختياري) والنص.
class EditResult {
  final String title;
  final String text;
  final List<String> attachments;
  const EditResult(this.title, this.text, [this.attachments = const []]);
}

/// شاشة تحرير موسّعة للنص أو الرابط. تعيد [EditResult] عند الحفظ.
class EditTextPage extends StatefulWidget {
  final String initial;
  final String initialTitle;
  final bool showTitle;

  /// وضع الرابط: خانة رابط بدل النص، ولا يُقبل الحفظ إلا إذا اجتاز هذا الفحص.
  final bool Function(String url)? validUrl;

  /// صور مُرفقة (لبطاقات النص): أسماء الملفات، ومجلدها، ودالة لاختيار صور جديدة.
  final List<String> attachments;
  final String? imageDir;
  final Future<List<String>> Function()? onAddImages;
  const EditTextPage(
      {super.key,
      required this.initial,
      this.initialTitle = '',
      this.showTitle = false,
      this.validUrl,
      this.attachments = const [],
      this.imageDir,
      this.onAddImages});

  @override
  State<EditTextPage> createState() => _EditTextPageState();
}

class _EditTextPageState extends State<EditTextPage> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);
  late final TextEditingController _t =
      TextEditingController(text: widget.initialTitle);
  // تراجع/إعادة أثناء التحرير (يعمل أيضاً Ctrl+Z / Ctrl+Y على الحاسوب).
  final _bodyUndo = UndoHistoryController();
  final _titleUndo = UndoHistoryController();
  final _titleFocus = FocusNode();
  UndoHistoryController get _undo =>
      _titleFocus.hasFocus ? _titleUndo : _bodyUndo;

  late final List<String> _att = [...widget.attachments];

  bool get _changed =>
      _c.text.trim() != widget.initial.trim() ||
      _t.text.trim() != widget.initialTitle.trim() ||
      _att.join('|') != widget.attachments.join('|');
  bool get _linkMode => widget.validUrl != null;
  bool get _urlOk => !_linkMode || widget.validUrl!(_c.text.trim());
  bool get _valid => _c.text.trim().isNotEmpty && _urlOk;

  @override
  void dispose() {
    _c.dispose();
    _t.dispose();
    _bodyUndo.dispose();
    _titleUndo.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (!_changed) {
      Navigator.pop(context);
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('تجاهل التعديلات؟')),
        content: Text(tr('لديك تعديلات غير محفوظة.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('متابعة التحرير'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('تجاهل'))),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: tr('إغلاق'),
            icon: const Icon(Icons.close_rounded),
            onPressed: _close,
          ),
          title: Text(_linkMode ? tx('تعديل الرابط', 'Edit link') : tr('تعديل'),
              style: const TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            ListenableBuilder(
              listenable:
                  Listenable.merge([_bodyUndo, _titleUndo, _titleFocus]),
              builder: (context, _) {
                final u = _undo.value;
                return Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    tooltip: tx('تراجع', 'Undo'),
                    icon: const Icon(Icons.undo_rounded),
                    onPressed: u.canUndo
                        ? () {
                            _undo.undo();
                            setState(() {});
                          }
                        : null,
                  ),
                  IconButton(
                    tooltip: tx('إعادة', 'Redo'),
                    icon: const Icon(Icons.redo_rounded),
                    onPressed: u.canRedo
                        ? () {
                            _undo.redo();
                            setState(() {});
                          }
                        : null,
                  ),
                ]);
              },
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFFB703),
                  foregroundColor: const Color(0xFF3B2A00),
                ),
                onPressed: _valid
                    ? () => Navigator.pop(
                        context,
                        EditResult(_t.text.trim(), _c.text.trim(), _att))
                    : null,
                icon: const Icon(Icons.check_rounded, size: 20),
                label: Text(tr('حفظ'),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(children: [
          if (widget.showTitle)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                controller: _t,
                focusNode: _titleFocus,
                undoController: _titleUndo,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.next,
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  hintText: tx('العنوان (اختياري)', 'Title (optional)'),
                  filled: true,
                  fillColor: cs.primary.withValues(alpha: 0.06),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
          if (!_linkMode && widget.onAddImages != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SizedBox(
                height: 78,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final a in _att)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: Stack(children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File('${widget.imageDir}/$a'),
                              width: 78,
                              height: 78,
                              cacheWidth: 200,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 78,
                                height: 78,
                                color: cs.primary.withValues(alpha: 0.1),
                                child: const Icon(Icons.broken_image_outlined),
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            top: 2,
                            end: 2,
                            child: InkWell(
                              onTap: () => setState(() => _att.remove(a)),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.close_rounded,
                                    size: 15, color: Colors.white),
                              ),
                            ),
                          ),
                        ]),
                      ),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        final added = await widget.onAddImages!();
                        if (added.isNotEmpty) setState(() => _att.addAll(added));
                      },
                      child: Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: cs.primary.withValues(alpha: 0.35)),
                          color: cs.primary.withValues(alpha: 0.05),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined,
                                color: cs.primary),
                            const SizedBox(height: 2),
                            Text(tx('إرفاق صورة', 'Attach image'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 11, color: cs.primary)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_linkMode)
            TextField(
              controller: _c,
              undoController: _bodyUndo,
              minLines: 1,
              maxLines: 4,
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 15.5, height: 1.5),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: tx('الرابط', 'Link'),
                hintText: 'https://',
                errorText: _c.text.trim().isNotEmpty && !_urlOk
                    ? tx('أدخل رابطاً صحيحاً', 'Enter a valid link')
                    : null,
                helperText: tx('يجب أن يبقى رابطاً صحيحاً لتُفتح البطاقة.',
                    'It must stay a valid link so the card opens.'),
                filled: true,
                fillColor: cs.primary.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(14),
              ),
            )
          else
          Expanded(
          child: TextField(
            controller: _c,
            undoController: _bodyUndo,
            autofocus: !widget.showTitle || widget.initial.isEmpty,
            expands: true,
            maxLines: null,
            minLines: null,
            textAlignVertical: TextAlignVertical.top,
            keyboardType: TextInputType.multiline,
            style: const TextStyle(fontSize: 17, height: 1.6),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              filled: true,
              fillColor: cs.primary.withValues(alpha: 0.06),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(16),
              counterText: '${_c.text.characters.length}',
            ),
          ),
          ),
          ]),
        ),
      ),
    );
  }
}
