import 'package:shared_preferences/shared_preferences.dart';

/// قياس مجهول بلا أي بيانات تعريفية: أسماء أحداث فقط (بلا معرّف جهاز أو مستخدم
/// ولا محتوى). الأحداث: first_open، first_save، return_d1، return_d7، return_d30.
/// return_dN = أول فتح للتطبيق بعد N يوماً أو أكثر من أول تشغيل (الأعلى المنطبق فقط).
typedef StatSender = Future<void> Function(String name);

const kStatEvents = {'first_open', 'first_save', 'return_d1', 'return_d7', 'return_d30'};

/// حدث العودة المناسب لعدد الأيام منذ أول تشغيل (الأعلى منها فقط).
String? returnEvent(int daysSinceInstall) {
  if (daysSinceInstall >= 30) return 'return_d30';
  if (daysSinceInstall >= 7) return 'return_d7';
  if (daysSinceInstall >= 1) return 'return_d1';
  return null;
}

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Stats {
  Stats({required this.send, DateTime Function()? now}) : _now = now ?? DateTime.now;

  final StatSender send;
  final DateTime Function() _now;

  static const onKey = 'stats_on';
  static const installKey = 'stats_install_day';
  static const sentKey = 'stats_sent';

  /// مفعّل افتراضياً ويمكن إيقافه من الإعدادات.
  Future<bool> isOn() async =>
      (await SharedPreferences.getInstance()).getBool(onKey) ?? true;

  Future<void> setOn(bool v) async =>
      (await SharedPreferences.getInstance()).setBool(onKey, v);

  /// عند فتح التطبيق: أول تشغيل ثم أحداث العودة.
  Future<void> onOpen() async {
    if (!await isOn()) return;
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime(_now().year, _now().month, _now().day);
    var inst = prefs.getString(installKey);
    if (inst == null) {
      inst = _day(today);
      await prefs.setString(installKey, inst);
    }
    await _once('first_open');
    final p = inst.split('-').map(int.parse).toList();
    final days = today.difference(DateTime(p[0], p[1], p[2])).inDays;
    final ev = returnEvent(days);
    if (ev != null) await _once(ev);
  }

  /// عند وجود عنصر محفوظ لأول مرة على الجهاز.
  Future<void> onItems(int count) async {
    if (count <= 0 || !await isOn()) return;
    await _once('first_save');
  }

  /// قفل: عمليات _once تُنفَّذ واحدة تلو الأخرى، فلا يُرسَل الحدث مرتين
  /// (مثل onOpen عند البدء والعودة معاً) ولا تضيع كتابة قائمة المُرسَل.
  Future<void> _lock = Future.value();

  /// يرسل الحدث مرة واحدة فقط؛ إن فشل الإرسال (بلا إنترنت) يُعاد لاحقاً.
  Future<void> _once(String name) {
    final run = _lock.then((_) => _onceUnlocked(name));
    _lock = run.catchError((_) {});
    return run;
  }

  Future<void> _onceUnlocked(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final sent = prefs.getStringList(sentKey) ?? <String>[];
    if (sent.contains(name)) return;
    try {
      await send(name);
    } catch (_) {
      return;
    }
    await prefs.setStringList(sentKey, [...sent, name]);
  }
}
