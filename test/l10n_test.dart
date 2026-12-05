import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_keep/l10n.dart';
import 'package:quick_keep/l10n_more.dart';

void main() {
  test('every extra language translates every app string', () {
    for (final c in ['fr', 'es', 'pt', 'id', 'tr']) {
      expect(L.names.containsKey(c), isTrue, reason: c);
      final m = kMore[c]!;
      for (final en in kEnStrings) {
        expect(m.containsKey(en), isTrue, reason: '$c missing: $en');
      }
    }
  });

  test('tx picks Arabic, English, or a translation', () {
    L.locale.value = const Locale('ar');
    expect(tx('حفظ', 'Save'), 'حفظ');
    L.locale.value = const Locale('en');
    expect(tx('حفظ', 'Save'), 'Save');
    L.locale.value = const Locale('fr');
    expect(tx('حفظ', 'Save'), 'Enregistrer');
    expect(tx('س', 'Unknown string'), 'Unknown string');
    L.locale.value = const Locale('ar');
  });
}
