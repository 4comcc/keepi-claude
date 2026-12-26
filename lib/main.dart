import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_view.dart';
import 'build_flags.dart';
import 'clip_hash.dart';
import 'text_view.dart';
import 'edit_page.dart';
import 'help.dart';
import 'image_view.dart';
import 'link_text.dart';
import 'updater.dart';
import 'attach_view.dart';
import 'intro_view.dart';
import 'l10n.dart';
import 'models.dart';
import 'sync.dart';
import 'stats.dart';
import 'sync_logic.dart';

/// يُستبدل أثناء البناء برقم البناء، لتتأكد أي نسخة مثبتة عندك.
const kBuildLabel = 'dev';
bool kIntroDone = true;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await L.load();
  await ThemeCtl.load();
  kIntroDone = kIsWeb ||
      ((await SharedPreferences.getInstance()).getBool('intro_done') ?? false);
  await SyncService.init();
  runApp(const QuickKeepApp());
}

/// هوية كويك كيب: أخضر مائل للزمردي + كهرماني.
/// خط الشعار (اسم Keepi فقط). بقية النصوص بخط النظام.
const kBrandFont = 'Tajawal';

class Brand {
  static const tealLight = Color(0xFF2BA58A);
  static const tealMid = Color(0xFF1E6F5C);
  static const tealDeep = Color(0xFF145A4A);
  static const tealDarkest = Color(0xFF0F4A3D);
  static const amber = Color(0xFFFFB703);
  static const onAmber = Color(0xFF3B2A00);
  static const mint = Color(0xFFB2D6CD);
  static const bgLight = Color(0xFFF2F8F6);
  static const bgDark = Color(0xFF0C1A16);
  static const surfaceDark = Color(0xFF15281F);
}

/// ألوان البطاقات الجاهزة (متناغمة مع هوية Keepi)، والترتيب ثابت لأنه يُحفظ كفهرس.
const kCardColors = <Color>[
  Color(0xFF2BA58A), // أخضر
  Color(0xFFFFB703), // كهرماني
  Color(0xFFE5484D), // أحمر
  Color(0xFFF28C38), // برتقالي
  Color(0xFF3C8DAD), // أزرق
  Color(0xFF8B6BD1), // بنفسجي
  Color(0xFFD6579C), // وردي
  Color(0xFF7A8B86), // رمادي
];

class QuickKeepApp extends StatelessWidget {
  const QuickKeepApp({super.key});

  ThemeData _theme(Brightness b) {
    final dark = b == Brightness.dark;
    final base = ColorScheme.fromSeed(seedColor: Brand.tealMid, brightness: b);
    final scheme = base.copyWith(
      primary: dark ? const Color(0xFF5FD3B3) : Brand.tealMid,
      onPrimary: dark ? Brand.tealDarkest : Colors.white,
      secondary: Brand.amber,
      onSecondary: Brand.onAmber,
      surface: dark ? Brand.surfaceDark : Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      // خط النظام للواجهة والقراءة؛ Tajawal للشعار فقط (kBrandFont)
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? Brand.bgDark : Brand.bgLight,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF244036) : Brand.tealDarkest,
        contentTextStyle:
            const TextStyle(color: Colors.white),
        actionTextColor: Brand.amber,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeCtl.mode,
      builder: (context, tm, _) => ValueListenableBuilder<Locale>(
      valueListenable: L.locale,
      builder: (context, loc, _) => MaterialApp(
      title: 'Keepi',
      debugShowCheckedModeBanner: false,
      locale: loc,
      supportedLocales: [for (final c in L.names.keys) Locale(c)],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: tm,
      home: const HomePage(),
    )));
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const _prefsKey = 'items_v1';
  static const _suggestKey = 'suggest_clip';
  static const _bubbleCh = MethodChannel('keepi/bubble');
  static const _bubbleKey = 'bubble_on';
  bool _bubbleOn = false;
  bool _shotOn = false;
  int? _shotId;

  Future<void> _checkShot() async {
    if (kStore || !_shotOn || !_ready || !mounted) return;
    try {
      // null يعني لا لقطة جديدة (أو حُفظت بالزر العائم/المشاركة): نخفي البطاقة.
      final id = await _bubbleCh.invokeMethod<int>('latestShot');
      if (mounted && id != _shotId) setState(() => _shotId = id);
    } catch (_) {}
  }

  Future<void> _toggleShot(bool on) async {
    final prefs = await SharedPreferences.getInstance();
    if (on) {
      bool ok = false;
      try {
        ok = await _bubbleCh.invokeMethod<bool>('requestShotPerm') == true;
      } catch (_) {}
      if (!ok) {
        _toast(tr('يلزم السماح بقراءة الصور'));
        return;
      }
    }
    await prefs.setBool('shot_on', on);
    setState(() {
      _shotOn = on;
      if (!on) _shotId = null;
    });
    if (on) _checkShot();
  }

  Future<void> _saveShot() async {
    final id = _shotId;
    if (id == null) return;
    setState(() => _shotId = null);
    try {
      await _bubbleCh.invokeMethod('saveShot', id);
      await _loadItems();
      if (mounted) setState(() {});
      _toast(tr('تم الحفظ'));
    } catch (_) {
      _toast(tr('تعذّر الحفظ'));
    }
  }

  Future<void> _dismissShot() async {
    final id = _shotId;
    setState(() => _shotId = null);
    if (id != null) {
      try {
        await _bubbleCh.invokeMethod('dismissShot', id);
      } catch (_) {}
    }
  }

  Future<void> _bubbleSync() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _bubbleOn = prefs.getBool(_bubbleKey) ?? false;
      _shotOn = !kStore && (prefs.getBool('shot_on') ?? false);
      if (!_bubbleOn) return;
      if (await _bubbleCh.invokeMethod<bool>('canDraw') == true) {
        await _bubbleCh.invokeMethod('start');
      }
    } catch (_) {}
  }

  Future<void> _toggleBubble(bool on) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      if (on) {
        if (await _bubbleCh.invokeMethod<bool>('canDraw') != true) {
          await prefs.setBool(_bubbleKey, true);
          setState(() => _bubbleOn = true);
          _toast(tr('اسمح بالظهور فوق التطبيقات ثم ارجع إلى Keepi'));
          await _bubbleCh.invokeMethod('requestPermission');
          return;
        }
        final ok = await _bubbleCh.invokeMethod<bool>('start') == true;
        if (!ok) {
          _toast(tr('تعذّر تشغيل الزر العائم'));
          return;
        }
      } else {
        await _bubbleCh.invokeMethod('stop');
      }
      await prefs.setBool(_bubbleKey, on);
      setState(() => _bubbleOn = on);
    } catch (_) {
      _toast(tr('تعذّر تشغيل الزر العائم'));
    }
  }
  static const _lastClipKey = 'last_clip_h'; // بصمة فقط، لا النص
  static const _legacyClipKey = 'last_clip'; // كان يخزّن النص الخام

  final List<Item> _items = [];
  final _search = TextEditingController();
  String _query = '';
  ItemType? _filter;
  final List<Workspace> _workspaces = [];
  String? _wsFilter;
  bool _favOnly = false;
  static const _wsKey = 'workspaces_v1';
  late Directory _imgDir;
  StreamSubscription? _shareSub;
  bool _ready = false;
  bool _suggest = true;
  bool _galleryCopy = false;
  String? _lastClipHash;
  String? _suggestion; // نص مقترح للحفظ من الحافظة

  bool get _dark => Theme.of(context).brightness == Brightness.dark;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    L.locale.addListener(_onLang);
    _authSub = SyncService.authChanges.listen((_) async {
      if (!SyncService.signedIn) {
        _gate.reset();
        if (mounted) setState(() {});
        return;
      }
      final ok = await _gate.ensure(SyncService.uid);
      if (ok && SyncService.signedIn) _closeAuthRoute();
      if (mounted) setState(() {});
      _sync();
    });
    _init();
  }

  late final AdoptGate _gate = AdoptGate(_adoptOwner);

  // قياس مجهول (بلا هوية): انظر lib/stats.dart
  late final Stats _stats =
      Stats(send: (n) => SyncService.insertEvent(n, kBuildLabel));
  bool _statsOn = true;

  void _onLang() {
    if (mounted) setState(() {});
  }

  DateTime? _pausedAt;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final t = _pausedAt;
      _pausedAt = null;
      if (t != null &&
          DateTime.now().difference(t).inMinutes >= 5 &&
          (_query.isNotEmpty || _searching)) {
        setState(() {
          _search.clear();
          _query = '';
          _searching = false;
        });
      }
    }
    if (state == AppLifecycleState.resumed && _ready) {
      // قد تضيف عناصر خارج التطبيق (قائمة تحديد النص)، فنعيد التحميل أولاً.
      _bubbleSync();
      if (!kIsWeb) _stats.onOpen();
      _loadItems().then((_) {
        _checkClipboard();
        _checkShot();
        _sync();
        // ما حُفظ بالزر العائم أو المشاركة والتطبيق مغلق: نجلب عنوان الفيديو الآن.
        _fillCaptions();
      });
    }
  }

  Future<void> _finishIntro() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('intro_done', true);
    if (mounted) setState(() => kIntroDone = true);
    // بعد المقدمة (أكملها أو تخطاها): شاشة دخول مُشجَّعة مع «لاحقاً».
    if (!SyncService.signedIn && SyncService.available) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !SyncService.signedIn) _openAuth(welcome: true);
      });
    }
  }

  // ───── تذكير التسجيل للمزامنة: بعد 5 عناصر، يعود بعد 7 أيام، 3 مرات كحد أقصى ─────
  static const _nudgeCountKey = 'sync_nudge_dismissed';
  static const _nudgeUntilKey = 'sync_nudge_until';
  int _nudgeDismissed = 0;
  int _nudgeUntil = 0;

  bool get _showNudge => syncNudgeDue(
        signedIn: SyncService.signedIn,
        available: SyncService.available,
        items: _items.length,
        dismissed: _nudgeDismissed,
        untilMs: _nudgeUntil,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );

  Future<void> _dismissNudge() async {
    final prefs = await SharedPreferences.getInstance();
    _nudgeDismissed++;
    _nudgeUntil = DateTime.now()
        .add(const Duration(days: 7))
        .millisecondsSinceEpoch;
    await prefs.setInt(_nudgeCountKey, _nudgeDismissed);
    await prefs.setInt(_nudgeUntilKey, _nudgeUntil);
    if (mounted) setState(() {});
  }

  Widget _nudgeCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 4, 6),
      decoration: BoxDecoration(
        color: _dark ? const Color(0xFF1C3A30) : const Color(0xFFE3F3EE),
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: Brand.amber.withValues(alpha: 0.7), width: 1.1),
      ),
      child: Row(children: [
        const Icon(Icons.cloud_upload_outlined, color: Brand.tealMid, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(tr('سجّل دخولك لتُحفظ عناصرك على السحابة'),
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        ),
        TextButton(
          onPressed: () => _openAuth(welcome: true),
          child: Text(tr('دخول'),
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        IconButton(
          tooltip: tr('إغلاق'),
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.close_rounded, size: 20),
          onPressed: _dismissNudge,
        ),
      ]),
    );
  }

  Future<void> _init() async {
    if (!kIsWeb) {
      final docs = await getApplicationDocumentsDirectory();
      _imgDir = Directory(p.join(docs.path, 'images'));
      await _imgDir.create(recursive: true);
    }
    final prefs = await SharedPreferences.getInstance();
    _suggest = prefs.getBool(_suggestKey) ?? true;
    _galleryCopy = prefs.getBool('gallery_copy') ?? false;
    _nudgeDismissed = prefs.getInt(_nudgeCountKey) ?? 0;
    _nudgeUntil = prefs.getInt(_nudgeUntilKey) ?? 0;
    _lastClipHash = prefs.getString(_lastClipKey);
    final legacy = prefs.getString(_legacyClipKey);
    if (legacy != null) {
      _lastClipHash ??= clipHash(legacy);
      await prefs.setString(_lastClipKey, _lastClipHash!);
      await prefs.remove(_legacyClipKey);
    }
    await _loadItems();
    _trashPurge();
    _bubbleSync();
    setState(() => _ready = true);
    if (!kIsWeb) {
      _statsOn = await _stats.isOn();
      _stats.onOpen();
    }
    _sync();
    _fillCaptions();
    _checkClipboard();
    Future.delayed(const Duration(seconds: 4), _checkUpdate);

    // استقبال المشاركة من التطبيقات الأخرى (أندرويد فقط)
    if (kIsWeb) return;
    final initial = await ReceiveSharingIntent.instance.getInitialMedia();
    if (initial.isNotEmpty) {
      await _handleShared(initial);
      ReceiveSharingIntent.instance.reset();
    }
    _shareSub =
        ReceiveSharingIntent.instance.getMediaStream().listen(_handleShared);
  }

  Future<void> _loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final w = prefs.getString(_wsKey);
      if (w != null) {
        _workspaces
          ..clear()
          ..addAll((jsonDecode(w) as List)
              .map((e) => Workspace.fromJson(e as Map<String, dynamic>)));
      }
    } catch (_) {}
    await prefs.reload();
    final raw = prefs.getString(_prefsKey);
    final loaded = <Item>[];
    if (raw != null) {
      for (final e in jsonDecode(raw) as List) {
        loaded.add(Item.fromJson(e as Map<String, dynamic>));
      }
    }
    _items
      ..clear()
      ..addAll(loaded);
    if (!kIsWeb) _stats.onItems(_items.length);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _authSub?.cancel();
    L.locale.removeListener(_onLang);
    WidgetsBinding.instance.removeObserver(this);
    _shareSub?.cancel();
    _undoTimer?.cancel();
    _pasteOkTimer?.cancel();
    _search.dispose();
    _quick.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _prefsKey, jsonEncode(_items.map((e) => e.toJson()).toList()));
    if (!kIsWeb) _stats.onItems(_items.length);
    _scheduleSync();
  }

  /// حفظ آمن بعد عملية طويلة (مزامنة/جلب عناوين): نعيد قراءة التخزين أولاً
  /// ونضمّ ما أضافه الكود الأصلي (QuickSave) أثناءها بدل أن نمسحه.
  Future<void> _saveKeepingExternal(Set<String> before,
      {Set<String> exclude = const {}, bool schedule = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(_prefsKey);
    if (raw != null) {
      try {
        final extra = externalAdds(
          before: before,
          inMemory: _items.map((e) => e.id),
          disk: parseItemsJson(jsonDecode(raw) as List),
          exclude: exclude,
        );
        if (extra.isNotEmpty) {
          _items.addAll(extra);
          if (mounted) setState(() {});
        }
      } catch (_) {}
    }
    await prefs.setString(
        _prefsKey, jsonEncode(_items.map((e) => e.toJson()).toList()));
    if (schedule) _scheduleSync();
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  bool _isLink(String s) {
    final u = Uri.tryParse(s.trim());
    return u != null &&
        (u.scheme == 'http' || u.scheme == 'https') &&
        u.host.isNotEmpty;
  }

  /// عند فتح التطبيق: إن وُجد نص جديد في الحافظة لم يُحفظ، نقترح حفظه.
  Future<void> _checkClipboard() async {
    if (kIsWeb || !_suggest || !_ready || !mounted) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) return;
    final h = clipHash(text);
    if (h == _lastClipHash) return;
    _lastClipHash = h;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastClipKey, h);
    if (_items.any((e) => e.content == text)) return;
    if (mounted) setState(() => _suggestion = text);
  }

  Future<void> _toggleSuggest() async {
    setState(() {
      _suggest = !_suggest;
      if (!_suggest) _suggestion = null;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_suggestKey, _suggest);
    _toast(_suggest ? tr('اقتراح الحفظ مفعّل') : tr('اقتراح الحفظ متوقف'));
  }

  Future<Item?> _addText(String text) async {
    final t = text.trim();
    if (t.isEmpty || Item.isAuthJunk(t)) return null;
    final it = Item(
      id: _newId(),
      type: _isLink(t) ? ItemType.link : ItemType.text,
      content: t,
      createdAt: DateTime.now(),
      ws: _wsFilter,
    );
    _items.insert(0, it);
    await _save();
    if (mounted) setState(() {});
    _fillCaptions();
    return it;
  }

  /// رسالة الحفظ حسب نوع المحفوظ.
  String _savedMsg(Item it) {
    switch (it.kind) {
      case ItemType.video:
        return tx('تم حفظ رابط الفيديو', 'Video link saved');
      case ItemType.link:
        return tx('تم حفظ الرابط', 'Link saved');
      case ItemType.image:
        return tx('تم حفظ الصورة', 'Image saved');
      case ItemType.text:
        return tx('تم حفظ النص', 'Text saved');
    }
  }

  /// حفظ نص مع رسالة فيها «تراجع» يحذف العنصر الجديد نهائياً (لا إلى السلة).
  Future<void> _addTextWithUndo(String text, [String? msg]) async {
    final it = await _addText(text);
    if (it == null) return;
    _showUndo(msg ?? _savedMsg(it), () async {
      _items.removeWhere((e) => e.id == it.id);
      await _addTomb(it.id); // إن كانت المزامنة رفعته فعلاً
      await _save();
      if (mounted) setState(() {});
    });
  }

  /// ينسخ الصورة إلى مجلد التطبيق ويضيفها. يرجع false عند أي فشل (ملف مفقود/فارغ/تعذّر النسخ)
  /// دون ترك ملف ناقص.
  /// يختار صوراً من المعرض (بلا إذن) وينسخها إلى مجلد Keepi؛ يعيد أسماءها.
  Future<List<String>> _pickAttachments() async {
    final out = <String>[];
    try {
      final xs = await ImagePicker().pickMultiImage(imageQuality: 85);
      for (final x in xs) {
        final name = '${_newId()}${p.extension(x.path)}';
        await File(x.path).copy(p.join(_imgDir.path, name));
        out.add(name);
      }
    } catch (_) {}
    return out;
  }

  Future<bool> _addImageFile(String path) async {
    File? dest;
    try {
      final src = File(path);
      if (!await src.exists() || await src.length() == 0) return false;
      final name = '${_newId()}${p.extension(path)}';
      dest = File(p.join(_imgDir.path, name));
      await src.copy(dest.path);
      _items.insert(
        0,
        Item(
          id: _newId(),
          type: ItemType.image,
          content: name,
          createdAt: DateTime.now(),
          ws: _wsFilter,
        ),
      );
      await _save();
      if (mounted) setState(() {});
      return true;
    } catch (_) {
      try {
        if (dest != null && await dest.exists()) await dest.delete();
      } catch (_) {}
      return false;
    }
  }

  Future<void> _handleShared(List<SharedMediaFile> files) async {
    var ok = 0, failed = 0;
    Item? last;
    for (final f in files) {
      if (f.type == SharedMediaType.image) {
        if (await _addImageFile(f.path)) {
          ok++;
        } else {
          failed++;
        }
      } else if (f.type == SharedMediaType.text ||
          f.type == SharedMediaType.url) {
        last = await _addText(f.path);
        ok++;
      }
    }
    if (failed == 0 && ok == 1 && files.length == 1) {
      _toast(files.first.type == SharedMediaType.image
          ? tx('تم حفظ الصورة', 'Image saved')
          : last != null
              ? _savedMsg(last)
              : tr('تم الحفظ'));
    } else if (failed == 0) {
      _toast(tr('تم الحفظ'));
    } else if (ok == 0) {
      _toast(tr('تعذّر الحفظ'));
    } else {
      _toast(tx('تم حفظ بعض العناصر وتعذّر الباقي',
          'Some items were saved, others failed'));
    }
  }

  Future<void> _pasteAndSave() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      _toast(tr('الحافظة فارغة (النص فقط)'));
      return;
    }
    setState(() => _suggestion = null);
    await _addTextWithUndo(text);
    // تأكيد بصري: أيقونة الزر تصبح ✓ لثانية، مثل الزر العائم.
    _pasteOkTimer?.cancel();
    if (mounted) setState(() => _pasteOk = true);
    _pasteOkTimer = Timer(const Duration(seconds: 1), () {
      if (mounted) setState(() => _pasteOk = false);
    });
  }

  bool _pasteOk = false;
  Timer? _pasteOkTimer;

  Future<void> _pickImage(ImageSource src) async {
    try {
      final x = await ImagePicker().pickImage(source: src, imageQuality: 85);
      if (x == null) return;
      if (!await _addImageFile(x.path)) {
        _toast(tx('تعذّر حفظ الصورة', 'Could not save the image'));
      }
    } catch (_) {
      _toast(tx('تعذّر حفظ الصورة', 'Could not save the image'));
    }
  }

  /// «إضافة صورة»: منتقي الصور في Android (Photo Picker) لاختيار صورة أو أكثر
  /// دون أي إذن لقراءة الصور؛ تُنسخ كل صورة إلى تخزين التطبيق.
  Future<void> _pickImages() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('img_tip_done') ?? false) && mounted) {
      await prefs.setBool('img_tip_done', true);
      await _showImageTip();
    }
    try {
      final xs = await ImagePicker().pickMultiImage(imageQuality: 85);
      if (xs.isEmpty) return;
      var ok = 0;
      for (final x in xs) {
        if (await _addImageFile(x.path)) ok++;
      }
      if (ok == xs.length) {
        _toast(ok == 1
            ? tx('تم حفظ الصورة', 'Image saved')
            : tx('تم حفظ {n} صور', '{n} images saved')
                .replaceAll('{n}', '$ok'));
      } else if (ok == 0) {
        _toast(tx('تعذّر حفظ الصورة', 'Could not save the image'));
      } else {
        _toast(tx('تم حفظ {n} من {m}؛ تعذّر الباقي',
                'Saved {n} of {m}; the rest failed')
            .replaceAll('{n}', '$ok')
            .replaceAll('{m}', '${xs.length}'));
      }
    } catch (_) {
      _toast(tx('تعذّر فتح الصور', 'Could not open photos'));
    }
  }

  /// إرشاد يظهر مرة واحدة عند أول استخدام لإضافة الصور.
  Future<void> _showImageTip() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tx('طريقتان لإضافة الصور', 'Two ways to add photos')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tx('١) من هنا: اختر صورة أو أكثر من معرض هاتفك.',
                '1) From here: pick one or more photos from your gallery.')),
            const SizedBox(height: 10),
            Text(tx('٢) من أي تطبيق: افتح الصورة أو لقطة الشاشة، المس «مشاركة» ثم اختر Keepi.',
                '2) From any app: open a photo or screenshot, tap “Share”, then choose Keepi.')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tx('حسنًا', 'Got it')),
          ),
        ],
      ),
    );
  }

  /// حذف مع إمكانية التراجع.
  Future<void> _deleteWithUndo(Item it) async {
    final idx = _items.indexWhere((e) => e.id == it.id);
    if (idx < 0) return;
    _items.removeAt(idx);
    setState(() {}); // متزامن: مطلوب من Dismissible
    _addTomb(it.id).then((_) => _save());
    await _trashAdd(it);
    _showUndo(tr('تم الحذف'), () async {
      // وقت جديد كي يغلب حذفاً سبق أن وصل إلى الخادم.
      it.updatedAt = DateTime.now().toUtc();
      _items.insert(math.min(idx, _items.length), it);
      await _removeTomb(it.id);
      await _trashRemove(it.id);
      await _save();
      if (mounted) setState(() {});
    });
  }

  /// شريط رسالة مع «تراجع» لمدة قصيرة، يختفي عند لمس الشاشة.
  void _showUndo(String msg, Future<void> Function() onUndo) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final ctrl = messenger.showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: _undoDuration,
        // في Flutter الحديث يبقى شريط فيه زر حتى يُغلق يدوياً؛ نلغي ذلك.
        persist: false,
        action: SnackBarAction(label: tr('تراجع'), onPressed: onUndo),
      ),
    );
    // لا نعتمد على ctrl.closed وحده: مؤقّت احتياطي يغلقه بعد المدة.
    _undoBar = ctrl;
    _undoTimer?.cancel();
    _undoTimer = Timer(_undoDuration + const Duration(milliseconds: 500), () {
      if (identical(_undoBar, ctrl)) _hideUndo();
    });
    ctrl.closed.then((_) {
      if (identical(_undoBar, ctrl)) _undoBar = null;
    });
  }

  static const _undoDuration = Duration(seconds: 4);
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _undoBar;
  Timer? _undoTimer;

  /// يخفي شريط «تم الحذف / تراجع» عند أي إجراء آخر.
  void _hideUndo() {
    final c = _undoBar;
    if (c == null) return;
    _undoBar = null;
    _undoTimer?.cancel();
    try {
      c.close();
    } catch (_) {}
  }

  static const _trashKey = 'trash_v1';
  static const _trashDays = 30;

  Future<List<Map<String, dynamic>>> _trashLoad() async {
    final prefs = await SharedPreferences.getInstance();
    final out = <Map<String, dynamic>>[];
    for (final r in prefs.getStringList(_trashKey) ?? <String>[]) {
      try {
        out.add(jsonDecode(r) as Map<String, dynamic>);
      } catch (_) {}
    }
    return out;
  }

  Future<void> _trashSave(List<Map<String, dynamic>> l) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_trashKey, l.map(jsonEncode).toList());
  }

  Future<void> _trashAdd(Item it) async {
    final l = await _trashLoad();
    l.removeWhere((e) => e['id'] == it.id);
    l.insert(0, {...it.toJson(), 'deletedAt': DateTime.now().toIso8601String()});
    await _trashSave(l);
  }

  Future<void> _trashRemove(String id) async {
    final l = await _trashLoad();
    l.removeWhere((e) => e['id'] == id);
    await _trashSave(l);
  }

  Future<void> _trashFile(Map<String, dynamic> m) async {
    if (kIsWeb) return;
    final names = <String>[
      if (m['type'] == 'image') m['content'] as String,
      ...Item.attachmentsOf((m['tags'] as List?) ?? const []),
    ];
    for (final n in names) {
      final f = File(p.join(_imgDir.path, n));
      if (await f.exists()) await f.delete();
    }
  }

  /// يحذف نهائياً ما مضى عليه أكثر من 30 يوماً.
  Future<void> _trashPurge() async {
    final l = await _trashLoad();
    final cut = DateTime.now().subtract(const Duration(days: _trashDays));
    final keep = <Map<String, dynamic>>[];
    for (final m in l) {
      final d = DateTime.tryParse('${m['deletedAt']}');
      if (d != null && d.isBefore(cut)) {
        await _trashFile(m);
      } else {
        keep.add(m);
      }
    }
    if (keep.length != l.length) await _trashSave(keep);
  }

  Future<void> _trashSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _trashLoad(),
          builder: (ctx, snap) {
            final l = snap.data ?? [];
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(ctx).size.height * 0.7),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(children: [
                        Expanded(
                          child: Text(tr('سلة المهملات'),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700)),
                        ),
                        if (l.isNotEmpty)
                          TextButton(
                            onPressed: () async {
                              for (final m in l) {
                                await _trashFile(m);
                              }
                              await _trashSave([]);
                              setS(() {});
                            },
                            child: Text(tr('إفراغ السلة')),
                          ),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          tr('تُحذف العناصر نهائياً بعد 30 يوماً'),
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(ctx)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6)),
                        ),
                      ),
                    ),
                    if (l.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(tr('السلة فارغة')),
                      )
                    else
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            for (final m in l)
                              ListTile(
                                leading: Icon(m['type'] == 'image'
                                    ? Icons.image_outlined
                                    : Icons.notes_rounded),
                                title: Text(
                                  m['type'] == 'image'
                                      ? tr('صورة')
                                      : '${m['content']}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: tr('استعادة'),
                                      icon: const Icon(Icons.restore_rounded),
                                      onPressed: () async {
                                        final it = Item.fromJson(m);
                                        it.updatedAt = DateTime.now().toUtc();
                                        _items.insert(0, it);
                                        await _removeTomb(it.id);
                                        await _trashRemove(it.id);
                                        await _save();
                                        if (mounted) this.setState(() {});
                                        setS(() {});
                                      },
                                    ),
                                    IconButton(
                                      tooltip: tr('حذف نهائي'),
                                      icon: const Icon(
                                          Icons.delete_forever_rounded),
                                      onPressed: () async {
                                        await _trashFile(m);
                                        await _trashRemove('${m['id']}');
                                        setS(() {});
                                      },
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }

  Future<void> _togglePin(Item it) async {
    it.pinned = !it.pinned;
    it.updatedAt = DateTime.now().toUtc();
    await _save();
    setState(() {});
  }

  Future<void> _toggleFav(Item it) async {
    it.fav = !it.fav;
    it.updatedAt = DateTime.now().toUtc();
    await _save();
    setState(() {});
  }

  Future<void> _settingsSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final cs = Theme.of(ctx).colorScheme;
        final dark = Theme.of(ctx).brightness == Brightness.dark;
        final cardColor = dark
            ? Colors.white.withValues(alpha: 0.07)
            : cs.primary.withValues(alpha: 0.07);
        final muted = cs.onSurface.withValues(alpha: 0.6);

        Widget tile(IconData i, String t, VoidCallback f, {String? sub}) =>
            ListTile(
              dense: true,
              visualDensity: const VisualDensity(vertical: -1),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              minLeadingWidth: 24,
              horizontalTitleGap: 12,
              leading: Icon(i, size: 22, color: cs.primary),
              title: Text(t,
                  style: const TextStyle(
                      fontSize: 14.5, fontWeight: FontWeight.w500)),
              subtitle: sub == null
                  ? null
                  : Text(sub, style: TextStyle(fontSize: 13, height: 1.35, color: muted)),
              trailing: Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: muted),
              onTap: () {
                Navigator.pop(ctx);
                f();
              },
            );

        Widget toggle(IconData i, String t, String sub, bool v,
                Future<void> Function(bool) f) =>
            SwitchListTile(
              dense: true,
              visualDensity: const VisualDensity(vertical: -1),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              secondary: Icon(i, size: 22, color: cs.primary),
              title: Text(t,
                  style: const TextStyle(
                      fontSize: 14.5, fontWeight: FontWeight.w500)),
              subtitle:
                  Text(sub, style: TextStyle(fontSize: 13, height: 1.35, color: muted)),
              value: v,
              onChanged: (x) async {
                await f(x);
                setS(() {});
              },
            );

        Widget section(String title, List<Widget> kids) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 5),
                    child: Text(title,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: cs.primary)),
                  ),
                  Material(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: Column(children: [
                      for (var n = 0; n < kids.length; n++) ...[
                        if (n > 0)
                          Divider(
                              height: 1,
                              thickness: 0.6,
                              indent: 50,
                              color: cs.onSurface.withValues(alpha: 0.1)),
                        kids[n],
                      ],
                    ]),
                  ),
                ],
              ),
            );

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.88),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 4, 2),
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Brand.tealLight, Brand.tealDeep]),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Brand.amber, width: 1.6),
                      ),
                      child: const Icon(Icons.assignment_rounded,
                          size: 22, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('الإعدادات'),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700)),
                          Text(tr('احفظ كل شيء بلمسة واحدة!'),
                              style: TextStyle(fontSize: 13, color: muted)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: tr('إغلاق'),
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ]),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(bottom: 14),
                    children: [
                      // المساعدة أول شيء في الإعدادات: أكثر ما يحتاجه المستخدم الجديد.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
                        child: Material(
                          color: Brand.amber.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: _helpSheet,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(children: [
                                const Icon(Icons.lightbulb_rounded,
                                    color: Brand.amber, size: 28),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(tr('كيف أستخدم Keepi؟'),
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800)),
                                      Text(tr('شرح بسيط بالأمثلة في دقيقتين'),
                                          style: TextStyle(
                                              fontSize: 12.5, color: muted)),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right_rounded,
                                    color: muted,
                                    textDirection: Directionality.of(ctx)),
                              ]),
                            ),
                          ),
                        ),
                      ),
                      section(tr('الحساب'), [
                        tile(Icons.cloud_sync_outlined,
                            tr('الحساب والمزامنة'), _accountSheet,
                            sub: SyncService.email),
                      ]),
                      if (!kIsWeb)
                      section(tr('الحفظ السريع'), [
                        if (!kIsWeb)
                        toggle(
                            Icons.bubble_chart_rounded,
                            tr('الزر العائم'),
                            !kCapture
                                ? tr('ضغطة: حفظ الحافظة · ضغطتان أو مطوّلة: فتح Keepi')
                                : tx('ضغطة: حفظ الحافظة · ضغطتان: التقاط الشاشة · مطوّلة: فتح Keepi',
                                    'Tap: save clipboard · Double-tap: capture screen · Long press: open Keepi'),
                            _bubbleOn,
                            _toggleBubble),
                        if (!kIsWeb && !kStore)
                        toggle(
                            Icons.screenshot_rounded,
                            tr('لقطات الشاشة'),
                            tr('اقتراح حفظ آخر لقطة وتلوين الزر العائم'),
                            _shotOn,
                            _toggleShot),
                        if (!kIsWeb)
                        toggle(
                            Icons.photo_library_outlined,
                            tx('حفظ نسخة في معرض الهاتف', 'Also save to phone gallery'),
                            tx('نسخة من لقطات الشاشة والصور المحفوظة بالزر العائم أو المشاركة في Pictures/Keepi',
                                'A copy of screenshots and images saved via the floating button or Share in Pictures/Keepi'),
                            _galleryCopy,
                            (v) async {
                              final prefs = await SharedPreferences.getInstance();
                              await prefs.setBool('gallery_copy', v);
                              if (mounted) setState(() => _galleryCopy = v);
                            }),
                        if (!kIsWeb)
                        toggle(
                            Icons.lightbulb_outline_rounded,
                            tr('اقتراح الحفظ'),
                            tr('اقتراح حفظ ما نسخته عند فتح التطبيق'),
                            _suggest,
                            (_) => _toggleSuggest()),
                      ]),
                      if (!kIsWeb)
                      section(tr('الخصوصية'), [
                        toggle(
                            Icons.insights_rounded,
                            tr('إحصاءات مجهولة'),
                            tr('عدّادات بلا هوية (أول تشغيل، أول حفظ، العودة). لا نصوص ولا روابط ولا بريد.'),
                            _statsOn,
                            (v) async {
                              await _stats.setOn(v);
                              if (mounted) setState(() => _statsOn = v);
                            }),
                      ]),
                      section(tr('المظهر واللغة'), [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              showSelectedIcon: false,
                              style: const ButtonStyle(
                                  visualDensity: VisualDensity.compact),
                              segments: [
                                ButtonSegment(
                                    value: ThemeMode.system,
                                    icon: const Icon(
                                        Icons.brightness_auto_rounded,
                                        size: 18),
                                    label: Text(tr('تلقائي'))),
                                ButtonSegment(
                                    value: ThemeMode.light,
                                    icon: const Icon(Icons.light_mode_rounded,
                                        size: 18),
                                    label: Text(tr('فاتح'))),
                                ButtonSegment(
                                    value: ThemeMode.dark,
                                    icon: const Icon(Icons.dark_mode_rounded,
                                        size: 18),
                                    label: Text(tr('داكن'))),
                              ],
                              selected: {ThemeCtl.mode.value},
                              onSelectionChanged: (v) async {
                                await ThemeCtl.set(v.first);
                                setS(() {});
                              },
                            ),
                          ),
                        ),
                        tile(Icons.language_rounded, tr('اللغة'), _langDialog,
                            sub: L.names[L.code]),
                      ]),
                      section(tr('البيانات'), [
                        tile(Icons.delete_outline_rounded,
                            tr('سلة المهملات'), _trashSheet),
                        tile(Icons.upload_rounded,
                            tr('نسخ احتياطي (نسخ إلى الحافظة)'),
                            _exportBackup),
                        tile(Icons.download_rounded,
                            tr('استعادة من الحافظة'), _importBackup),
                      ]),
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Center(
                          child: Text('Keepi · $kBuildLabel',
                              style: TextStyle(fontSize: 12, color: muted)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Future<void> _helpSheet() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const HelpPage()),
    );
  }

  Future<void> _editContent(Item it) async {
    final kind = it.kind;
    // نوع البطاقة ثابت منذ الحفظ: الروابط والفيديو تُحرَّر بخانتَي عنوان ورابط،
    // ولا يُقبل إلا رابط صحيح من النوع نفسه، فتبقى البطاقة في تبويبها.
    if (kind == ItemType.link || kind == ItemType.video) {
      final video = kind == ItemType.video;
      final url = video ? it.videoUrl! : it.content.trim();
      final cap = video ? it.caption : '';
      final shownTitle = it.title;
      final r = await _openPage<EditResult>(
          EditTextPage(
              initial: url,
              initialTitle: shownTitle,
              showTitle: true,
              validUrl: (u) => video
                  ? Item.isWebUrl(u) && Item.isVideoUrl(u)
                  : Item.isWebUrl(u)),
          fullscreenDialog: true);
      if (r == null) return;
      final nu = r.text.trim();
      if (nu == url && r.title == shownTitle) return;
      // عنوان الفيديو الذي جُلب تلقائياً يبقى في المحتوى؛ العنوان المكتوب يُحفظ منفصلاً.
      it.title = r.title;
      it.content = video && cap.isNotEmpty ? '$cap $nu' : nu;
      it.updatedAt = DateTime.now().toUtc();
      await _save();
      if (mounted) setState(() {});
      _toast(tr('تم الحفظ'));
      _fillCaptions();
      return;
    }
    final old = it.attachments;
    final added = <String>[];
    final r = await _openPage<EditResult>(
        EditTextPage(
          initial: it.content,
          initialTitle: it.title,
          showTitle: true,
          attachments: old,
          imageDir: kIsWeb ? null : _imgDir.path,
          onAddImages: kIsWeb
              ? null
              : () async {
                  final n = await _pickAttachments();
                  added.addAll(n);
                  return n;
                },
        ),
        fullscreenDialog: true);
    // ملفات أُضيفت ثم أُلغيت أو أُزيلت، وملفات قديمة أُزيلت: تُحذف من التخزين.
    Future<void> drop(Iterable<String> names) async {
      for (final n in names) {
        try {
          await File(p.join(_imgDir.path, n)).delete();
        } catch (_) {}
      }
    }

    if (r == null) {
      if (!kIsWeb) await drop(added);
      return;
    }
    final t = r.text.trim();
    final sameAtt = r.attachments.join('|') == old.join('|');
    if (t.isEmpty || (t == it.content && r.title == it.title && sameAtt)) {
      if (!kIsWeb) await drop(added.where((a) => !r.attachments.contains(a)));
      return;
    }
    if (!kIsWeb) {
      await drop([
        ...old.where((a) => !r.attachments.contains(a)),
        ...added.where((a) => !r.attachments.contains(a)),
      ]);
    }
    it.title = r.title;
    it.attachments = r.attachments;
    it.content = t;
    it.updatedAt = DateTime.now().toUtc();
    await _save();
    if (mounted) setState(() {});
    _toast(tr('تم الحفظ'));
    _fillCaptions();
  }

  Future<void> _webSearch(Item it) async {
    var q = it.content.replaceAll(Item.urlRe, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (q.isEmpty) q = it.content.trim();
    if (q.length > 150) q = q.substring(0, 150);
    try {
      await launchUrl(
          Uri.https('www.google.com', '/search', {'q': q}),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      _toast(tr('تعذّر فتح البحث'));
    }
  }

  /// ينسخ الصورة إلى معرض الهاتف (Pictures/Keepi).
  Future<void> _saveToGallery(Item it) async {
    try {
      final r = await _bubbleCh.invokeMethod<String>(
          'saveToGallery', p.join(_imgDir.path, it.content));
      _toast(r == 'ok'
          ? tr('حُفظت الصورة في المعرض')
          : r == 'denied'
              ? tr('يلزم السماح بحفظ الصور')
              : tr('تعذّر حفظ الصورة'));
    } catch (_) {
      _toast(tr('تعذّر حفظ الصورة'));
    }
  }

  /// تكرار الصورة في بطاقة جديدة (الأصل يبقى كما هو). تُنقل الملاحظة والوسوم واللون
  /// ومساحة العمل، ولا يُنقل التثبيت ولا المفضلة.
  Future<void> _duplicateImage(Item it) async {
    File? dest;
    try {
      final src = File(p.join(_imgDir.path, it.content));
      if (!await src.exists()) throw Exception('missing');
      final name = 'img_${DateTime.now().microsecondsSinceEpoch}${p.extension(it.content)}';
      dest = File(p.join(_imgDir.path, name));
      await src.copy(dest.path);
      _items.insert(
        0,
        Item(
          id: _newId(),
          type: ItemType.image,
          content: name,
          createdAt: DateTime.now(),
          ws: it.ws,
          tags: List<String>.of(it.tags),
        ),
      );
      await _save();
      if (mounted) setState(() {});
      _toast(tx('تم تكرار الصورة', 'Image duplicated'));
    } catch (_) {
      try {
        if (dest != null && await dest.exists()) await dest.delete();
      } catch (_) {}
      _toast(tx('تعذّر تكرار الصورة', 'Could not duplicate the image'));
    }
  }

  /// قص/تدوير الصورة بمحرر uCrop؛ النتيجة تحل محل الأصل باسم ملف جديد
  /// (حتى لا تعرض البطاقات النسخة القديمة من ذاكرة الصور).
  Future<void> _editImage(Item it) async {
    final id = it.id;
    final src = p.join(_imgDir.path, it.content);
    CroppedFile? out;
    try {
      out = await ImageCropper().cropImage(
        sourcePath: src,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 92,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: tr('تعديل الصورة'),
            toolbarColor: Brand.tealDeep,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: Brand.amber,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
            freeStyleCropEnabled: true,
            aspectRatioPresets: const [
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.ratio16x9,
            ],
          ),
        ],
      );
    } catch (_) {
      _toast(tr('تعذّر تعديل الصورة'));
      return;
    }
    if (out == null) return; // ألغى المستخدم
    final tmp = File(out.path);
    try {
      final name = 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await tmp.copy(p.join(_imgDir.path, name));
      // قد يضيف الحفظ السريع عناصر أثناء وجود المستخدم في المحرر: نعيد التحميل أولاً.
      await _loadItems();
      Item? cur;
      for (final e in _items) {
        if (e.id == id) cur = e;
      }
      if (cur == null || cur.type != ItemType.image) {
        await File(p.join(_imgDir.path, name)).delete();
        return;
      }
      final oldName = cur.content;
      final edited = cur;
      cur.content = name;
      cur.updatedAt = DateTime.now().toUtc();
      await _save();
      if (mounted) setState(() {});
      var undone = false;
      // «تراجع» يعيد الصورة كما كانت؛ الأصل يُحذف بعد اختفاء الرسالة فقط.
      _showUndo(tr('حُفظت التعديلات'), () async {
        undone = true;
        edited.content = oldName;
        edited.updatedAt = DateTime.now().toUtc();
        await _save();
        if (mounted) setState(() {});
        try {
          await File(p.join(_imgDir.path, name)).delete();
        } catch (_) {}
      });
      Timer(_undoDuration + const Duration(seconds: 3), () async {
        if (undone || _items.any((e) => e.content == oldName)) return;
        try {
          await File(p.join(_imgDir.path, oldName)).delete();
        } catch (_) {}
      });
    } catch (_) {
      _toast(tr('تعذّر تعديل الصورة'));
    } finally {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
    }
  }

  Future<void> _shareItem(Item it) async {
    try {
      if (it.type == ItemType.image) {
        await Share.shareXFiles([XFile(p.join(_imgDir.path, it.content))]);
      } else {
        await Share.share(it.content);
      }
    } catch (_) {
      _toast(tr('تعذّرت المشاركة'));
    }
  }

  /// الملاحظة المعروضة: ملاحظة البطاقة، أو (لبطاقات الفيديو القديمة) النص
  /// المكتوب بجانب الرابط، وكان يُعامل كملاحظة.
  String _shownNote(Item it) {
    if (it.note.isNotEmpty) return it.note;
    return it.kind == ItemType.video ? it.caption : '';
  }

  Future<void> _editNote(Item it) async {
    final legacy = it.note.isEmpty && it.kind == ItemType.video
        ? it.caption
        : '';
    final n = await _askName(tr('ملاحظة'), _shownNote(it), true);
    if (n == null) return;
    // ننقل نص الفيديو القديم إلى الملاحظة، فيبقى المحتوى رابطاً فقط.
    if (legacy.isNotEmpty) it.content = it.videoUrl!;
    it.note = n;
    it.updatedAt = DateTime.now().toUtc();
    await _save();
    if (mounted) setState(() {});
  }

  /// يجلب عنوان الفيديو تلقائياً من oEmbed الرسمي (يوتيوب/تيك توك/فيميو).
  /// إنستغرام وفيسبوك لا يرسلان الكابشن ولا يتيحان جلبه دون حساب مطوّر.
  Future<String?> _fetchTitle(String url) async {
    final h = (Uri.tryParse(url)?.host ?? '').toLowerCase();
    String? api;
    final u = Uri.encodeComponent(url);
    if (h.contains('youtube.com') || h.contains('youtu.be')) {
      api = 'https://www.youtube.com/oembed?format=json&url=$u';
    } else if (h.contains('tiktok.com')) {
      api = 'https://www.tiktok.com/oembed?url=$u';
    } else if (h.contains('vimeo.com')) {
      api = 'https://vimeo.com/api/oembed.json?url=$u';
    }
    if (api == null) return null;
    try {
      final c = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final req = await c.getUrl(Uri.parse(api));
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join();
      final t = (jsonDecode(body) as Map)['title'];
      return t is String && t.trim().isNotEmpty ? t.trim() : null;
    } catch (_) {
      return null;
    }
  }

  bool _filling = false;
  Future<void> _fillCaptions() async {
    if (_filling) return;
    _filling = true;
    final before = _items.map((e) => e.id).toSet();
    try {
      var changed = false;
      for (final it in List.of(_items).take(40)) {
        final u = it.videoUrl;
        if (u == null || it.title.isNotEmpty || it.caption.isNotEmpty) continue;
        final t = await _fetchTitle(u);
        if (t == null) continue;
        // العنوان المجلوب يصبح عنوان البطاقة (قابل للتعديل)، لا جزءاً من المحتوى.
        it.title = t;
        it.updatedAt = DateTime.now().toUtc();
        changed = true;
      }
      if (changed) {
        await _saveKeepingExternal(before);
        if (mounted) setState(() {});
      }
    } finally {
      _filling = false;
    }
  }

  Future<void> _pickColor(Item it) async {
    final dark = _dark;
    final res = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: dark ? Brand.surfaceDark : Brand.bgLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        Widget dot(int? idx) {
          final sel = it.colorIdx == idx;
          final c = idx == null ? null : kCardColors[idx];
          return Semantics(
            label: idx == null ? tr('بدون لون') : '${tr('لون')} ${idx + 1}',
            button: true,
            child: InkResponse(
              onTap: () => Navigator.pop(ctx, idx ?? -1),
              radius: 28,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c ?? (dark ? const Color(0xFF1E3A30) : Colors.white),
                  border: Border.all(
                    color: sel
                        ? (dark ? Colors.white : Brand.tealDeep)
                        : Colors.black.withValues(alpha: 0.12),
                    width: sel ? 2.6 : 1,
                  ),
                ),
                child: sel
                    ? Icon(Icons.check_rounded,
                        size: 22,
                        color: c == null
                            ? (dark ? Colors.white : Brand.tealDeep)
                            : Colors.white)
                    : (idx == null
                        ? Icon(Icons.format_color_reset_rounded,
                            size: 20,
                            color: dark ? Brand.mint : Brand.tealDeep)
                        : null),
              ),
            ),
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 0, 2, 14),
                  child: Text(tr('لون البطاقة'),
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: dark ? Colors.white : Brand.tealDeep)),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    dot(null),
                    for (var i = 0; i < kCardColors.length; i++) dot(i),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (res == null) return;
    it.colorIdx = res < 0 ? null : res;
    it.updatedAt = DateTime.now().toUtc();
    await _save();
    if (mounted) setState(() {});
  }

  Future<void> _editTags(Item it) async {
    final n = await _askName(tr('الوسوم (افصل بينها بفاصلة)'), it.shownTags.join('، '));
    if (n == null) return;
    final keepNote = it.note;
    final keepColor = it.colorIdx;
    final keepTitle = it.title;
    it.tags = n
        .split(RegExp(r'[,،\n]'))
        .map((e) => e.trim().replaceFirst('#', ''))
        .where((e) => e.isNotEmpty)
        .toSet()
        .take(8)
        .toList();
    it.note = keepNote;
    it.colorIdx = keepColor;
    it.title = keepTitle;
    it.updatedAt = DateTime.now().toUtc();
    await _save();
    setState(() {});
  }

  Future<void> _exportBackup() async {
    final data = {
      'app': 'keepi',
      'version': 1,
      'workspaces': _workspaces.map((e) => e.toJson()).toList(),
      'items': _items
          .where((e) => e.type != ItemType.image)
          .map((e) => e.toJson())
          .toList(),
    };
    await Clipboard.setData(
        ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)));
    _toast(tr('تم نسخ النسخة الاحتياطية (النصوص والروابط) إلى الحافظة'));
  }

  Future<void> _importBackup() async {
    final clip = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    try {
      final m = jsonDecode(clip) as Map<String, dynamic>;
      if (m['app'] != 'keepi') throw 'x';
      final ids = _items.map((e) => e.id).toSet();
      final wids = _workspaces.map((e) => e.id).toSet();
      var added = 0;
      for (final w in (m['workspaces'] as List? ?? [])) {
        final ws = Workspace.fromJson(w as Map<String, dynamic>);
        if (wids.add(ws.id)) _workspaces.add(ws);
      }
      for (final e in (m['items'] as List? ?? [])) {
        final it = Item.fromJson(e as Map<String, dynamic>);
        if (it.type != ItemType.image && ids.add(it.id)) {
          _items.add(it);
          added++;
        }
      }
      await _save();
      await _saveWs();
      setState(() {});
      _toast(tx('تمت استعادة {n} عنصر', 'Restored {n} items').replaceAll('{n}', '$added'));
    } catch (_) {
      _toast(tr('انسخ أولاً نص النسخة الاحتياطية ثم أعد المحاولة'));
    }
  }

  // ───────────── الحساب والمزامنة ─────────────
  Timer? _syncTimer;
  StreamSubscription? _authSub;
  /// مزامنة واحدة في كل مرة؛ ما يُطلب أثناءها يُعاد تشغيله بعدها مرة واحدة.
  late final SyncRunner _syncRunner = SyncRunner((m) => _syncOnce(manual: m));
  String _syncState = '';
  DateTime? _lastSyncAt;
  String _syncErr = '';

  /// المحفوظات مرتبطة بحساب واحد على الجهاز: عند دخول حساب مختلف نمسح النسخة المحلية.
  Future<bool> _adoptOwner(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final owner = prefs.getString('owner_uid');
    final hasLocal = _items.isNotEmpty || _workspaces.isNotEmpty;
    if (owner != null && owner != uid && hasLocal && mounted) {
      final c = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: Text(tr('حساب مختلف')),
          content: Text(tr(
              'هذا الهاتف يحتوي عناصر محفوظة من حساب آخر. ماذا تريد أن تفعل بها؟')),
          actionsAlignment: MainAxisAlignment.center,
          actionsOverflowDirection: VerticalDirection.down,
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'merge'),
              child: Text(tr('دمجها في هذا الحساب')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'wipe'),
              child: Text(tr('مسحها وتحميل عناصر هذا الحساب')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'cancel'),
              child: Text(tr('إلغاء وتسجيل الخروج')),
            ),
          ],
        ),
      );
      if (c == 'cancel' || c == null) {
        await SyncService.signOut();
        return false;
      }
      if (c == 'merge') {
        // نحتفظ بالعناصر ونسجّلها لهذا الحساب؛ نمسح فقط قائمة الحذف القديمة.
        await prefs.remove('tomb_v1');
        await prefs.setString('owner_uid', uid);
        await _loadItems();
        return true;
      }
    }
    if (owner != null && owner != uid) {
      _items.clear();
      _workspaces.clear();
      _wsFilter = null;
      await prefs.remove(_prefsKey);
      await prefs.remove(_wsKey);
      await prefs.remove('tomb_v1');
      await prefs.remove(_trashKey);
    }
    await prefs.setString('owner_uid', uid);
    await _loadItems();
    return true;
  }

  /// تسجيل الدخول اختياري: التطبيق يعمل كاملاً بلا حساب، وهذه الشاشة للمزامنة فقط.
  Route<void>? _authRoute;

  /// يغلق شاشة الدخول المفتوحة من _openAuth فقط (لا أي مسار آخر فوقها،
  /// مثل نافذة «حساب مختلف»).
  void _closeAuthRoute() {
    final r = _authRoute;
    _authRoute = null;
    if (r != null && r.isActive && mounted) {
      Navigator.of(context).removeRoute(r);
    }
  }

  void _openAuth({bool welcome = false}) {
    if (!SyncService.available) {
      _toast(tr('تعذّر الاتصال، تحقق من الإنترنت'));
      return;
    }
    if (_authRoute?.isActive == true) return;
    final route = MaterialPageRoute<void>(
      builder: (ctx) => AuthView(
        onLang: _langDialog,
        welcome: welcome,
        onSkip: _closeAuthRoute,
        onDone: () async {
          // لا إغلاق قبل أن ينتهي اختيار المستخدم في «حساب مختلف».
          final ok = await _gate.ensure(SyncService.uid);
          if (ok && SyncService.signedIn) _closeAuthRoute();
          if (mounted) setState(() {});
          _sync(manual: true);
        },
      ),
    );
    _authRoute = route;
    Navigator.of(context).push(route).whenComplete(() {
      if (identical(_authRoute, route)) _authRoute = null;
    });
  }

  void _scheduleSync() {
    if (!SyncService.signedIn) return;
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(seconds: 3), _sync);
  }

  Future<void> _addTomb(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final l = (prefs.getStringList('tomb_v1') ?? []).toSet()..add(id);
    await prefs.setStringList('tomb_v1', l.toList());
  }

  Future<void> _removeTomb(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final l = (prefs.getStringList('tomb_v1') ?? []).toSet()..remove(id);
    await prefs.setStringList('tomb_v1', l.toList());
  }

  Future<void> _sync({bool manual = false}) async {
    if (!SyncService.signedIn) return;
    await _syncRunner.run(manual: manual);
  }

  Future<void> _syncOnce({bool manual = false}) async {
    if (!SyncService.signedIn) return;
    try {
      // لا مزامنة قبل أن ينتهي اختيار المستخدم (دمج/مسح/إلغاء) لهذا الحساب.
      final adopted = await _gate.ensure(SyncService.uid);
      if (!adopted || !SyncService.signedIn) return;
      if (mounted) setState(() => _syncState = 'جارٍ المزامنة…');
      final before = _items.map((e) => e.id).toSet();
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().toUtc();

      // الجلب أولاً ثم قراءة قائمة الحذف مجدداً: أي حذف أثناء الجلب يجب ألا يعود.
      final rw = {
        for (final m in await SyncService.fetch('workspaces')) m['id'] as String: m
      };
      final ri = {
        for (final m in await SyncService.fetch('items')) m['id'] as String: m
      };
      await prefs.reload();
      final tomb = (prefs.getStringList('tomb_v1') ?? []).toSet();
      // من هنا حتى انتهاء الدمج لا يوجد await.

      // ── مساحات العمل
      final upW = <Map<String, dynamic>>[];
      for (final id in tomb.where((e) => e.startsWith('w:'))) {
        final r = rw[id.substring(2)];
        if (r != null && r['deleted'] != true) {
          upW.add({
            'id': r['id'],
            'name': r['name'],
            'updated_at': now.toIso8601String(),
            'deleted': true,
          });
        }
      }
      for (final w in List.of(_workspaces)) {
        if (tomb.contains('w:${w.id}')) continue;
        final r = rw[w.id];
        if (r == null) {
          upW.add(w.toRemote());
        } else if (r['deleted'] == true) {
          _workspaces.remove(w);
        } else {
          final ru = DateTime.parse(r['updated_at']).toUtc();
          if (w.updatedAt.isAfter(ru)) {
            upW.add(w.toRemote());
          } else if (ru.isAfter(w.updatedAt)) {
            w.name = r['name'];
            w.updatedAt = ru;
          }
        }
      }
      final localW = _workspaces.map((e) => e.id).toSet();
      for (final r in rw.values) {
        if (r['deleted'] != true &&
            !localW.contains(r['id']) &&
            !tomb.contains('w:${r['id']}')) {
          _workspaces.add(Workspace(r['id'], r['name'], DateTime.parse(r['updated_at']).toUtc()));
        }
      }

      // ── العناصر
      final merged =
          mergeItems(local: _items, remote: ri, tomb: tomb, now: now);
      final up = merged.up;
      final upDel = merged.upDel;
      final goneIds = merged.goneIds;
      if (mounted) setState(() {});
      if (upW.isNotEmpty) await SyncService.upsert('workspaces', upW);
      var limit = false;
      var tombsSent = true;
      // المحذوفات أولاً وبدفعة مستقلة: فشل رفع العناصر الجديدة (الحد المجاني)
      // لا يجوز أن يُضيّع قائمة الحذف.
      try {
        if (upDel.isNotEmpty) await SyncService.upsert('items', upDel);
      } catch (e) {
        if (e.toString().contains('FREE_LIMIT_REACHED')) {
          limit = true;
          tombsSent = false;
        } else {
          rethrow;
        }
      }
      try {
        if (up.isNotEmpty) await SyncService.upsert('items', up);
      } catch (e) {
        if (e.toString().contains('FREE_LIMIT_REACHED')) {
          limit = true;
        } else {
          rethrow;
        }
      }
      // نزيل ما أُرسل فعلاً فقط، ونُبقي ما أُضيف إلى القائمة أثناء المزامنة.
      await prefs.reload();
      await prefs.setStringList(
          'tomb_v1',
          remainingTombs(
            storedNow: prefs.getStringList('tomb_v1') ?? const [],
            sent: tomb,
            sentOk: tombsSent,
          ).toList());
      await _saveKeepingExternal(before, schedule: false, exclude: {
        ...tomb,
        ...goneIds,
      });
      // صورة حُذفت من الخادم: نحذف ملفها المحلي أيضاً كي لا يبقى يتيماً.
      for (final f in merged.goneImageFiles) {
        await _trashFile({'type': 'image', 'content': f});
      }
      await prefs.setString(
          _wsKey, jsonEncode(_workspaces.map((e) => e.toJson()).toList()));
      _syncErr = '';
      if (mounted) {
        _lastSyncAt = DateTime.now();
        setState(() => _syncState = limit ? 'بلغت الحد المجاني' : 'متزامن ✓');
      }
      if (limit) _limitDialog();
      if (manual) _toast(limit ? tr('بلغت 500 عنصر (الحد المجاني)') : tr('تمت المزامنة'));
    } catch (e) {
      _syncErr = e.toString().replaceAll(RegExp(r'\s+'), ' ');
      if (_syncErr.length > 260) _syncErr = _syncErr.substring(0, 260);
      if (mounted) setState(() => _syncState = 'تعذّرت المزامنة');
      if (manual) _toast(tr('تعذّرت المزامنة، تحقق من الإنترنت'));
    }
  }

  void _limitDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('وصلت للحد المجاني')),
        content: Text(
            tr('الخطة المجانية تتيح مزامنة 500 عنصر. باقي عناصرك محفوظة على هذا الهاتف. سنضيف خيارات أخرى لاحقاً.')),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx), child: Text(tr('حسناً'))),
        ],
      ),
    );
  }

  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('حذف الحساب؟')),
        content: Text(tr(
            'سيُحذف حسابك وكل ما زامنته على خوادمنا نهائياً ولا يمكن التراجع. تبقى العناصر المحفوظة على هذا الهاتف.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('إلغاء'))),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD64545)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('حذف نهائي')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final err = await SyncService.deleteAccount();
    if (err != null) {
      _toast(err);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('owner_uid');
    await prefs.remove('tomb_v1');
    _gate.reset();
    if (mounted) setState(() => _syncState = '');
    _toast(tr('تم حذف الحساب'));
  }

  void _accountSheet() {
    if (!SyncService.signedIn) {
      _openAuth();
      return;
    }
    final email = TextEditingController();
    final pw = TextEditingController();
    var busy = false;
    String? err;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final inn = SyncService.signedIn;
        Future<void> go(bool signup) async {
          final e = email.text.trim();
          if (e.isEmpty || pw.text.length < 6) {
            setS(() => err = tr('أدخل البريد وكلمة مرور (6 أحرف فأكثر)'));
            return;
          }
          setS(() {
            busy = true;
            err = null;
          });
          String? res;
          if (signup) {
            final r = await SyncService.signUp(e, pw.text);
            if (r == 'confirm') {
              setS(() {
                busy = false;
                err = tr('أُرسلت رسالة تأكيد إلى بريدك. فعّله ثم سجّل الدخول.');
              });
              return;
            }
            res = r == 'ok' ? null : r;
          } else {
            res = await SyncService.signIn(e, pw.text);
          }
          if (res != null) {
            setS(() {
              busy = false;
              err = res;
            });
            return;
          }
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) setState(() {});
          _sync(manual: true);
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: inn
                ? [
                    Text(tr('الحساب والمزامنة'),
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text(SyncService.email ?? ''),
                    if (_syncErr.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SelectableText(
                        _syncErr,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(fontSize: 11.5, color: Colors.red),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(tx('{n} / 500 عنصر · الصور تبقى على الهاتف', '{n} / 500 items · images stay on this phone').replaceAll('{n}', '${_items.where((e) => e.type != ItemType.image).length}'),
                        style: const TextStyle(fontSize: 12.5)),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _sync(manual: true);
                      },
                      icon: const Icon(Icons.sync_rounded),
                      label: Text(tr('مزامنة الآن')),
                    ),
                    TextButton(
                      onPressed: () async {
                        await SyncService.signOut();
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) setState(() => _syncState = '');
                      },
                      child: Text(tr('تسجيل الخروج')),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _deleteAccount();
                      },
                      style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFD64545)),
                      child: Text(tr('حذف الحساب وبياناتي')),
                    ),
                  ]
                : [
                    Text(tr('سجّل الدخول لمزامنة عناصرك بين أجهزتك'),
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                          labelText: tr('البريد الإلكتروني'), border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: pw,
                      obscureText: true,
                      decoration: InputDecoration(
                          labelText: tr('كلمة المرور'), border: OutlineInputBorder()),
                    ),
                    if (err != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(err!, style: const TextStyle(color: Colors.red)),
                      ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: busy ? null : () => go(false),
                      child: busy
                          ? const SizedBox(
                              height: 18, width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(tr('دخول')),
                    ),
                    OutlinedButton(
                      onPressed: busy ? null : () => go(true),
                      child: Text(tr('إنشاء حساب جديد')),
                    ),
                    const SizedBox(height: 4),
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () async {
                              final r = await SyncService.signInGoogle();
                              if (r != null) {
                                setS(() => err = r);
                              } else if (ctx.mounted) {
                                Navigator.pop(ctx);
                              }
                            },
                      icon: const Icon(Icons.g_mobiledata_rounded, size: 30),
                      label: Text(tr('المتابعة بحساب جوجل')),
                    ),
                    const SizedBox(height: 8),
                  ],
          ),
        );
      }),
    );
  }

  Future<void> _saveWs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _wsKey, jsonEncode(_workspaces.map((e) => e.toJson()).toList()));
    _scheduleSync();
  }

  String? _wsName(String? id) {
    for (final w in _workspaces) {
      if (w.id == id) return w.name;
    }
    return null;
  }

  Future<String?> _askName(String title,
      [String initial = '', bool long = false]) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: long ? 300 : 24,
          maxLines: long ? 4 : 1,
          minLines: 1,
          decoration: InputDecoration(hintText: long ? '' : tr('الاسم')),
          onSubmitted: long ? null : (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(tr('إلغاء'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: Text(tr('حفظ'))),
        ],
      ),
    );
  }

  Future<void> _addWorkspace() async {
    final n = await _askName(tr('مساحة عمل جديدة'));
    if (n == null || n.isEmpty) return;
    final w = Workspace(_newId(), n, DateTime.now().toUtc());
    _workspaces.add(w);
    await _saveWs();
    setState(() {
      _wsFilter = w.id;
      _favOnly = false;
    });
  }

  Future<void> _wsMenu(Workspace w) async {
    final a = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(tr('إعادة تسمية')),
              onTap: () => Navigator.pop(ctx, 'rename')),
          ListTile(
              leading: const Icon(Icons.folder_delete_outlined),
              title: Text(tr('حذف المساحة (تبقى عناصرها)')),
              onTap: () => Navigator.pop(ctx, 'delete')),
        ]),
      ),
    );
    if (a == 'rename') {
      final n = await _askName(tr('إعادة تسمية'), w.name);
      if (n != null && n.isNotEmpty) {
        w.name = n;
        w.updatedAt = DateTime.now().toUtc();
        await _saveWs();
        setState(() {});
      }
    } else if (a == 'delete') {
      for (final e in _items) {
        if (e.ws == w.id) {
          e.ws = null;
          e.updatedAt = DateTime.now().toUtc();
        }
      }
      _workspaces.remove(w);
      await _addTomb('w:${w.id}');
      if (_wsFilter == w.id) _wsFilter = null;
      await _save();
      await _saveWs();
      setState(() {});
    }
  }

  Future<void> _moveItem(Item it) async {
    final res = await showModalBottomSheet<List<String?>>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          ListTile(
              title: Text(tr('نقل إلى مساحة عمل'),
                  style: TextStyle(fontWeight: FontWeight.bold))),
          ListTile(
              leading: Icon(it.ws == null
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off),
              title: Text(tr('بدون مساحة')),
              onTap: () => Navigator.pop(ctx, [null])),
          for (final w in _workspaces)
            ListTile(
                leading: Icon(it.ws == w.id
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off),
                title: Text(w.name),
                onTap: () => Navigator.pop(ctx, [w.id])),
        ]),
      ),
    );
    if (res == null) return;
    it.ws = res.first;
    it.updatedAt = DateTime.now().toUtc();
    await _save();
    setState(() {});
  }

  /// يعرض «يتوفر تحديث» مرة عند الفتح، بلا إزعاج (التأجيل يومان).
  Future<void> _checkUpdate() async {
    final o = await Updater.check(kBuildLabel);
    if (o == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(seconds: 15),
        content: Row(children: [
          const Icon(Icons.system_update_rounded, color: Brand.amber),
          const SizedBox(width: 10),
          Expanded(
              child: Text(tx('يتوفر تحديث جديد لـ Keepi',
                  'A new Keepi update is available'))),
        ]),
        action: SnackBarAction(
          label: tx('تحديث', 'Update'),
          textColor: Brand.amber,
          onPressed: () => _runUpdate(o),
        ),
        onVisible: () {},
      )).closed.then((r) {
        if (r != SnackBarClosedReason.action) Updater.snooze(o.number);
      });
  }

  Future<void> _runUpdate(UpdateOffer o) async {
    switch (o.kind) {
      case UpdateKind.web:
        await launchUrl(Uri.base.replace(queryParameters: {'v': '${o.number}'}),
            webOnlyWindowName: '_self');
      case UpdateKind.apk:
        await launchUrl(Uri.parse(Updater.apkUrl),
            mode: LaunchMode.externalApplication);
      case UpdateKind.play:
        _toast(tx('جارٍ تنزيل التحديث…', 'Downloading the update…'));
        final ok = await Updater.startPlay();
        if (!ok || !mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            duration: const Duration(days: 1),
            content: Text(tx('اكتمل تنزيل التحديث', 'Update downloaded')),
            action: SnackBarAction(
              label: tx('أعد التشغيل', 'Restart'),
              textColor: Brand.amber,
              onPressed: Updater.completePlay,
            ),
          ));
    }
  }

  /// صور بطاقة النص المُرفقة: صورة كبيرة واحدة، أو صف حتى 3 مع «+n».
  /// على الويب أو جهاز آخر (الصور لا تُزامَن بعد) تظهر شارة 📎 بالعدد.
  Widget _attachStrip(List<String> att) {
    final cs = Theme.of(context).colorScheme;
    final files = kIsWeb
        ? <File>[]
        : att.map((a) => File(p.join(_imgDir.path, a))).where((f) => f.existsSync()).toList();
    if (files.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.attach_file_rounded, size: 15, color: cs.primary),
            const SizedBox(width: 4),
            Text(tx('{n} صور على الهاتف', '{n} images on the phone')
                    .replaceAll('{n}', '${att.length}'),
                style: TextStyle(fontSize: 12, color: cs.primary)),
          ]),
        ),
      );
    }
    void open(int i) => _openPage<void>(AttachViewPage(files: files, initial: i));
    Widget tile(int i, {double? h, String? more}) => GestureDetector(
          onTap: () => open(i),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(fit: StackFit.passthrough, children: [
              Image.file(files[i],
                  height: h ?? 92,
                  width: double.infinity,
                  cacheWidth: 600,
                  fit: BoxFit.cover),
              if (more != null)
                Positioned.fill(
                  child: Container(
                    color: Colors.black45,
                    alignment: Alignment.center,
                    child: Text(more,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: files.length == 1
          ? tile(0, h: 170)
          : Row(children: [
              for (var i = 0; i < math.min(3, files.length); i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: tile(i,
                      more: i == 2 && files.length > 3
                          ? '+${files.length - 3}'
                          : null),
                ),
              ],
            ]),
    );
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: Text(m), duration: const Duration(seconds: 2)));
  }

  List<Item> get _visible {
    final list = _items.where((e) {
      if (Item.isAuthJunk(e.content)) return false;
      if (_filter != null &&
          (_filter == ItemType.video
              ? e.videoUrl == null
              : (e.type != _filter || e.videoUrl != null))) {
        return false;
      }
      if (_favOnly && !e.fav) return false;
      if (_wsFilter != null && e.ws != _wsFilter) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase().replaceFirst('#', '');
        if (e.tags.any((t) => !Item.isColorTag(t) && t.toLowerCase().contains(q))) {
          return true;
        }
        if (e.type == ItemType.image) return false;
        return e.content.toLowerCase().contains(q);
      }
      return true;
    }).toList();
    list.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  Future<void> _open(Item it) async {
    final v = it.videoUrl;
    if (v != null || it.type == ItemType.link) {
      // رابط تالف أو لا تطبيق يفتحه: رسالة بدل استثناء غير معالج.
      try {
        final ok = await launchUrl(Uri.parse(v ?? it.content.trim()),
            mode: LaunchMode.externalApplication);
        if (!ok) _toast(tr('تعذّر فتح الرابط'));
      } catch (_) {
        _toast(tr('تعذّر فتح الرابط'));
      }
    } else if (it.type == ItemType.image) {
      if (!mounted) return;
      if (kIsWeb) return;
      final w = (MediaQuery.sizeOf(context).width *
              MediaQuery.devicePixelRatioOf(context) *
              2)
          .round();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (ctx) => ImageViewPage(
            file: File(p.join(_imgDir.path, it.content)),
            // بدقة الشاشة ×2 للتكبير، بدل فك الصورة بحجمها الأصلي
            cacheWidth: w,
            onEdit: () {
              Navigator.pop(ctx);
              _editImage(it);
            },
            onShare: () => _shareItem(it),
            onSave: () => _saveToGallery(it),
            onDuplicate: () => _duplicateImage(it),
            onDelete: () {
              Navigator.pop(ctx);
              _deleteWithUndo(it);
            },
          ),
        ),
      );
    } else {
      // النص يُفتح للعرض كاملاً (كالصورة والرابط)؛ النسخ له زرّه في البطاقة.
      if (!mounted) return;
      await _openPage<void>(Builder(
        builder: (ctx) => TextViewPage(
          text: it.content,
          title: it.title,
          onCopy: () async {
            await Clipboard.setData(ClipboardData(text: it.content));
            _toast(tr('تم النسخ'));
          },
          onShare: () => _shareItem(it),
          onEdit: () {
            Navigator.pop(ctx);
            _editContent(it);
          },
          onDelete: () {
            Navigator.pop(ctx);
            _deleteWithUndo(it);
          },
        ),
      ));
    }
  }


  // ───────────── الشاشات الواسعة (المتصفح/الحاسوب) بأسلوب Keep ─────────────

  bool get _wide {
    final s = MediaQuery.sizeOf(context);
    // حاسوب أو جهاز لوحي كبير؛ لا الهاتف في الوضع الأفقي.
    return s.width >= 900 && s.height >= 560;
  }

  final _quick = TextEditingController();

  Widget _wideScaffold(List<Item> items) {
    final cs = Theme.of(context).colorScheme;
    final line = _dark
        ? Colors.white.withValues(alpha: 0.08)
        : Brand.tealDeep.withValues(alpha: 0.10);
    return Scaffold(
      body: Listener(
        onPointerDown: (_) => _hideUndo(),
        child: Column(
          children: [
            _wideTopBar(line),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 250, child: _wideSidebar()),
                  Expanded(
                    child: !_ready
                        ? const Center(child: CircularProgressIndicator())
                        : CustomScrollView(
                            slivers: [
                              SliverToBoxAdapter(child: _wideQuickBar(cs, line)),
                              SliverToBoxAdapter(
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 640),
                                    child: _shotId != null
                                        ? _shotCard()
                                        : _suggestion != null
                                            ? _suggestionCard(_suggestion!)
                                            : const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                              if (items.isEmpty)
                                SliverFillRemaining(
                                    hasScrollBody: false, child: _empty())
                              else
                                SliverToBoxAdapter(child: _masonry(items)),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wideTopBar(Color line) {
    final cs = Theme.of(context).colorScheme;
    Widget btn(String tip, IconData i, VoidCallback f) => IconButton(
          tooltip: tip,
          onPressed: f,
          icon: Icon(i, size: 23, color: cs.onSurface.withValues(alpha: 0.7)),
        );
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(bottom: BorderSide(color: line)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: Brand.amber, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Image.asset('assets/icon/icon.png', fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 10),
          Text('Keepi',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                  fontFamily: kBrandFont,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _dark ? Colors.white : Brand.tealMid)),
          const SizedBox(width: 60),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: tr('ابحث في محفوظاتك...'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() {
                            _search.clear();
                            _query = '';
                          }),
                        ),
                  filled: true,
                  fillColor: cs.onSurface.withValues(alpha: 0.06),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
          if (SyncService.available && SyncService.signedIn)
            btn(tx('مزامنة', 'Sync'), Icons.refresh_rounded, () => _sync(manual: true)),
          btn(tr('المساعدة'), Icons.help_outline_rounded, _helpSheet),
          btn(tr('الإعدادات'), Icons.settings_outlined, _settingsSheet),
        ],
      ),
    );
  }

  Widget _wideSidebar() {
    final cs = Theme.of(context).colorScheme;
    Widget nav(IconData icon, String label, bool sel, VoidCallback onTap,
        {VoidCallback? onLong}) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 12, bottom: 2),
        child: Material(
          color: sel
              ? Brand.amber.withValues(alpha: _dark ? 0.22 : 0.28)
              : Colors.transparent,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadiusDirectional.horizontal(
                  end: Radius.circular(26))),
          child: InkWell(
            customBorder: const RoundedRectangleBorder(
                borderRadius: BorderRadiusDirectional.horizontal(
                    end: Radius.circular(26))),
            onTap: onTap,
            onLongPress: onLong,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 12, 12, 12),
              child: Row(children: [
                Icon(icon,
                    size: 22,
                    color: sel
                        ? (_dark ? Brand.amber : Brand.tealDeep)
                        : cs.onSurface.withValues(alpha: 0.65)),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: sel ? FontWeight.bold : FontWeight.w500)),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    void pick({ItemType? f, bool fav = false, String? ws}) => setState(() {
          _filter = f;
          _favOnly = fav;
          _wsFilter = ws;
        });
    final plain = !_favOnly && _wsFilter == null;
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        nav(Icons.apps_rounded, tr('الكل'), plain && _filter == null,
            () => pick()),
        nav(Icons.notes_rounded, tr('نصوص'), plain && _filter == ItemType.text,
            () => pick(f: ItemType.text)),
        nav(Icons.link_rounded, tr('روابط'), plain && _filter == ItemType.link,
            () => pick(f: ItemType.link)),
        nav(Icons.image_outlined, tr('صور'), plain && _filter == ItemType.image,
            () => pick(f: ItemType.image)),
        nav(Icons.play_circle_outline_rounded, tr('فيديو'),
            plain && _filter == ItemType.video, () => pick(f: ItemType.video)),
        nav(Icons.star_border_rounded, tr('المفضلة'), _favOnly,
            () => pick(fav: true)),
        const Divider(indent: 22, endIndent: 22, height: 20),
        for (final w in _workspaces)
          nav(Icons.folder_outlined, w.name, _wsFilter == w.id,
              () => pick(ws: w.id),
              onLong: () => _wsMenu(w)),
        nav(Icons.create_new_folder_outlined, tx('مساحة جديدة', 'New workspace'),
            false, _addWorkspace),
        const Divider(indent: 22, endIndent: 22, height: 20),
        nav(Icons.delete_outline_rounded, tr('سلة المهملات'), false,
            _trashSheet),
      ],
    );
  }

  Widget _wideQuickBar(ColorScheme cs, Color line) {
    Future<void> submit() async {
      final t = _quick.text.trim();
      if (t.isEmpty) return;
      _quick.clear();
      setState(() {});
      await _addTextWithUndo(t);
    }

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 640),
        margin: const EdgeInsets.fromLTRB(16, 22, 16, 18),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 6, 2),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: line),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 6,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _quick,
              minLines: 1,
              maxLines: 6,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => submit(),
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: tx('احفظ نصًا أو رابطًا…', 'Save a text or link…'),
                border: InputBorder.none,
              ),
            ),
          ),
          if (_quick.text.trim().isNotEmpty)
            IconButton(
              tooltip: tr('حفظ'),
              onPressed: submit,
              icon: const Icon(Icons.check_rounded, color: Brand.tealMid),
            )
          else ...[
            IconButton(
              tooltip: tr('لصق'),
              onPressed: _pasteAndSave,
              icon: Icon(
                  _pasteOk ? Icons.check_rounded : Icons.content_paste_go_rounded,
                  color: _pasteOk ? Brand.tealMid : Brand.amber),
            ),
            if (!kIsWeb)
              IconButton(
                tooltip: tx('إضافة صورة', 'Add photo'),
                onPressed: _pickImages,
                icon: Icon(Icons.add_photo_alternate_outlined,
                    color: cs.onSurface.withValues(alpha: 0.6)),
              ),
          ],
        ]),
      ),
    );
  }

  /// شبكة بطاقات بأعمدة متفاوتة الارتفاع (Masonry) مثل Keep.
  Widget _masonry(List<Item> items) {
    return LayoutBuilder(builder: (context, c) {
      final cols = math.max(1, math.min(6, (c.maxWidth / 270).floor()));
      final pinned = items.where((e) => e.pinned).toList();
      final rest = items.where((e) => !e.pinned).toList();
      Widget grid(List<Item> list) {
        final columns = List.generate(cols, (_) => <Widget>[]);
        for (var i = 0; i < list.length; i++) {
          columns[i % cols].add(_card(list[i]));
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final col in columns)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(children: col),
                ),
              ),
          ],
        );
      }

      Widget label(String t) => Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 8),
            child: Text(t,
                style: TextStyle(
                    fontSize: 11.5,
                    letterSpacing: 0.4,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.55))),
          );
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (pinned.isNotEmpty && rest.isNotEmpty) ...[
              label(tx('المثبّتة', 'Pinned')),
              grid(pinned),
              const SizedBox(height: 14),
              label(tx('أخرى', 'Others')),
              grid(rest),
            ] else
              grid(items),
          ],
        ),
      );
    });
  }

  /// على الشاشات الواسعة تُفتح صفحة (تعديل/عرض) في نافذة وسط الشاشة لا بملء الشاشة.
  Future<T?> _openPage<T>(Widget page, {bool fullscreenDialog = false}) {
    if (_wide) {
      final size = MediaQuery.sizeOf(context);
      return showDialog<T>(
        context: context,
        builder: (_) => Dialog(
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.all(24),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: SizedBox(
            width: math.min(640, size.width - 48),
            height: math.min(620, size.height - 48),
            child: page,
          ),
        ),
      );
    }
    return Navigator.of(context).push<T>(MaterialPageRoute(
        fullscreenDialog: fullscreenDialog, builder: (_) => page));
  }

  // ───────────────────────── الواجهة ─────────────────────────

  @override
  Widget build(BuildContext context) {
    if (!kIntroDone) {
      return IntroView(
        onFinish: _finishIntro,
        onEnableBubble: () async {
          await _finishIntro();
          await _toggleBubble(true);
        },
      );
    }
    final items = _visible;
    if (_wide) return _wideScaffold(items);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        key: _scaffoldKey,
        drawer: _drawer(),
        body: Listener(
          // أي لمسة في الشاشة (غير الشريط نفسه) تخفي شريط التراجع.
          onPointerDown: (_) => _hideUndo(),
          child: Column(
          children: [
            _header(),
            if (_query.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Brand.amber.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tx('نتائج البحث: {n} (القائمة مفلترة)',
                                'Search results: {n} (list is filtered)')
                            .replaceAll('{n}', '${items.length}'),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                        _searching = false;
                      }),
                      child: Text(tr('مسح البحث')),
                    ),
                  ],
                ),
              ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: _shotId != null
                  ? _shotCard()
                  : _suggestion != null
                      ? _suggestionCard(_suggestion!)
                      : _ready && _query.isEmpty && _showNudge
                          ? _nudgeCard()
                          : const SizedBox(width: double.infinity),
            ),
            Expanded(
              child: !_ready
                  ? const Center(child: CircularProgressIndicator())
                  : items.isEmpty
                      ? _empty()
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 170),
                          itemCount: items.length,
                          itemBuilder: (_, i) => _card(items[i]),
                        ),
            ),
          ],
          ),
        ),
        // زرا الإجراءات أسفل اليمين دائماً (أقرب للإبهام) في العربية والإنجليزية:
        // «لصق» بارز عند الحافة، و«إضافة» أصغر بجانبه.
        floatingActionButtonLocation:
            Directionality.of(context) == TextDirection.rtl
                ? FloatingActionButtonLocation.startFloat
                : FloatingActionButtonLocation.endFloat,
        floatingActionButton: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: tr('إضافة'),
                child: Material(
                  color: _dark ? const Color(0xFF1F3B33) : Colors.white,
                  elevation: 3,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      _hideUndo();
                      _showAddMenu();
                    },
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: Icon(Icons.add_rounded,
                          size: 26,
                          color: _dark ? Colors.white : Brand.tealDeep),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Tooltip(
                message: tr('لصق'),
                child: Material(
                  color: _pasteOk ? Brand.tealMid : Brand.amber,
                  elevation: 4,
                  shape: const CircleBorder(),
                  animationDuration: const Duration(milliseconds: 200),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      _hideUndo();
                      _pasteAndSave();
                    },
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        transitionBuilder: (c, a) =>
                            ScaleTransition(scale: a, child: c),
                        child: _pasteOk
                            ? const Icon(Icons.check_rounded,
                                key: ValueKey('ok'),
                                size: 28,
                                color: Colors.white)
                            : const Icon(Icons.content_paste_go_rounded,
                                key: ValueKey('paste'),
                                size: 24,
                                color: Brand.onAmber),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _wsEdit = false;

  /// القائمة الجانبية (الهاتف): الكل، المساحات، السلة، المساعدة — مثل تصنيفات Keep.
  Widget _drawer() {
    final cs = Theme.of(context).colorScheme;
    final muted = cs.onSurface.withValues(alpha: 0.6);
    void close() => Navigator.of(context).pop();
    Widget row(IconData icon, String label, bool sel, VoidCallback onTap,
        {int? count, Widget? trailing, VoidCallback? onLong, Color? fg}) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 12, bottom: 2),
        child: Material(
          color: sel
              ? Brand.amber.withValues(alpha: _dark ? 0.22 : 0.30)
              : Colors.transparent,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadiusDirectional.horizontal(
                  end: Radius.circular(26))),
          child: InkWell(
            customBorder: const RoundedRectangleBorder(
                borderRadius: BorderRadiusDirectional.horizontal(
                    end: Radius.circular(26))),
            onTap: onTap,
            onLongPress: onLong,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 13, 14, 13),
              child: Row(children: [
                Icon(icon,
                    size: 22,
                    color: fg ??
                        (sel
                            ? (_dark ? Brand.amber : Brand.tealDeep)
                            : muted)),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15,
                          color: fg,
                          fontWeight:
                              sel ? FontWeight.bold : FontWeight.w500)),
                ),
                if (trailing != null)
                  trailing
                else if (count != null)
                  Text('$count',
                      style: TextStyle(fontSize: 12.5, color: muted)),
              ]),
            ),
          ),
        ),
      );
    }

    return Drawer(
      width: math.min(320, MediaQuery.sizeOf(context).width * 0.82),
      child: SafeArea(
        child: StatefulBuilder(
          builder: (context, setD) => ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(22, 18, 16, 14),
                child: Row(children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Brand.amber, width: 2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset('assets/icon/icon.png',
                          fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('Keepi',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                          fontFamily: kBrandFont,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: _dark ? Colors.white : Brand.tealMid)),
                ]),
              ),
              row(Icons.apps_rounded, tr('الكل'), _wsFilter == null, () {
                setState(() => _wsFilter = null);
                close();
              }, count: _items.length),
              const Divider(indent: 22, endIndent: 22, height: 22),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 16, 4),
                child: Row(children: [
                  Expanded(
                    child: Text(tx('المساحات', 'Workspaces'),
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: muted)),
                  ),
                  if (_workspaces.isNotEmpty)
                    TextButton(
                      onPressed: () => setD(() => _wsEdit = !_wsEdit),
                      child: Text(_wsEdit
                          ? tx('تم', 'Done')
                          : tx('تعديل', 'Edit')),
                    ),
                ]),
              ),
              for (final w in _workspaces)
                row(
                  Icons.folder_outlined,
                  w.name,
                  _wsFilter == w.id,
                  () {
                    if (_wsEdit) {
                      close();
                      _wsMenu(w);
                      return;
                    }
                    setState(() => _wsFilter = w.id);
                    close();
                  },
                  onLong: () {
                    close();
                    _wsMenu(w);
                  },
                  count: _items.where((e) => e.ws == w.id).length,
                  trailing: _wsEdit
                      ? Icon(Icons.edit_outlined, size: 19, color: muted)
                      : null,
                ),
              row(Icons.add_rounded, tx('مساحة جديدة', 'New workspace'), false,
                  () {
                close();
                _addWorkspace();
              }, fg: _dark ? Brand.amber : Brand.tealMid),
              const Divider(indent: 22, endIndent: 22, height: 22),
              row(Icons.delete_outline_rounded, tr('سلة المهملات'), false, () {
                close();
                _trashSheet();
              }),
              row(Icons.help_outline_rounded, tr('المساعدة'), false, () {
                close();
                _helpSheet();
              }),
            ],
          ),
        ),
      ),
    );
  }

  bool _searching = false;

  /// زر رأس بسيط بلا دائرة بيضاء: لمسة 44×48، وزر اللصق مميّز بخلفية كهرمانية.
  Widget _hBtn(String tip, IconData icon, VoidCallback onTap,
      {bool primary = false, Color? color}) {
    return Tooltip(
      message: tip,
      child: SizedBox(
        width: 44,
        height: 48,
        child: InkResponse(
          onTap: onTap,
          radius: 22,
          child: Center(
            child: primary
                ? Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Brand.amber,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 20, color: Brand.onAmber),
                  )
                : Icon(icon, size: 23, color: color ?? Colors.white),
          ),
        ),
      ),
    );
  }

  /// سطر المعلومات تحت الاسم: عدد العناصر · حالة الحساب/المزامنة.
  /// شارة صغيرة بجانب الاسم: عدد العناصر + علامة المزامنة. لمسها يعرض التفاصيل.
  Widget _countBadge() {
    final n = (_wsFilter == null
            ? _items
            : _items.where((e) => e.ws == _wsFilter))
        .where((e) => !Item.isAuthJunk(e.content))
        .length;
    IconData? icon;
    Color iconColor = Colors.white;
    final signed = SyncService.available && SyncService.signedIn;
    if (signed) {
      switch (_syncState) {
        case 'جارٍ المزامنة…':
          icon = Icons.sync_rounded;
        case 'تعذّرت المزامنة':
        case 'بلغت الحد المجاني':
          icon = Icons.warning_amber_rounded;
          iconColor = Brand.amber;
        case 'متزامن ✓':
          icon = Icons.check_rounded;
      }
    }
    return Semantics(
      button: true,
      label: '$n',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showSyncInfo(n),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('$n',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            if (icon != null) ...[
              const SizedBox(width: 3),
              Icon(icon, size: 15, color: iconColor),
            ],
          ]),
        ),
      ),
    );
  }

  void _showSyncInfo(int n) {
    final count = '$n ${tx('عنصر محفوظ', 'items')}';
    if (!SyncService.available) {
      _toast(count);
      return;
    }
    if (!SyncService.signedIn) {
      _openAuth(welcome: true);
      return;
    }
    String state = _syncState.isNotEmpty ? tr(_syncState) : '';
    final t = _lastSyncAt;
    if (t != null) {
      final m = DateTime.now().difference(t).inMinutes;
      final ago = m < 1
          ? tx('الآن', 'just now')
          : tx('قبل {n} دقيقة', '{n} min ago').replaceAll('{n}', '$m');
      state = '$state · ${tx('آخر مزامنة', 'Last sync')} $ago';
    }
    _toast(state.isEmpty ? count : '$count · $state');
    if (_syncState == 'تعذّرت المزامنة') _sync(manual: true);
  }

  Widget _header() {
    final white = Colors.white;
    final wsName = _wsFilter == null ? null : _wsName(_wsFilter);
    final titleRow = Row(
      key: const ValueKey('title'),
      children: [
        _hBtn(tx('القائمة', 'Menu'), Icons.menu_rounded,
            () => _scaffoldKey.currentState?.openDrawer()),
        const SizedBox(width: 2),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (wsName != null)
                Row(children: [
                  const Icon(Icons.folder_rounded, size: 19, color: Brand.amber),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(wsName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            height: 1.1)),
                  ),
                  const SizedBox(width: 8),
                  _countBadge(),
                ])
              else
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text('Keepi',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontFamily: kBrandFont, 
                          color: white,
                          fontSize: 21,
                          letterSpacing: 0.2,
                          fontWeight: FontWeight.bold,
                          height: 1.1)),
                  const SizedBox(width: 8),
                  _countBadge(),
                ],
              ),
            ],
          ),
        ),
        _hBtn(
            tr('المفضلة'),
            _favOnly ? Icons.star_rounded : Icons.star_border_rounded,
            () => setState(() => _favOnly = !_favOnly),
            color: _favOnly ? Brand.amber : null),
        _hBtn(
            tr('بحث'),
            _query.isEmpty
                ? Icons.search_rounded
                : Icons.manage_search_rounded,
            () => setState(() => _searching = true)),
        _hBtn(tr('الإعدادات'), Icons.settings_outlined, _settingsSheet),
      ],
    );

    final searchRow = Row(
      key: const ValueKey('search'),
      children: [
        Expanded(
          child: TextField(
            controller: _search,
            autofocus: true,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: white),
            cursorColor: white,
            decoration: InputDecoration(
              hintText: tr('ابحث في محفوظاتك...'),
              hintStyle: TextStyle(color: white.withValues(alpha: 0.7)),
              prefixIcon: Icon(Icons.search_rounded,
                  color: white.withValues(alpha: 0.8)),
              filled: true,
              fillColor: white.withValues(alpha: 0.16),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
        IconButton(
          color: white,
          icon: const Icon(Icons.close_rounded),
          onPressed: () => setState(() {
            _search.clear();
            _query = '';
            _searching = false;
          }),
        ),
      ],
    );

    // الرأس لا يتضخم مع تكبير خط النظام (كان الاسم ينكسر إلى «Keep / i»).
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.12,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Brand.tealLight, Brand.tealDeep],
          ),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(6, 0, 4, 8),
            child: Column(
              children: [
                SizedBox(
                  height: 50,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    child:
                        _searching || _query.isNotEmpty ? searchRow : titleRow,
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 10, end: 10),
                  child: SizedBox(
                    height: 32,
                    child: Row(
                      children: [
                        _chip(tr('الكل'), Icons.apps_rounded, null),
                        _chip(tr('نصوص'), Icons.notes_rounded, ItemType.text),
                        _chip(tr('روابط'), Icons.link_rounded, ItemType.link),
                        _chip(tr('صور'), Icons.image_outlined, ItemType.image),
                        _chip(tr('فيديو'), Icons.play_circle_outline_rounded,
                            ItemType.video),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _langDialog() async {
    final c = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('اللغة')),
        children: [
          for (final e in L.names.entries)
            ListTile(
              title: Text(e.value),
              trailing: e.key == L.code ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(ctx, e.key),
            ),
        ],
      ),
    );
    if (c != null) await L.set(c);
  }

  Widget _chip(String label, IconData icon, ItemType? t) {
    final sel = _filter == t;
    final fg = sel ? Brand.tealDeep : Colors.white;
    return Expanded(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 5),
        child: GestureDetector(
          onTap: () => setState(() => _filter = t),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: sel ? Colors.white : Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(16),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(
                      color: fg,
                      fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _shotCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _dark ? const Color(0xFF1C3A30) : const Color(0xFFE3F3EE),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Brand.amber.withValues(alpha: 0.8), width: 1.2),
      ),
      child: Row(
        children: [
          Icon(Icons.screenshot_rounded,
              size: 22, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(tr('لقطة شاشة جديدة'),
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          TextButton(onPressed: _dismissShot, child: Text(tr('تجاهل'))),
          const SizedBox(width: 6),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Brand.amber,
              foregroundColor: Brand.onAmber,
            ),
            icon: const Icon(Icons.bookmark_add_rounded, size: 19),
            label: Text(tr('احفظ'),
                style: const TextStyle(fontWeight: FontWeight.bold)),
            onPressed: _saveShot,
          ),
        ],
      ),
    );
  }

  Widget _suggestionCard(String text) {
    final link = _isLink(text);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _dark ? const Color(0xFF1C3A30) : const Color(0xFFE3F3EE),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Brand.amber.withValues(alpha: 0.8), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(link ? Icons.link_rounded : Icons.content_paste_rounded,
                  size: 20, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                link ? tr('رابط جديد في الحافظة') : tr('نص جديد في الحافظة'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  height: 1.4,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.8))),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => setState(() => _suggestion = null),
                child: Text(tr('تجاهل')),
              ),
              const SizedBox(width: 6),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Brand.amber,
                  foregroundColor: Brand.onAmber,
                ),
                icon: const Icon(Icons.bookmark_add_rounded, size: 19),
                label: Text(tr('احفظ'),
                    style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () async {
                  setState(() => _suggestion = null);
                  await _addTextWithUndo(text);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _empty() {
    final noItems = _items.isEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 90),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Brand.tealDeep.withValues(alpha: 0.25),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset('assets/icon/icon.png',
                    width: 96, height: 96),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              noItems ? tr('ابدأ بأول حفظ') : tr('لا توجد نتائج'),
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (noItems) ...[
              // إرشاد المستخدم الجديد: ثلاث خطوات بدل شاشة فارغة.
              for (final (n, t) in [
                ('1', tr('انسخ أي نص أو رابط من أي تطبيق')),
                ('2', tr('اضغط الزر الأصفر أسفل يمين الشاشة')),
                ('3', tr('يظهر هنا فوراً، وتجده متى احتجته')),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                          color: Brand.amber, shape: BoxShape.circle),
                      child: Text(n,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Brand.onAmber)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(t, style: const TextStyle(fontSize: 15))),
                  ]),
                ),
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: _helpSheet,
                icon: const Icon(Icons.lightbulb_outline_rounded, size: 20),
                label: Text(tr('كيف أستخدم Keepi؟'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ] else
              Text(
                tr('جرّب كلمة بحث أخرى أو غيّر التصنيف.'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  height: 1.6,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.65),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _accent(ItemType t) {
    switch (t) {
      case ItemType.link:
        return _dark ? const Color(0xFF5FD3B3) : Brand.tealLight;
      case ItemType.image:
        return Brand.amber;
      case ItemType.video:
        return const Color(0xFFE5484D);
      case ItemType.text:
        return _dark ? const Color(0xFF8FB8AC) : Brand.tealMid;
    }
  }

  String _typeLabel(ItemType t) {
    switch (t) {
      case ItemType.link:
        return tr('رابط');
      case ItemType.image:
        return tr('صورة');
      case ItemType.video:
        return tr('رابط فيديو');
      case ItemType.text:
        return tr('نص');
    }
  }

  IconData _typeIcon(ItemType t) {
    switch (t) {
      case ItemType.link:
        return Icons.link_rounded;
      case ItemType.image:
        return Icons.image_outlined;
      case ItemType.video:
        return Icons.play_circle_outline_rounded;
      case ItemType.text:
        return Icons.notes_rounded;
    }
  }

  String _when(DateTime utcOrLocal) {
    final d = utcOrLocal.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    final hm =
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    if (diff == 0) return '${tx('اليوم', 'Today')} $hm';
    if (diff == 1) return '${tx('أمس', 'Yesterday')} $hm';
    return '${d.year}/${d.month}/${d.day}';
  }

  String _host(String url) {
    final h = Uri.tryParse(url)?.host ?? url;
    return h.startsWith('www.') ? h.substring(4) : h;
  }

  Widget _card(Item it) {
    final cs = Theme.of(context).colorScheme;
    final kind = it.kind;
    final custom = it.colorIdx;
    final accent = custom != null ? kCardColors[custom] : _accent(kind);
    // خلفية خفيفة جداً بلون البطاقة المختار (لا شيء للون الافتراضي).
    final cardBg = custom == null
        ? cs.surface
        : Color.alphaBlend(
            accent.withValues(alpha: _dark ? 0.16 : 0.10), cs.surface);

    final Widget body;
    switch (kind) {
      case ItemType.image:
        body = ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: kIsWeb
              ? Container(
                  height: 120,
                  width: double.infinity,
                  color: cs.onSurface.withValues(alpha: 0.06),
                  child: Icon(Icons.image_outlined,
                      size: 40, color: cs.onSurface.withValues(alpha: 0.4)),
                )
              : Image.file(
                  File(p.join(_imgDir.path, it.content)),
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  // بعرض البطاقة على الشاشة فقط: صور الكاميرا الكبيرة كانت
                  // تُفك بحجمها الكامل في الذاكرة لكل بطاقة.
                  cacheWidth: (MediaQuery.sizeOf(context).width *
                          MediaQuery.devicePixelRatioOf(context))
                      .round(),
                  errorBuilder: (_, __, ___) => Container(
                    height: 120,
                    color: cs.onSurface.withValues(alpha: 0.06),
                    child: Icon(Icons.broken_image_outlined,
                        size: 40, color: cs.onSurface.withValues(alpha: 0.4)),
                  ),
                ),
        );
      case ItemType.video:
      case ItemType.link:
        // تنسيق واحد للرابط والفيديو: العنوان (إن وُجد) عريضاً، ثم أيقونة + النطاق،
        // وبلا عنوان يظهر الرابط الكامل تحت النطاق.
        final isVid = kind == ItemType.video;
        final url = isVid ? it.videoUrl! : it.content;
        final lt = it.title;
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (lt.isNotEmpty) ...[
              Text(lt,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      height: 1.4)),
              const SizedBox(height: 4),
            ],
            Row(children: [
              Icon(isVid ? Icons.play_circle_fill_rounded : Icons.link_rounded,
                  size: lt.isNotEmpty ? 17 : 19, color: cs.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _host(url),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      color: cs.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: lt.isNotEmpty ? 13.5 : 16),
                ),
              ),
            ]),
            if (lt.isEmpty) ...[
              const SizedBox(height: 3),
              Text(
                url,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.start,
                style: TextStyle(
                    fontSize: 12.5,
                    color: cs.onSurface.withValues(alpha: 0.6)),
              ),
            ],
          ],
        );
      case ItemType.text:
        // الروابط داخل النص فعّالة: لمسها يفتحها، ولمس باقي البطاقة يعرض النص.
        final (ttl, rest) = it.titleAndBody;
        final att = it.attachments;
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (att.isNotEmpty) _attachStrip(att),
            if (ttl.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(ttl,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        height: 1.4)),
              ),
            LinkText(
              rest,
              maxLines: ttl.isNotEmpty ? 6 : 7,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15.5, height: 1.55),
            ),
          ],
        );
    }

    Widget action(IconData icon, String tip, VoidCallback onTap,
        {Color? color}) {
      return IconButton(
        visualDensity: VisualDensity.compact,
        tooltip: tip,
        icon: Icon(icon, size: 21),
        color: color ?? cs.onSurface.withValues(alpha: 0.6),
        onPressed: onTap,
      );
    }

    return Dismissible(
      key: ValueKey(it.id),
      onDismissed: (_) => _deleteWithUndo(it),
      background: _swipeBg(Alignment.centerRight),
      secondaryBackground: _swipeBg(Alignment.centerLeft),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: it.pinned
                ? Brand.amber.withValues(alpha: 0.9)
                : (_dark
                    ? Colors.white.withValues(alpha: 0.07)
                    : Brand.tealDeep.withValues(alpha: 0.08)),
            width: it.pinned ? 1.4 : 1,
          ),
          boxShadow: _dark
              ? null
              : [
                  BoxShadow(
                    color: Brand.tealDeep.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _open(it),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 5, color: accent),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 10, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(_typeIcon(kind),
                                        size: 15,
                                        color: it.type == ItemType.image
                                            ? (_dark
                                                ? Brand.amber
                                                : const Color(0xFFB27F00))
                                            : accent),
                                    const SizedBox(width: 5),
                                    Text(
                                      _typeLabel(kind),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: it.type == ItemType.image
                                            ? (_dark
                                                ? Brand.amber
                                                : const Color(0xFFB27F00))
                                            : accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_wsName(it.ws) != null) ...[
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: cs.onSurface
                                          .withValues(alpha: 0.07),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(_wsName(it.ws)!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11.5)),
                                  ),
                                ),
                              ],
                              const Spacer(),
                              if (it.fav)
                                const Padding(
                                  padding: EdgeInsetsDirectional.only(end: 6),
                                  child: Icon(Icons.star_rounded,
                                      size: 18, color: Brand.amber),
                                ),
                              if (it.pinned)
                                const Padding(
                                  padding: EdgeInsetsDirectional.only(end: 6),
                                  child: Icon(Icons.push_pin_rounded,
                                      size: 18, color: Brand.amber),
                                ),
                              if (it.type != ItemType.image)
                                Padding(
                                  padding:
                                      const EdgeInsetsDirectional.only(end: 6),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _editContent(it),
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(Icons.edit_outlined,
                                          size: 18,
                                          color: cs.onSurface
                                              .withValues(alpha: 0.55)),
                                    ),
                                  ),
                                ),
                              Text(
                                _when(it.createdAt),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurface.withValues(alpha: 0.5),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          body,
                          if (_shownNote(it).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Brand.amber.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.edit_note_rounded, size: 18),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(_shownNote(it),
                                        style: const TextStyle(fontSize: 13.5)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (it.shownTags.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                for (final t in it.shownTags)
                                  GestureDetector(
                                    onTap: () => setState(() {
                                      _search.text = '#$t';
                                      _query = '#$t';
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Brand.tealMid
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text('#$t',
                                          style: const TextStyle(fontSize: 12)),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (it.type == ItemType.image && !kIsWeb) ...[
                                action(Icons.crop_rotate_rounded,
                                    tr('تعديل الصورة'),
                                    () => _editImage(it)),
                                action(Icons.download_rounded,
                                    tr('حفظ في المعرض'),
                                    () => _saveToGallery(it)),
                              ],
                              if (it.type != ItemType.image)
                                action(Icons.copy_rounded, tr('نسخ'), () {
                                  Clipboard.setData(
                                      ClipboardData(text: it.content));
                                  _toast(tr('تم النسخ'));
                                }),
                              action(
                                it.fav
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                it.fav ? tr('إزالة من المفضلة') : tr('مفضلة'),
                                () => _toggleFav(it),
                                color: it.fav ? Brand.amber : null,
                              ),
                              action(
                                it.pinned
                                    ? Icons.push_pin_rounded
                                    : Icons.push_pin_outlined,
                                it.pinned ? tr('إلغاء التثبيت') : tr('تثبيت'),
                                () => _togglePin(it),
                                color: it.pinned ? Brand.amber : null,
                              ),
                              action(Icons.edit_note_rounded, tr('ملاحظة'),
                                  () => _editNote(it)),
                              if (it.type != ItemType.image)
                                action(Icons.travel_explore_rounded,
                                    tr('بحث في الإنترنت'),
                                    () => _webSearch(it)),
                              PopupMenuButton<String>(
                                tooltip: tr('المزيد'),
                                padding: const EdgeInsets.all(8),
                                icon: Icon(Icons.more_horiz_rounded,
                                    size: 21,
                                    color: cs.onSurface.withValues(alpha: 0.6)),
                                onSelected: (v) => v == 'tags'
                                    ? _editTags(it)
                                    : v == 'share'
                                        ? _shareItem(it)
                                        : v == 'color'
                                            ? _pickColor(it)
                                            : _moveItem(it),
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'share',
                                    child: Row(children: [
                                      const Icon(Icons.share_rounded, size: 20),
                                      const SizedBox(width: 10),
                                      Text(tr('مشاركة')),
                                    ]),
                                  ),
                                  PopupMenuItem(
                                    value: 'tags',
                                    child: Row(children: [
                                      const Icon(Icons.sell_outlined, size: 20),
                                      const SizedBox(width: 10),
                                      Text(tr('وسوم')),
                                    ]),
                                  ),
                                  PopupMenuItem(
                                    value: 'color',
                                    child: Row(children: [
                                      const Icon(Icons.palette_outlined,
                                          size: 20),
                                      const SizedBox(width: 10),
                                      Text(tr('لون')),
                                    ]),
                                  ),
                                  PopupMenuItem(
                                    value: 'move',
                                    child: Row(children: [
                                      const Icon(Icons.folder_open_rounded,
                                          size: 20),
                                      const SizedBox(width: 10),
                                      Text(tr('نقل')),
                                    ]),
                                  ),
                                ],
                              ),
                              action(Icons.delete_outline_rounded, tr('حذف'),
                                  () => _deleteWithUndo(it)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _swipeBg(Alignment align) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: align,
      decoration: BoxDecoration(
        color: const Color(0xFFD64545),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Icon(Icons.delete_rounded, color: Colors.white),
    );
  }

  // ─────────────────────── قوائم الإضافة ───────────────────────

  void _showAddMenu() {
    final dark = _dark;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: dark ? Brand.surfaceDark : Brand.bgLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Row(children: [
                  Container(
                    width: 5,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Brand.amber,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(tr('إضافة جديدة'),
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: dark ? Colors.white : Brand.tealDeep)),
                ]),
              ),
              Row(
                children: [
                  _addTile(ctx, Icons.content_paste_rounded, tr('لصق'),
                      _pasteAndSave,
                      primary: true),
                  _addTile(ctx, Icons.edit_note_rounded, tr('كتابة'),
                      _showAddText),
                  if (!kIsWeb) ...[
                    _addTile(ctx, Icons.add_photo_alternate_rounded,
                        tx('إضافة صورة', 'Add photo'), _pickImages),
                    _addTile(ctx, Icons.photo_camera_rounded, tr('كاميرا'),
                        () => _pickImage(ImageSource.camera)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// دوائر بنفس لغة أزرار الرأس: بيضاء بظل خفيف وأيقونة تيل داكن،
  /// والإجراء الرئيسي (اللصق) أخضر متدرّج بحلقة كهرمانية مثل أيقونة التطبيق.
  Widget _addTile(BuildContext ctx, IconData icon, String label,
      VoidCallback onTap,
      {bool primary = false}) {
    final dark = _dark;
    final Widget circle = primary
        ? Container(
            width: 54,
            height: 54,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Brand.amber, width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: Brand.tealDeep.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Brand.tealLight, Brand.tealDeep],
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
          )
        : Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dark ? const Color(0xFF1E3A30) : Colors.white,
              border: Border.all(
                  color: Brand.tealLight.withValues(alpha: dark ? 0.35 : 0.28),
                  width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.3 : 0.10),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon,
                color: dark ? Brand.mint : Brand.tealDeep, size: 22),
          );
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          Navigator.pop(ctx);
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              circle,
              const SizedBox(height: 6),
              Text(label,
                  style: TextStyle(
                      fontWeight: primary ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 12.5,
                      color: dark ? Colors.white70 : Brand.tealDarkest)),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddText() {
    final c = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
              child: Text(tr('نص أو رابط'),
                  style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            TextField(
              controller: c,
              autofocus: true,
              minLines: 4,
              maxLines: 9,
              decoration: InputDecoration(
                hintText: tr('اكتب هنا أو الصق رابطاً...'),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Brand.tealMid,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.bookmark_add_rounded),
                label: Text(tr('حفظ'),
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                onPressed: () {
                  _addTextWithUndo(c.text);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
