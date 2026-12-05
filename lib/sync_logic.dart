import 'models.dart';

/// منطق المزامنة الصرف (بلا شبكة ولا تخزين) كي يمكن اختباره.

ItemType parseType(Object? t) {
  if (t is String) {
    final v = ItemType.values.asNameMap()[t];
    if (v != null) return v;
  }
  return ItemType.text;
}

List<String> parseTags(Object? t) =>
    ((t as List?) ?? const []).map((e) => e.toString()).toList();

/// نسخة الخادم أحدث: نطبّق كل الحقول التي تتغيّر فعلاً، ومنها النص والنوع.
/// عناصر الصور محلية فقط، فنحمي اسم الملف من الاستبدال.
void applyRemoteItem(Item it, Map<String, dynamic> r, DateTime remoteUpdated) {
  if (it.type != ItemType.image) {
    final c = r['content'];
    if (c is String) it.content = c;
    it.type = parseType(r['type']);
  }
  it.pinned = r['pinned'] ?? false;
  it.fav = r['fav'] ?? false;
  it.ws = r['ws'] as String?;
  it.tags = parseTags(r['tags']);
  it.updatedAt = remoteUpdated;
}

Item itemFromRemote(Map<String, dynamic> r) => Item(
      id: r['id'],
      type: parseType(r['type']),
      content: r['content'] ?? '',
      createdAt: DateTime.parse(r['created_at']),
      updatedAt: DateTime.parse(r['updated_at']).toUtc(),
      pinned: r['pinned'] ?? false,
      fav: r['fav'] ?? false,
      ws: r['ws'] as String?,
      tags: parseTags(r['tags']),
    );

/// عناصر أضافها الكود الأصلي (QuickSave) إلى التخزين أثناء عملية طويلة
/// ولم تصل إلى الذاكرة. لا نُرجع:
///  - ما كان في الذاكرة عند بدء العملية ثم حُذف أثناءها (يبقى محذوفاً)،
///  - ما هو في الذاكرة الآن،
///  - ما استُثني صراحة (قائمة الحذف، أو حُذف من الخادم).
List<Item> externalAdds({
  required Set<String> before,
  required Iterable<String> inMemory,
  required List<Item> disk,
  Set<String> exclude = const {},
}) {
  final now = inMemory.toSet();
  return [
    for (final d in disk)
      if (!before.contains(d.id) && !now.contains(d.id) && !exclude.contains(d.id)) d
  ];
}

/// قراءة آمنة لقائمة العناصر المخزّنة: عنصر تالف لا يُسقط البقية.
List<Item> parseItemsJson(List<dynamic> raw) {
  final out = <Item>[];
  for (final e in raw) {
    try {
      out.add(Item.fromJson(Map<String, dynamic>.from(e as Map)));
    } catch (_) {}
  }
  return out;
}

/// يجلب كل الصفوف على صفحات. يتقدّم بعدد ما عاد فعلاً (لا بحجم الصفحة)
/// فيعمل صحيحاً حتى لو كان سقف الخادم أقل من حجم الصفحة، ويتوقف عند صفحة فارغة.
Future<List<Map<String, dynamic>>> fetchAllPages(
  Future<List<Map<String, dynamic>>> Function(int from, int to) page, {
  int pageSize = 1000,
  int hardCap = 200000,
}) async {
  final out = <Map<String, dynamic>>[];
  var from = 0;
  while (out.length < hardCap) {
    final r = await page(from, from + pageSize - 1);
    if (r.isEmpty) break;
    out.addAll(r);
    from += r.length;
  }
  return out;
}

/// قائمة الحذف بعد المزامنة: نزيل فقط ما أُرسل فعلاً، ونُبقي ما أُضيف أثناءها.
Set<String> remainingTombs({
  required Iterable<String> storedNow,
  required Set<String> sent,
  required bool sentOk,
}) =>
    sentOk ? storedNow.toSet().difference(sent) : storedNow.toSet();

/// نتيجة دمج العناصر: صفوف تُرفع، وصفوف حذف (tombstones)، ومعرّفات حُذفت من الخادم.
class ItemMerge {
  final List<Map<String, dynamic>> up;
  final List<Map<String, dynamic>> upDel;
  final Set<String> goneIds;

  /// العناصر التي أُزيلت محلياً لأن الخادم حذفها (لحذف ملفات الصور المحلية).
  final List<Item> gone;
  ItemMerge(this.up, this.upDel, this.goneIds, [this.gone = const []]);

  /// أسماء ملفات الصور التي يجب حذفها من الجهاز.
  List<String> get goneImageFiles => [
        for (final g in gone)
          if (g.type == ItemType.image && g.content.isNotEmpty) g.content
      ];
}

/// يدمج عناصر الخادم [remote] مع [local] (يعدّل القائمة في مكانها).
/// [tomb] يجب أن تُقرأ **بعد** الجلب مباشرة، وإلا عاد عنصر حُذف أثناءه.
/// الدالة متزامنة بلا await كي لا يتخلّلها تعديل من واجهة المستخدم.
ItemMerge mergeItems({
  required List<Item> local,
  required Map<String, Map<String, dynamic>> remote,
  required Set<String> tomb,
  required DateTime now,
}) {
  final up = <Map<String, dynamic>>[];
  final upDel = <Map<String, dynamic>>[];
  for (final id in tomb.where((e) => !e.startsWith('w:'))) {
    final r = remote[id];
    if (r != null && r['deleted'] != true) {
      // نفس مفاتيح toRemote تماماً: اختلاف المفاتيح داخل الدفعة يجعل
      // الأعمدة الناقصة NULL (فيفشل user_id الافتراضي في سياسة RLS).
      upDel.add({
        'id': r['id'],
        'type': r['type'],
        'content': r['content'],
        'created_at': r['created_at'],
        'updated_at': now.toIso8601String(),
        'pinned': r['pinned'] ?? false,
        'fav': r['fav'] ?? false,
        'ws': r['ws'],
        'tags': r['tags'] ?? [],
        'deleted': true,
      });
    }
  }
  final gone = <Item>[];
  for (final it in local) {
    if (tomb.contains(it.id)) continue;
    final r = remote[it.id];
    if (r == null) {
      if (it.type != ItemType.image) up.add(it.toRemote());
    } else if (r['deleted'] == true) {
      // حذف على الخادم، لكن النسخة المحلية أحدث (تراجع أو استعادة من السلة
      // بعد مزامنة الحذف): نعيد رفعها بـ deleted=false بدل حذفها محلياً.
      final ru = DateTime.parse(r['updated_at']).toUtc();
      if (it.type != ItemType.image &&
          it.updatedAt.toUtc().isAfter(ru.add(const Duration(seconds: 1)))) {
        up.add(it.toRemote());
      } else {
        gone.add(it);
      }
    } else {
      final ru = DateTime.parse(r['updated_at']).toUtc();
      final lu = it.updatedAt.toUtc();
      if (lu.isAfter(ru.add(const Duration(seconds: 1)))) {
        up.add(it.toRemote());
      } else if (ru.isAfter(lu)) {
        applyRemoteItem(it, r, ru);
      }
    }
  }
  for (final g in gone) {
    local.remove(g);
  }
  final localIds = local.map((e) => e.id).toSet();
  for (final r in remote.values) {
    if (r['deleted'] != true &&
        !localIds.contains(r['id']) &&
        !tomb.contains(r['id'])) {
      local.add(itemFromRemote(r));
    }
  }
  return ItemMerge(up, upDel, gone.map((e) => e.id).toSet(), gone);
}

/// يضمن أن اختيار «حساب مختلف» (دمج/مسح/إلغاء) ينتهي قبل أي مزامنة،
/// ومن كل المسارات (مستمع الجلسة، onDone، المزامنة الدورية، بدء التطبيق).
class AdoptGate {
  final Future<bool> Function(String uid) _adopt;
  AdoptGate(this._adopt);

  String? _doneUid;
  String? _pendingUid;
  Future<bool>? _pending;

  /// المعرّف الذي اكتمل تبنّيه.
  String? get adoptedUid => _doneUid;

  bool isAdopted(String? uid) => uid != null && uid == _doneUid;

  /// يعيد true إن صار [uid] مُتبنّىً. الاستدعاءات المتزامنة تشترك في نفس العملية.
  Future<bool> ensure(String? uid) {
    if (uid == null) return Future.value(false);
    if (uid == _doneUid) return Future.value(true);
    if (_pending != null && _pendingUid == uid) return _pending!;
    _pendingUid = uid;
    final f = _adopt(uid).then((ok) {
      if (ok) _doneUid = uid;
      return ok;
    }).whenComplete(() {
      _pending = null;
      _pendingUid = null;
    });
    return _pending = f;
  }

  /// عند تسجيل الخروج يُعاد التقييم في الدخول التالي.
  void reset() => _doneUid = null;
}

/// يشغّل المزامنة واحدة تلو الأخرى. طلب يصل أثناء مزامنة جارية لا يُتجاهل:
/// تُعاد المزامنة مرة واحدة بعد انتهائها (وتُعدّ يدوية إن كان أي طلب يدوياً)،
/// فلا يضيع تعديل حدث أثناءها. طلبات كثيرة أثناءها تُدمج في إعادة واحدة.
class SyncRunner {
  final Future<void> Function(bool manual) _body;
  SyncRunner(this._body);

  bool _running = false;
  bool _again = false;
  bool _againManual = false;

  bool get running => _running;

  Future<void> run({bool manual = false}) async {
    if (_running) {
      _again = true;
      _againManual = _againManual || manual;
      return;
    }
    var m = manual;
    while (true) {
      _running = true;
      try {
        await _body(m);
      } catch (_) {
        // الأخطاء تُعالج داخل _body؛ لا نوقف إعادة التشغيل بسببها.
      } finally {
        _running = false;
      }
      if (!_again) break;
      m = _againManual;
      _again = false;
      _againManual = false;
    }
  }
}

/// هل يظهر تذكير التسجيل للمزامنة؟ بعد [minItems] عناصر لغير المسجّل،
/// ويعود بعد كل إغلاق عند [untilMs]، ويتوقف نهائياً بعد [maxDismiss] إغلاقات.
bool syncNudgeDue({
  required bool signedIn,
  required bool available,
  required int items,
  required int dismissed,
  required int untilMs,
  required int nowMs,
  int minItems = 5,
  int maxDismiss = 3,
}) =>
    !signedIn &&
    available &&
    items >= minItems &&
    dismissed < maxDismiss &&
    nowMs >= untilMs;
