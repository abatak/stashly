import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_photo_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/items/domain/services/photo_picker.dart';
import 'package:stashly/features/items/presentation/providers/item_details_provider.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stashly/features/reminders/domain/services/reminder_service.dart';

import '../../../helpers/fake_notifications.dart';
import '../../../helpers/fake_photos.dart';
import '../../../helpers/test_database.dart';

class _SlowPicker implements PhotoPicker {
  final Completer<String?> result = Completer();

  @override
  Future<String?> pickPhoto(PhotoSource source) => result.future;
}

void main() {
  late AppDatabase appDatabase;
  late Directory documents;
  late Directory pickerCache;
  late ItemRepositoryImpl items;
  late LocationRepositoryImpl locations;
  late FakePhotoPicker picker;
  late ReminderService reminders;
  late Item adapter;
  late ItemDetailsProvider provider;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    documents = await Directory.systemTemp.createTemp('stashly_docs_');
    pickerCache = await Directory.systemTemp.createTemp('stashly_picked_');
    items = ItemRepositoryImpl(
      ItemLocalDataSource(appDatabase),
      photoDataSource: ItemPhotoLocalDataSource(
        baseDirectory: () async => documents,
      ),
      clock: createTestClock(),
    );
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    reminders = createReminderService(
      ReminderRepositoryImpl(ReminderLocalDataSource(appDatabase)),
      items,
      locations,
      FakeNotificationService(),
    );
    final office = await locations.createLocation(name: 'Office');
    adapter = await items.createItem(
      name: 'HDMI Adapter',
      locationId: office.id,
    );
    picker = FakePhotoPicker();
    provider = ItemDetailsProvider(
      items,
      locations,
      picker,
      reminders,
      itemId: adapter.id,
    );
    await provider.load();
  });

  tearDown(() async {
    provider.dispose();
    await appDatabase.close();
    await documents.delete(recursive: true);
    await pickerCache.delete(recursive: true);
  });

  Future<String> pickedFile([String name = 'picked.jpg']) async {
    final file = File(p.join(pickerCache.path, name));
    await file.writeAsBytes([1, 2, 3]);
    return file.path;
  }

  test('an item without a photo has nothing to show', () {
    expect(provider.item!.photoPath, isNull);
    expect(provider.photoFile, isNull);
    expect(provider.isPhotoMissing, isFalse);
  });

  test('adds a photo from the chosen source', () async {
    picker.enqueue(await pickedFile());

    expect(await provider.pickPhoto(PhotoSource.gallery), isNull);

    expect(picker.requests, [PhotoSource.gallery]);
    expect(provider.item!.photoPath, isNotNull);
    expect(await File(provider.photoFile!).exists(), isTrue);
    expect(provider.isPhotoBusy, isFalse);
  });

  test('shows the photo again when the item is reopened', () async {
    picker.enqueue(await pickedFile());
    await provider.pickPhoto(PhotoSource.camera);

    final reopened = ItemDetailsProvider(
      items,
      locations,
      picker,
      reminders,
      itemId: adapter.id,
    );
    addTearDown(reopened.dispose);
    await reopened.load();

    expect(reopened.photoFile, provider.photoFile);
  });

  test('replaces the photo', () async {
    picker
      ..enqueue(await pickedFile('first.jpg'))
      ..enqueue(await pickedFile('second.jpg'));
    await provider.pickPhoto(PhotoSource.gallery);
    final firstFile = provider.photoFile!;

    await provider.pickPhoto(PhotoSource.gallery);

    expect(provider.photoFile, isNot(firstFile));
    expect(await File(firstFile).exists(), isFalse);
  });

  test('treats a cancelled picker as no change', () async {
    picker.enqueue(null);

    expect(await provider.pickPhoto(PhotoSource.camera), isNull);

    expect(provider.item, adapter);
    expect(provider.photoFile, isNull);
  });

  test('explains a denied permission and keeps the current photo', () async {
    picker.enqueue(await pickedFile());
    await provider.pickPhoto(PhotoSource.gallery);
    final photoFile = provider.photoFile;
    const denied = PermissionFailure('Camera access is required.');
    picker.enqueue(denied);

    expect(await provider.pickPhoto(PhotoSource.camera), denied.message);

    expect(provider.photoFile, photoFile);
  });

  test('explains an unusable image', () async {
    picker.enqueue(p.join(pickerCache.path, 'vanished.jpg'));

    expect(
      await provider.pickPhoto(PhotoSource.gallery),
      'This photo can’t be used. Choose a different one.',
    );
    expect(provider.item!.photoPath, isNull);
  });

  test('removes the photo', () async {
    picker.enqueue(await pickedFile());
    await provider.pickPhoto(PhotoSource.gallery);
    final photoFile = provider.photoFile!;

    expect(await provider.removePhoto(), isNull);

    expect(provider.item!.photoPath, isNull);
    expect(provider.photoFile, isNull);
    expect(await File(photoFile).exists(), isFalse);
  });

  test('reports a missing photo file and lets the user remove it', () async {
    picker.enqueue(await pickedFile());
    await provider.pickPhoto(PhotoSource.gallery);
    await File(provider.photoFile!).delete();

    await provider.load();

    expect(provider.status, ItemDetailsStatus.ready);
    expect(provider.isPhotoMissing, isTrue);
    expect(await provider.removePhoto(), isNull);
    expect(provider.isPhotoMissing, isFalse);
    expect(provider.item!.photoPath, isNull);
  });

  test('is busy while a photo is being picked', () async {
    final slow = _SlowPicker();
    final busy = ItemDetailsProvider(
      items,
      locations,
      slow,
      reminders,
      itemId: adapter.id,
    );
    addTearDown(busy.dispose);
    await busy.load();

    final pick = busy.pickPhoto(PhotoSource.camera);
    expect(busy.isPhotoBusy, isTrue);
    expect(busy.isBusy, isTrue);
    expect(
      await busy.pickPhoto(PhotoSource.gallery),
      'Please wait until the current change is saved.',
    );

    slow.result.complete(null);
    await pick;
    expect(busy.isPhotoBusy, isFalse);
    expect(busy.isBusy, isFalse);
  });
}
