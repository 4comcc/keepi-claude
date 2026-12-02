import 'package:flutter_test/flutter_test.dart';
import 'package:quick_keep/stats.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<String> sent;
  late DateTime now;
  late bool offline;
  late Stats stats;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sent = [];
    offline = false;
    now = DateTime(2026, 12, 1, 10);
    stats = Stats(
      send: (n) async {
        if (offline) throw StateError('offline');
        sent.add(n);
      },
      now: () => now,
    );
  });

  test('returnEvent: الأعلى المنطبق فقط', () {
    expect(returnEvent(0), isNull);
    expect(returnEvent(1), 'return_d1');
    expect(returnEvent(6), 'return_d1');
    expect(returnEvent(7), 'return_d7');
    expect(returnEvent(29), 'return_d7');
    expect(returnEvent(30), 'return_d30');
    expect(returnEvent(400), 'return_d30');
  });

  test('أول تشغيل مرة واحدة فقط ولو فُتح التطبيق مراراً في اليوم نفسه', () async {
    await stats.onOpen();
    await stats.onOpen();
    await stats.onOpen();
    expect(sent, ['first_open']);
  });

  test('العودة بعد يوم و7 و30 مرة واحدة لكل منها', () async {
    await stats.onOpen();
    now = now.add(const Duration(days: 1));
    await stats.onOpen();
    await stats.onOpen();
    now = now.add(const Duration(days: 6)); // اليوم 7
    await stats.onOpen();
    now = now.add(const Duration(days: 23)); // اليوم 30
    await stats.onOpen();
    await stats.onOpen();
    expect(sent, ['first_open', 'return_d1', 'return_d7', 'return_d30']);
  });

  test('من يعود لأول مرة في اليوم 8 يُحسب d7 فقط لا d1', () async {
    await stats.onOpen();
    now = now.add(const Duration(days: 8));
    await stats.onOpen();
    expect(sent, ['first_open', 'return_d7']);
  });

  test('أول حفظ: فقط عند وجود عنصر، ومرة واحدة', () async {
    await stats.onItems(0);
    expect(sent, isEmpty);
    await stats.onItems(1);
    await stats.onItems(5);
    expect(sent, ['first_save']);
  });

  test('فشل الإرسال (بلا إنترنت) لا يُعدّ مُرسَلاً ويُعاد لاحقاً', () async {
    offline = true;
    await stats.onOpen();
    expect(sent, isEmpty);
    offline = false;
    await stats.onOpen();
    expect(sent, ['first_open']);
  });

  test('إيقاف الإحصاءات: لا يُرسل شيء ولا يُخزَّن شيء', () async {
    await stats.setOn(false);
    await stats.onOpen();
    await stats.onItems(3);
    expect(sent, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(Stats.installKey), isNull);
  });

  test('الأحداث المرسلة ضمن المسموح فقط (يطابق قيد قاعدة البيانات)', () async {
    await stats.onOpen();
    now = now.add(const Duration(days: 40));
    await stats.onOpen();
    await stats.onItems(1);
    for (final e in sent) {
      expect(kStatEvents, contains(e));
    }
  });
}
