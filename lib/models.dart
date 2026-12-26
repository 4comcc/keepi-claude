// نماذج البيانات (بلا اعتماد على واجهة Flutter ليسهل اختبارها).

/// عدد ألوان البطاقات الجاهزة (الألوان نفسها في الواجهة).
const kCardColorCount = 8;

enum ItemType { text, link, image, video }

class Item {
  final String id;
  ItemType type;
  String content; // نص، رابط، أو اسم ملف الصورة
  final DateTime createdAt;
  DateTime updatedAt;
  bool pinned;
  bool fav;
  String? ws;
  List<String> tags;

  static const _np = '\u200bnote:';
  String get note {
    for (final t in tags) {
      if (t.startsWith(_np)) return t.substring(_np.length);
    }
    return '';
  }

  set note(String v) {
    tags.removeWhere((t) => t.startsWith(_np));
    if (v.trim().isNotEmpty) tags.add('$_np${v.trim()}');
  }

  /// لون البطاقة يُحفظ كوسم خفي (مثل الملاحظة) فيُزامَن دون تغيير قاعدة البيانات.
  static const _cp = '\u200bcolor:';

  /// فهرس اللون في [kCardColors] أو null (اللون الافتراضي حسب النوع).
  int? get colorIdx {
    for (final t in tags) {
      if (t.startsWith(_cp)) {
        final i = int.tryParse(t.substring(_cp.length));
        if (i != null && i >= 0 && i < kCardColorCount) return i;
      }
    }
    return null;
  }

  set colorIdx(int? v) {
    tags.removeWhere((t) => t.startsWith(_cp));
    if (v != null && v >= 0 && v < kCardColorCount) tags.add('$_cp$v');
  }

  /// صور مُرفقة ببطاقة النص (أسماء ملفات في مجلد صور Keepi)، كوسم خفي يُزامَن.
  static const _ap = '\u200bimgs:';
  static List<String> attachmentsOf(Iterable tags) {
    for (final t in tags) {
      final s = '$t';
      if (s.startsWith(_ap)) {
        return s.substring(_ap.length).split('|').where((e) => e.isNotEmpty).toList();
      }
    }
    return const [];
  }

  List<String> get attachments => attachmentsOf(tags);

  set attachments(List<String> v) {
    tags.removeWhere((t) => t.startsWith(_ap));
    if (v.isNotEmpty) tags.add('$_ap${v.join('|')}');
  }

  /// عنوان اختياري لبطاقة النص (وسم خفي مثل الملاحظة، فيُزامَن دون تغيير قاعدة البيانات).
  static const _tp = '\u200btitle:';
  String get title {
    for (final t in tags) {
      if (t.startsWith(_tp)) return t.substring(_tp.length);
    }
    return '';
  }

  set title(String v) {
    tags.removeWhere((t) => t.startsWith(_tp));
    if (v.trim().isNotEmpty) tags.add('$_tp${v.trim()}');
  }

  /// العنوان المعروض: المكتوب، أو السطر الأول إن كان قصيراً وبعده نص (مع إزالة * حوله).
  /// يعيد (العنوان، باقي النص).
  (String, String) get titleAndBody {
    final t = title;
    if (t.isNotEmpty) return (t, content);
    final i = content.indexOf('\n');
    if (type != ItemType.text || i <= 0) return ('', content);
    final first = content.substring(0, i).trim();
    final rest = content.substring(i + 1).trim();
    if (first.isEmpty || first.length > 60 || rest.isEmpty) return ('', content);
    final clean = first.replaceAll(RegExp(r'^[*_~\s]+|[*_~\s]+$'), '');
    if (clean.isEmpty) return ('', content);
    return (clean, rest);
  }

  /// وسم لا يظهر ولا يدخل في البحث (اللون). الملاحظة تدخل في البحث.
  static bool isColorTag(String t) => t.startsWith(_cp);

  List<String> get shownTags =>
      tags
          .where((t) =>
              !t.startsWith(_np) &&
              !t.startsWith(_cp) &&
              !t.startsWith(_tp) &&
              !t.startsWith(_ap))
          .toList();

  Item({
    required this.id,
    required this.type,
    required this.content,
    required this.createdAt,
    DateTime? updatedAt,
    this.pinned = false,
    this.fav = false,
    this.ws,
    List<String>? tags,
  })  : tags = tags ?? [],
        updatedAt = updatedAt ?? createdAt;

  static final urlRe = RegExp(r'https?://[^\s]+');
  static final _videoRes = <RegExp>[
    RegExp(r'https?://(?:[\w-]+\.)*(?:youtube\.com|youtu\.be|tiktok\.com|vimeo\.com|dailymotion\.com|twitch\.tv|fb\.watch)(?:[/?#]\S*)?', caseSensitive: false),
    RegExp(r'https?://(?:[\w-]+\.)*instagram\.com/(?:reels?|tv|p)/\S*', caseSensitive: false),
    RegExp(r'https?://(?:[\w-]+\.)*facebook\.com/(?:watch|reel|share/[vr]|[^\s/]+/videos)\S*', caseSensitive: false),
  ];

  /// رابط الفيديو إن كان المحتوى يتضمن رابط منصة فيديو (يُشتق ولا يُخزَّن).
  /// رابط عودة تسجيل الدخول (Supabase/Google) ليس محتوى للحفظ؛ يُتجاهل ويُخفى.
  static bool isAuthJunk(String s) =>
      s.trim().toLowerCase().startsWith('io.supabase.keepi://');

  /// هل النص رابط فيديو معروف (يوتيوب، تيك توك، …)؟
  static bool isVideoUrl(String u) =>
      urlRe.hasMatch(u) && _videoRes.any((r) => r.hasMatch(u));

  /// هل النص كله رابط ويب واحد صالح؟
  static bool isWebUrl(String u) {
    final t = u.trim();
    if (t.contains(RegExp(r'\s'))) return false;
    final uri = Uri.tryParse(t);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.contains('.');
  }

  String? get videoUrl {
    if (type == ItemType.image) return null;
    for (final m in urlRe.allMatches(content)) {
      final u = m.group(0)!;
      if (_videoRes.any((r) => r.hasMatch(u))) return u;
    }
    return null;
  }

  /// الكابشن = النص المصاحب للرابط.
  String get caption {
    final u = videoUrl;
    return u == null ? '' : content.replaceFirst(u, '').trim();
  }

  ItemType get kind => videoUrl != null ? ItemType.video : type;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        'pinned': pinned,
        'fav': fav,
        'ws': ws,
        'tags': tags,
        'updatedAt': updatedAt.toIso8601String(),
      };

  Map<String, dynamic> toRemote({bool deleted = false}) => {
        'id': id,
        'type': type.name,
        'content': content,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': (deleted ? DateTime.now() : updatedAt).toUtc().toIso8601String(),
        'pinned': pinned,
        'fav': fav,
        'ws': ws,
        'tags': tags,
        'deleted': deleted,
      };

  factory Item.fromJson(Map<String, dynamic> j) => Item(
        id: j['id'],
        type: ItemType.values.byName(j['type']),
        content: j['content'],
        createdAt: DateTime.parse(j['createdAt']),
        pinned: j['pinned'] ?? false,
        fav: j['fav'] ?? false,
        ws: j['ws'] as String?,
        tags: ((j['tags'] as List?) ?? []).map((e) => e.toString()).toList(),
        updatedAt: j['updatedAt'] == null ? null : DateTime.tryParse(j['updatedAt']),
      );
}

class Workspace {
  final String id;
  String name;
  DateTime updatedAt;
  Workspace(this.id, this.name, [DateTime? u])
      : updatedAt = u ?? DateTime.fromMillisecondsSinceEpoch(0);
  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'updatedAt': updatedAt.toIso8601String()};
  Map<String, dynamic> toRemote({bool deleted = false}) => {
        'id': id,
        'name': name,
        'updated_at': (deleted || updatedAt.millisecondsSinceEpoch == 0
                ? DateTime.now()
                : updatedAt)
            .toUtc()
            .toIso8601String(),
        'deleted': deleted,
      };
  factory Workspace.fromJson(Map<String, dynamic> j) => Workspace(
      j['id'],
      j['name'],
      j['updatedAt'] == null ? null : DateTime.tryParse(j['updatedAt']));
}
