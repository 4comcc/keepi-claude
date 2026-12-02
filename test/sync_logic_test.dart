import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_keep/models.dart';
import 'package:quick_keep/sync_logic.dart';

Item mk(String id, {String content = 'x', ItemType type = ItemType.text, DateTime? u}) =>
    Item(
      id: id,
      type: type,
      content: content,
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: u ?? DateTime.utc(2026, 1, 1),
    );

Map<String, dynamic> remote(String id,
        {String content = 'server', String type = 'text', List tags = const []}) =>
    {
      'id': id,
      'type': type,
      'content': content,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-02-01T00:00:00Z',
      'pinned': true,
      'fav': false,
      'ws': null,
      'tags': tags,
      'deleted': false,
    };

void main() {
  colorTests();
  quickSaveContract();
  group('applyRemoteItem (الخادم أحدث)', () {
    test('ينسخ content و type وليس الوسوم فقط', () {
      final it = mk('1', content: 'old', type: ItemType.text);
      applyRemoteItem(it, remote('1', content: 'https://a.com', type: 'link'),
          DateTime.utc(2026, 2, 1));
      expect(it.content, 'https://a.com');
      expect(it.type, ItemType.link);
      expect(it.pinned, true);
      expect(it.updatedAt, DateTime.utc(2026, 2, 1));
    });

    test('لا يستبدل اسم ملف الصورة المحلية', () {
      final it = mk('2', content: 'img_1.jpg', type: ItemType.image);
      applyRemoteItem(it, remote('2', content: 'other'), DateTime.utc(2026, 2, 1));
      expect(it.content, 'img_1.jpg');
      expect(it.type, ItemType.image);
    });

    test('نوع مجهول من الخادم لا يُسقط المزامنة', () {
      final it = mk('3');
      applyRemoteItem(it, remote('3', type: 'future_type'), DateTime.utc(2026, 2, 1));
      expect(it.type, ItemType.text);
      expect(itemFromRemote(remote('4', type: 'weird')).type, ItemType.text);
    });
  });

  group('externalAdds (عنصر QuickSave أثناء المزامنة)', () {
    test('يُضمّ العنصر الجديد من التخزين', () {
      final extra = externalAdds(
        before: {'a'},
        inMemory: ['a'],
        disk: [mk('a'), mk('native')],
      );
      expect(extra.map((e) => e.id), ['native']);
    });

    test('عنصر حُذف من الذاكرة أثناء العملية لا يعود', () {
      final extra = externalAdds(
        before: {'a', 'b'},
        inMemory: ['a'], // b حُذف أثناء المزامنة
        disk: [mk('a'), mk('b')],
      );
      expect(extra, isEmpty);
    });

    test('المحذوف من الخادم أو في قائمة الحذف لا يعود', () {
      final extra = externalAdds(
        before: {'a'},
        inMemory: ['a'],
        disk: [mk('a'), mk('gone'), mk('tomb'), mk('native')],
        exclude: {'gone', 'tomb'},
      );
      expect(extra.map((e) => e.id), ['native']);
    });

    test('ما أُضيف إلى الذاكرة أثناء العملية لا يُكرَّر', () {
      final extra = externalAdds(
        before: {'a'},
        inMemory: ['a', 'new'],
        disk: [mk('a'), mk('new')],
      );
      expect(extra, isEmpty);
    });
  });

  test('parseItemsJson يتجاوز العنصر التالف ويحتفظ بالبقية', () {
    final out = parseItemsJson([
      mk('ok').toJson(),
      {'id': 'bad'},
      mk('ok2').toJson(),
    ]);
    expect(out.map((e) => e.id), ['ok', 'ok2']);
  });

  group('remainingTombs (FREE_LIMIT_REACHED)', () {
    test('عند الحد: لا تُمسح قائمة الحذف', () {
      final r = remainingTombs(storedNow: ['x', 'y'], sent: {'x', 'y'}, sentOk: false);
      expect(r, {'x', 'y'});
    });

    test('عند النجاح: تُزال المُرسَلة وتبقى المضافة أثناء المزامنة', () {
      final r = remainingTombs(
          storedNow: ['x', 'y', 'late'], sent: {'x', 'y'}, sentOk: true);
      expect(r, {'late'});
    });
  });

  group('fetchAllPages (حد الصفوف)', () {
    List<Map<String, dynamic>> rows(int n) =>
        [for (var i = 0; i < n; i++) {'id': 'r$i'}];

    Future<List<Map<String, dynamic>>> Function(int, int) server(int total, int cap) =>
        (from, to) async {
          final all = rows(total);
          if (from >= total) return [];
          final end = (to + 1 < total ? to + 1 : total);
          final slice = all.sublist(from, end);
          return slice.length > cap ? slice.sublist(0, cap) : slice;
        };

    test('2500 صف بسقف 1000', () async {
      final r = await fetchAllPages(server(2500, 1000));
      expect(r.length, 2500);
      expect(r.map((e) => e['id']).toSet().length, 2500);
    });

    test('سقف خادم 500 أقل من حجم الصفحة لا يقطع الجلب', () async {
      final r = await fetchAllPages(server(1700, 500));
      expect(r.length, 1700);
    });

    test('جدول فارغ وحدّ مضبوط', () async {
      expect(await fetchAllPages(server(0, 1000)), isEmpty);
      expect((await fetchAllPages(server(1000, 1000))).length, 1000);
    });
  });

  group('mergeItems (النقطة 4: حذف أثناء الجلب)', () {
    final now = DateTime.utc(2026, 3, 1);

    test('عنصر حُذف أثناء الجلب (في tomb، والخادم ما زال يحمله) لا يعود', () {
      final local = <Item>[mk('keep')];
      final remoteRows = {'del': remote('del'), 'keep': remote('keep')};
      final m = mergeItems(
          local: local, remote: remoteRows, tomb: {'del'}, now: now);
      expect(local.map((e) => e.id), ['keep']);
      // ويُرسَل له صف حذف بنفس مفاتيح toRemote
      expect(m.upDel.single['id'], 'del');
      expect(m.upDel.single['deleted'], true);
    });

    test('قراءة tomb القديمة (قبل الحذف) كانت ستُعيده: يثبت سبب القراءة بعد الجلب', () {
      final local = <Item>[];
      mergeItems(local: local, remote: {'del': remote('del')}, tomb: {}, now: now);
      expect(local.map((e) => e.id), ['del']);
    });

    test('عنصر جديد من الخادم يُضاف، وما حُذف في الخادم يُزال محلياً', () {
      final local = <Item>[mk('a'), mk('b')];
      final rem = {
        'a': {...remote('a'), 'deleted': true},
        'c': remote('c', content: 'new'),
      };
      final m = mergeItems(local: local, remote: rem, tomb: {}, now: now);
      expect(local.map((e) => e.id).toSet(), {'b', 'c'});
      expect(m.goneIds, {'a'});
      expect(m.up.map((e) => e['id']), ['b']); // b غير موجود في الخادم فيُرفع
    });

    test('الأحدث محلياً يُرفع، والأحدث في الخادم يُطبَّق كاملاً', () {
      final newerLocal = mk('l', content: 'mine', u: DateTime.utc(2026, 5, 1));
      final newerRemote = mk('r', content: 'old', u: DateTime.utc(2026, 1, 1));
      final m = mergeItems(
        local: [newerLocal, newerRemote],
        remote: {'l': remote('l'), 'r': remote('r', content: 'fresh')},
        tomb: {},
        now: now,
      );
      expect(m.up.map((e) => e['id']), ['l']);
      expect(newerRemote.content, 'fresh');
    });

    test('الصور لا تُرفع', () {
      final img = mk('i', type: ItemType.image, content: 'a.jpg');
      final m = mergeItems(local: [img], remote: {}, tomb: {}, now: now);
      expect(m.up, isEmpty);
    });
  });

  group('حذف ← مزامنة ← تراجع/استعادة ← مزامنة', () {
    // خادم وهمي: يطبّق نتيجة الدمج كما يفعل upsert.
    ItemMerge syncOnce(List<Item> local, Map<String, Map<String, dynamic>> server,
        Set<String> tomb, DateTime now) {
      final m = mergeItems(
          local: local,
          remote: {for (final e in server.entries) e.key: Map.of(e.value)},
          tomb: tomb,
          now: now);
      for (final r in [...m.upDel, ...m.up]) {
        server[r['id'] as String] = Map<String, dynamic>.from(r);
      }
      return m;
    }

    test('التراجع بعد وصول الحذف إلى الخادم يُبقي العنصر', () {
      final it = mk('a', content: 'مهم');
      final local = <Item>[it];
      final server = <String, Map<String, dynamic>>{};
      syncOnce(local, server, {}, DateTime.utc(2026, 3, 1)); // رُفع
      expect(server['a']!['deleted'], false);

      // حذف: يُزال محلياً ويدخل قائمة الحذف، ثم مزامنة
      local.remove(it);
      syncOnce(local, server, {'a'}, DateTime.utc(2026, 3, 2, 10));
      expect(server['a']!['deleted'], true);

      // تراجع لاحقاً: وقت جديد، ويخرج من قائمة الحذف
      it.updatedAt = DateTime.utc(2026, 3, 2, 10, 5);
      local.add(it);
      final m = syncOnce(local, server, {}, DateTime.utc(2026, 3, 2, 10, 6));

      expect(local.map((e) => e.id), ['a']);
      expect(m.goneIds, isEmpty);
      expect(server['a']!['deleted'], false);
      expect(server['a']!['content'], 'مهم');

      // مزامنة أخرى: يبقى
      syncOnce(local, server, {}, DateTime.utc(2026, 3, 3));
      expect(local.map((e) => e.id), ['a']);
    });

    test('الاستعادة من السلة بعد مزامنة الحذف تُبقي العنصر', () {
      final it = mk('b');
      final local = <Item>[it];
      final server = <String, Map<String, dynamic>>{};
      syncOnce(local, server, {}, DateTime.utc(2026, 4, 1));
      local.remove(it);
      syncOnce(local, server, {'b'}, DateTime.utc(2026, 4, 5));
      // الاستعادة من السلة بعد أيام تضع وقتاً جديداً (كما في الكود)
      final restored = Item.fromJson(it.toJson())
        ..updatedAt = DateTime.utc(2026, 4, 20);
      local.insert(0, restored);
      syncOnce(local, server, {}, DateTime.utc(2026, 4, 20, 0, 1));
      syncOnce(local, server, {}, DateTime.utc(2026, 4, 21));
      expect(local.map((e) => e.id), ['b']);
      expect(server['b']!['deleted'], false);
    });

    test('حذف من جهاز آخر أحدث من النسخة المحلية: يُحذف محلياً', () {
      final local = <Item>[mk('c', u: DateTime.utc(2026, 1, 1))];
      final m = mergeItems(
        local: local,
        remote: {
          'c': {...remote('c'), 'deleted': true, 'updated_at': '2026-02-01T00:00:00Z'}
        },
        tomb: {},
        now: DateTime.utc(2026, 3, 1),
      );
      expect(local, isEmpty);
      expect(m.goneIds, {'c'});
    });

    test('صورة حذفها الخادم: تُزال وتُعاد في goneImageFiles لحذف ملفها', () {
      final img = mk('p', type: ItemType.image, content: 'p.jpg',
          u: DateTime.utc(2026, 1, 1));
      final local = <Item>[img, mk('t')];
      final m = mergeItems(
        local: local,
        remote: {
          'p': {...remote('p', type: 'image'), 'deleted': true},
          't': {...remote('t'), 'deleted': true},
        },
        tomb: {},
        now: DateTime.utc(2026, 3, 1),
      );
      expect(local, isEmpty);
      expect(m.goneImageFiles, ['p.jpg']);
    });

    test('فرق أقل من ثانية لا يكفي لإلغاء الحذف', () {
      final local = <Item>[mk('d', u: DateTime.utc(2026, 2, 1, 0, 0, 0, 500))];
      mergeItems(
        local: local,
        remote: {'d': {...remote('d'), 'deleted': true}},
        tomb: {},
        now: DateTime.utc(2026, 3, 1),
      );
      expect(local, isEmpty);
    });
  });

  group('SyncRunner (طلب أثناء مزامنة جارية)', () {
    test('طلب أثناء التشغيل يعيد التشغيل مرة واحدة بعده', () async {
      final calls = <bool>[];
      final gates = <Completer<void>>[];
      final r = SyncRunner((m) {
        calls.add(m);
        final c = Completer<void>();
        gates.add(c);
        return c.future;
      });
      final first = r.run();
      expect(r.running, isTrue);
      r.run(); // يُدمج
      r.run(manual: true); // يُدمج، ويجعل الإعادة يدوية
      r.run();
      expect(calls, [false]);
      gates[0].complete();
      await Future<void>.delayed(Duration.zero);
      expect(calls, [false, true]); // إعادة واحدة فقط
      gates[1].complete();
      await first;
      expect(calls.length, 2);
      expect(r.running, isFalse);
    });

    test('بلا طلبات أثناءه: تشغيل واحد فقط، والخطأ لا يقفل التالي', () async {
      var n = 0;
      final r = SyncRunner((_) async {
        n++;
        if (n == 1) throw StateError('net');
      });
      await r.run();
      await r.run();
      expect(n, 2);
      expect(r.running, isFalse);
    });
  });

  group('AdoptGate (النقطة 2: لا مزامنة قبل اختيار المستخدم)', () {
    test('الاستدعاءات المتزامنة تشترك في عملية واحدة (نافذة واحدة)', () async {
      var calls = 0;
      final c = Completer<bool>();
      final g = AdoptGate((uid) {
        calls++;
        return c.future;
      });
      final f1 = g.ensure('u1'); // مستمع الجلسة
      final f2 = g.ensure('u1'); // onDone
      final f3 = g.ensure('u1'); // _sync
      var syncStarted = false;
      f3.then((_) => syncStarted = true);
      await Future<void>.delayed(Duration.zero);
      expect(calls, 1);
      expect(syncStarted, false, reason: 'المزامنة تنتظر قرار المستخدم');
      expect(g.isAdopted('u1'), false);
      c.complete(true);
      expect(await Future.wait([f1, f2, f3]), [true, true, true]);
      expect(g.isAdopted('u1'), true);
    });

    test('إلغاء المستخدم: لا يُعدّ الحساب متبنّىً فتتوقف المزامنة', () async {
      final g = AdoptGate((uid) async => false);
      expect(await g.ensure('u1'), false);
      expect(g.isAdopted('u1'), false);
      expect(await g.ensure('u1'), false); // يُسأل من جديد عند المحاولة التالية
    });

    test('بعد النجاح لا يُسأل ثانية، وبعد الخروج يُعاد التقييم', () async {
      var calls = 0;
      final g = AdoptGate((uid) async {
        calls++;
        return true;
      });
      await g.ensure('u1');
      await g.ensure('u1');
      expect(calls, 1);
      g.reset();
      await g.ensure('u1');
      expect(calls, 2);
    });

    test('بلا مستخدم: false', () async {
      final g = AdoptGate((uid) async => true);
      expect(await g.ensure(null), false);
    });
  });

  testWidgets('النقطة 3: removeRoute يغلق شاشة الدخول فقط ولو فوقها نافذة حوار',
      (tester) async {
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: key,
      home: const Text('home'),
    ));
    final authRoute = MaterialPageRoute<void>(builder: (_) => const Text('auth'));
    key.currentState!.push(authRoute);
    await tester.pumpAndSettle();
    showDialog<void>(
        context: key.currentContext!, builder: (_) => const Text('different-account'));
    await tester.pumpAndSettle();
    expect(find.text('different-account'), findsOneWidget);

    key.currentState!.removeRoute(authRoute); // ما يفعله _closeAuthRoute
    await tester.pumpAndSettle();
    expect(find.text('different-account'), findsOneWidget,
        reason: 'النافذة تبقى مفتوحة');
    expect(find.text('auth'), findsNothing);
  });
}

void colorTests() {
  group('لون البطاقة (وسم خفي)', () {
    test('يُحفظ ويُقرأ ولا يظهر بين الوسوم', () {
      final it = mk('c');
      it.tags = ['عمل'];
      it.colorIdx = 3;
      expect(it.colorIdx, 3);
      expect(it.shownTags, ['عمل']);
      it.colorIdx = null;
      expect(it.colorIdx, isNull);
      expect(it.tags, ['عمل']);
    });

    test('قيمة خارج النطاق أو تالفة تُهمل', () {
      final it = mk('c2');
      it.tags = ['​color:99', '​color:x'];
      expect(it.colorIdx, isNull);
    });

    test('يتعايش مع الملاحظة ويمرّ عبر JSON والمزامنة', () {
      final it = mk('c3');
      it.note = 'ملاحظة';
      it.colorIdx = 5;
      final back = Item.fromJson(it.toJson());
      expect(back.colorIdx, 5);
      expect(back.note, 'ملاحظة');
      final rem = itemFromRemote({...remote('c3'), 'tags': it.tags});
      expect(rem.colorIdx, 5);
    });
  });
}

void quickSaveContract() {
  // عقد بين QuickSave.kt (Kotlin) و Item.fromJson: يكتب Kotlin عنصراً بلا updatedAt
  // ولا ws ولا tags، ويجب أن يقرأه Dart ويدمجه دون أن يفقد شيئاً.
  group('عقد QuickSave.kt مع Dart', () {
    final kotlinWritten = <String, dynamic>{
      'id': '1764600000000000',
      'type': 'link',
      'content': 'https://example.com/a',
      'createdAt': '2026-12-01T10:00:00.000Z',
      'pinned': false,
    };

    test('يُقرأ العنصر الذي يكتبه Kotlin', () {
      final it = Item.fromJson(kotlinWritten);
      expect(it.type, ItemType.link);
      expect(it.content, 'https://example.com/a');
      expect(it.updatedAt, it.createdAt);
      expect(it.tags, isEmpty);
    });

    test('عنصر Kotlin أثناء مزامنة لا يضيع (externalAdds)', () {
      final disk = parseItemsJson([kotlinWritten, mk('old').toJson()]);
      final extra = externalAdds(
          before: {'old'}, inMemory: ['old'], disk: disk);
      expect(extra.single.id, '1764600000000000');
    });

    test('صورة Kotlin (type=image) لا تُرفع للخادم', () {
      final img = Item.fromJson({...kotlinWritten, 'type': 'image', 'content': 'a.png'});
      final m = mergeItems(
          local: [img], remote: {}, tomb: {}, now: DateTime.utc(2026, 12, 1));
      expect(m.up, isEmpty);
    });
  });
}
