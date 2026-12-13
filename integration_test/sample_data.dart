import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:uuid/uuid.dart';

/// Fills the app's own database with a lived-in home for store
/// screenshots, and marks onboarding as done. Only for integration tests.
Future<void> writeSampleData() async {
  final documents = await getApplicationDocumentsDirectory();
  final onboarding = File(
    p.join(documents.path, 'stashly', 'onboarding_completed.txt'),
  );
  await onboarding.create(recursive: true);
  await onboarding.writeAsString('true');

  final appDatabase = AppDatabase();
  final db = await appDatabase.database;
  final existing = Sqflite.firstIntValue(
    await db.rawQuery('SELECT COUNT(*) FROM locations'),
  );
  // Written once per install; flutter drive installs the app afresh.
  if (existing == 0) {
    await db.transaction((txn) => _SampleData(txn).write());
  }
  await appDatabase.close();
}

class _SampleData {
  _SampleData(this.db);

  final Transaction db;
  final _uuid = const Uuid();
  final now = DateTime.now();
  final _places = <String, String>{};
  final _paths = <String, String>{};
  final _tags = <String, String>{};

  int _ms(DateTime time) => time.millisecondsSinceEpoch;

  Future<void> _place(String name, [String? parent]) async {
    final id = _uuid.v4();
    final at = _ms(now.subtract(const Duration(days: 40)));
    await db.insert('locations', {
      'id': id,
      'name': name,
      'parent_id': parent == null ? null : _places[parent],
      'created_at': at,
      'updated_at': at,
    });
    _places[name] = id;
    _paths[name] = parent == null ? name : '${_paths[parent]} → $name';
  }

  Future<String> _tag(String name) async {
    return _tags[name] ??= await () async {
      final id = _uuid.v4();
      await db.insert('tags', {
        'id': id,
        'name': name,
        'created_at': _ms(now.subtract(const Duration(days: 30))),
      });
      return id;
    }();
  }

  Future<void> _event(
    String itemId,
    String kind,
    DateTime at, [
    Map<String, Object>? detail,
  ]) => db.insert('item_events', {
    'item_id': itemId,
    'kind': kind,
    'detail': detail == null ? null : jsonEncode(detail),
    'at': _ms(at),
  });

  Future<String> _item(
    String name,
    String place, {
    String? notes,
    List<String> tags = const [],
    required int hoursAgo,
    String status = 'in_place',
    String? lentTo,
    DateTime? lentUntil,
    String? movedFrom,
  }) async {
    final id = _uuid.v4();
    final created = now.subtract(Duration(hours: hoursAgo));
    await db.insert('items', {
      'id': id,
      'name': name,
      'notes': notes,
      'location_id': _places[place],
      'created_at': _ms(created),
      'updated_at': _ms(created),
      'status': status,
      'lent_to': lentTo,
      'lent_until': lentUntil == null ? null : _ms(lentUntil),
    });
    for (final tag in tags) {
      await db.insert('item_tags', {'item_id': id, 'tag_id': await _tag(tag)});
    }
    await _event(id, 'created', created, {'to': _paths[movedFrom ?? place]!});
    if (movedFrom != null) {
      await _event(id, 'moved', created.add(const Duration(days: 2)), {
        'from': _paths[movedFrom]!,
        'to': _paths[place]!,
      });
    }
    if (status == 'lent') {
      await _event(id, 'lent', now.subtract(const Duration(days: 3)), {
        'person': lentTo!,
        if (lentUntil != null) 'until': _ms(lentUntil),
      });
    }
    if (status == 'missing') {
      await _event(id, 'missing', now.subtract(const Duration(days: 1)));
    }
    return id;
  }

  /// A move halfway through: numbered boxes, some already unpacked.
  Future<void> _move() async {
    final at = _ms(now.subtract(const Duration(days: 6)));
    final moveId = _uuid.v4();
    await db.insert('locations', {
      'id': moveId,
      'name': 'New flat',
      'parent_id': null,
      'is_move': 1,
      'created_at': at,
      'updated_at': at,
    });
    const boxes = [
      ('Kitchen – plates & glasses', 3, true),
      ('Kitchen – pots and pans', 2, true),
      ('Books', 2, true),
      ('Bathroom', 1, true),
      ('Winter clothes', 2, false),
      ('Kids’ toys', 3, false),
      ('Office – cables & chargers', 2, false),
      ('Bedding and towels', 1, false),
      ('Fragile – vases', 1, false),
      ('Garage tools', 2, false),
    ];
    for (final (index, (name, items, unpacked)) in boxes.indexed) {
      final boxId = _uuid.v4();
      await db.insert('locations', {
        'id': boxId,
        'name': name,
        'parent_id': moveId,
        'box_number': index + 1,
        'unpacked_at': unpacked
            ? _ms(now.subtract(Duration(hours: 10 + index)))
            : null,
        'created_at': at,
        'updated_at': at,
      });
      for (var i = 0; i < items; i++) {
        final itemAt = _ms(now.subtract(Duration(days: 60, minutes: i)));
        await db.insert('items', {
          'id': _uuid.v4(),
          'name': '$name ${i + 1}',
          'location_id': boxId,
          'created_at': itemAt,
          'updated_at': itemAt,
          'status': 'in_place',
        });
      }
    }
  }

  Future<void> write() async {
    await _place('Bedroom');
    await _place('Wardrobe', 'Bedroom');
    await _place('Top shelf', 'Wardrobe');
    await _place('Nightstand', 'Bedroom');
    await _place('Kitchen');
    await _place('Pantry', 'Kitchen');
    await _place('Garage');
    await _place('Metal shelf', 'Garage');
    await _place('Camping box', 'Metal shelf');
    await _place('Tool wall', 'Garage');
    await _place('Office');
    await _place('Desk', 'Office');
    await _place('Top drawer', 'Desk');
    await _place('Document folder', 'Office');
    await _place('Basement');
    await _place('Christmas box', 'Basement');
    await _place('Living room');
    await _place('TV cabinet', 'Living room');

    await _item(
      'Winter jacket',
      'Top shelf',
      notes: 'Navy down jacket, size M',
      tags: ['Clothes', 'Winter'],
      hoursAgo: 900,
    );
    await _item(
      'Ski goggles',
      'Top shelf',
      tags: ['Winter', 'Sport'],
      hoursAgo: 880,
    );
    await _item(
      'Passport',
      'Document folder',
      notes: 'Expires in 2031',
      tags: ['Documents', 'Travel'],
      hoursAgo: 860,
    );
    await _item(
      'Birth certificates',
      'Document folder',
      tags: ['Documents'],
      hoursAgo: 850,
    );
    await _item(
      'Tent (4 person)',
      'Camping box',
      notes: 'Poles are in the long bag',
      tags: ['Camping'],
      hoursAgo: 800,
    );
    await _item(
      'Sleeping bags',
      'Camping box',
      notes: 'Two bags, washed in May',
      tags: ['Camping'],
      hoursAgo: 790,
    );
    await _item(
      'Headlamp',
      'Camping box',
      notes: 'Spare batteries in the side pocket',
      tags: ['Camping'],
      hoursAgo: 780,
      movedFrom: 'Top drawer',
    );
    await _item(
      'Christmas lights',
      'Christmas box',
      notes: '3 strings, warm white',
      tags: ['Holidays'],
      hoursAgo: 700,
    );
    await _item(
      'Tree ornaments',
      'Christmas box',
      tags: ['Holidays'],
      hoursAgo: 690,
    );
    await _item('Waffle iron', 'Pantry', tags: ['Kitchen'], hoursAgo: 600);
    await _item(
      'Spare phone charger',
      'Top drawer',
      notes: 'USB-C, 1 m',
      tags: ['Electronics'],
      hoursAgo: 500,
    );
    await _item(
      'Warranty receipts',
      'Document folder',
      notes: 'TV, fridge and washing machine',
      tags: ['Documents'],
      hoursAgo: 450,
    );
    await _item(
      'HDMI cable',
      'TV cabinet',
      notes: '2 m',
      tags: ['Electronics'],
      hoursAgo: 400,
    );
    final drill = await _item(
      'Cordless drill',
      'Tool wall',
      notes: 'Charger is next to it',
      tags: ['Tools'],
      hoursAgo: 300,
      status: 'lent',
      lentTo: 'Marko',
      lentUntil: now.add(const Duration(days: 5)),
    );
    await _item(
      'Board games',
      'TV cabinet',
      notes: 'Catan, Uno, chess',
      tags: ['Games'],
      hoursAgo: 250,
    );
    await _item(
      'Car spare key',
      'Top drawer',
      tags: ['Keys'],
      hoursAgo: 120,
      status: 'missing',
    );
    await _item('Reading glasses', 'Nightstand', hoursAgo: 48);
    await _item(
      'Picnic blanket',
      'Metal shelf',
      notes: 'Waterproof back side',
      tags: ['Camping'],
      hoursAgo: 20,
    );
    await _item(
      'Bike pump',
      'Tool wall',
      notes: 'Fits both valve types',
      tags: ['Sport', 'Tools'],
      hoursAgo: 6,
    );

    await _move();

    await db.insert('reminders', {
      'item_id': drill,
      'scheduled_at': _ms(now.add(const Duration(days: 5, minutes: 30))),
      'message': 'Get the drill back from Marko',
      'created_at': _ms(now.subtract(const Duration(days: 3))),
    });
  }
}
