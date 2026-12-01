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
