import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'build_flags.dart';

/// مصدر التحديث المتاح.
enum UpdateKind { play, apk, web }

class UpdateOffer {
  final UpdateKind kind;
  final int? number;
  const UpdateOffer(this.kind, [this.number]);
}

/// يكتشف وجود إصدار أحدث حسب طريقة التثبيت:
/// - نسخة المتجر: تحديث Google Play المرن داخل التطبيق.
/// - الـ APK المباشر: آخر إصدار على GitHub.
/// - الويب: ملف keepi_build.txt المنشور مع الموقع.
/// لا يزعج المستخدم: إن أجّل يُذكَّر بعد يومين أو عند صدور إصدار أحدث.
class Updater {
  static const apkUrl =
      'https://github.com/4comcc/keepi-claude/releases/download/latest/Keepi.apk';
  static const _snoozeKey = 'upd_snooze_until';
  static const _snoozeNumKey = 'upd_snooze_num';

  /// رقم البناء الحالي من الوسم المختوم في CI (مثل v63 أو web41)، أو null للنسخ المحلية.
  static int? currentNumber(String label) {
    final m = RegExp(r'(\d+)$').firstMatch(label);
    return m == null ? null : int.tryParse(m.group(1)!);
  }

  static Future<UpdateOffer?> check(String buildLabel) async {
    try {
      final cur = currentNumber(buildLabel);
      if (kIsWeb) {
        if (cur == null) return null;
        final r = await http
            .get(Uri.base.resolve(
                'keepi_build.txt?t=${DateTime.now().millisecondsSinceEpoch}'))
            .timeout(const Duration(seconds: 8));
        final n = int.tryParse(r.body.trim());
        if (r.statusCode == 200 && n != null && n > cur) {
          return UpdateOffer(UpdateKind.web, n);
        }
        return null;
      }
      if (defaultTargetPlatform != TargetPlatform.android) return null;
      if (kStore) {
        final info = await InAppUpdate.checkForUpdate();
        if (info.updateAvailability == UpdateAvailability.updateAvailable &&
            info.flexibleUpdateAllowed) {
          final n = info.availableVersionCode;
          if (await _snoozed(n)) return null;
          return UpdateOffer(UpdateKind.play, n);
        }
        return null;
      }
      if (cur == null) return null;
      final r = await http.get(
          Uri.parse(
              'https://api.github.com/repos/4comcc/keepi-claude/releases/latest'),
          headers: {
            'Accept': 'application/vnd.github+json'
          }).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return null;
      final m = RegExp(r'"name"\s*:\s*"Keepi v(\d+)"').firstMatch(r.body);
      final n = m == null ? null : int.tryParse(m.group(1)!);
      if (n == null || n <= cur || await _snoozed(n)) return null;
      return UpdateOffer(UpdateKind.apk, n);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> _snoozed(int? n) async {
    final p = await SharedPreferences.getInstance();
    final until = p.getInt(_snoozeKey) ?? 0;
    final num = p.getInt(_snoozeNumKey) ?? 0;
    final newer = n != null && n > num;
    return !newer && DateTime.now().millisecondsSinceEpoch < until;
  }

  /// «لاحقاً»: لا نذكّر قبل يومين، إلا إذا صدر إصدار أحدث.
  static Future<void> snooze(int? n) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_snoozeKey,
        DateTime.now().add(const Duration(days: 2)).millisecondsSinceEpoch);
    await p.setInt(_snoozeNumKey, n ?? 0);
  }

  /// تنزيل تحديث المتجر في الخلفية؛ يعيد true عند اكتمال التنزيل.
  static Future<bool> startPlay() async {
    try {
      final r = await InAppUpdate.startFlexibleUpdate();
      return r == AppUpdateResult.success;
    } catch (_) {
      return false;
    }
  }

  static Future<void> completePlay() async {
    try {
      await InAppUpdate.completeFlexibleUpdate();
    } catch (_) {}
  }
}
