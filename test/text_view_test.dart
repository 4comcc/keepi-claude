import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_keep/text_view.dart';

void main() {
  testWidgets('شاشة عرض النص: النص كاملاً والأزرار تعمل', (tester) async {
    final long = List.generate(40, (i) => 'سطر رقم $i').join('\n');
    var copied = 0, shared = 0, edited = 0, deleted = 0;
    await tester.pumpWidget(MaterialApp(
      home: TextViewPage(
        text: long,
        onCopy: () => copied++,
        onShare: () => shared++,
        onEdit: () => edited++,
        onDelete: () => deleted++,
      ),
    ));
    final st = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(st.textSpan!.toPlainText(), long); // النص كله، بلا قصّ
    expect(st.textDirection, TextDirection.rtl);
    await tester.tap(find.byIcon(Icons.copy_rounded));
    await tester.tap(find.byIcon(Icons.share_outlined));
    await tester.tap(find.byIcon(Icons.edit_note_rounded));
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    expect([copied, shared, edited, deleted], [1, 1, 1, 1]);
  });

  testWidgets('نص إنجليزي يُعرض من اليسار', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: TextViewPage(
          text: '123 Hello مرحبا', onCopy: () {}, onShare: () {}, onEdit: () {}, onDelete: () {}),
    ));
    expect(tester.widget<SelectableText>(find.byType(SelectableText)).textDirection,
        TextDirection.ltr);
  });

  testWidgets('الروابط داخل النص تظهر كرابط قابل للمس', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: TextViewPage(
          text: 'زوروا https://example.com اليوم',
          onCopy: () {}, onShare: () {}, onEdit: () {}, onDelete: () {}),
    ));
    final st = tester.widget<SelectableText>(find.byType(SelectableText));
    final spans = <TextSpan>[];
    st.textSpan!.visitChildren((s) {
      if (s is TextSpan && s.recognizer != null) spans.add(s);
      return true;
    });
    expect(spans.map((s) => s.text), ['https://example.com']);
  });
}
