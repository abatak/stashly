import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/home/presentation/providers/home_overview_provider.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../../helpers/failing_repositories.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late LocationRepositoryImpl locations;
  late ReminderRepositoryImpl reminders;
  late TagRepositoryImpl tags;

  HomeOverviewProvider provider() =>
      HomeOverviewProvider(items, locations, reminders, tags);

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final clock = createTestClock();
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase), clock: clock);
    locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
      clock: clock,
    );
    reminders = ReminderRepositoryImpl(
      ReminderLocalDataSource(appDatabase),
      clock: () => DateTime.utc(2026, 1, 1, 12),
    );
    tags = TagRepositoryImpl(TagLocalDataSource(appDatabase), clock: clock);
  });

  tearDown(() => appDatabase.close());

  test('counts zero on an empty database', () async {
    final overview = provider();

    await overview.load();

    expect(overview.status, HomeOverviewStatus.ready);
    expect(overview.itemCount, 0);
    expect(overview.locationCount, 0);
    expect(overview.reminderCount, 0);
    expect(overview.recentItems, isEmpty);
    overview.dispose();
  });

  test(
    'counts items, locations, upcoming reminders and recent items',
    () async {
      final office = await locations.createLocation(name: 'Office');
      final desk = await locations.createLocation(
        name: 'Desk',
        parentId: office.id,
      );
      final older = await items.createItem(
        name: 'USB-C Cable',
        locationId: office.id,
      );
      final newer = await items.createItem(
        name: 'HDMI Adapter',
        locationId: desk.id,
      );
      await tags.setItemTags(newer.id, ['cables']);
      await reminders.createReminder(
        itemId: newer.id,
        scheduledAt: DateTime.utc(2026, 1, 2),
      );
      await reminders.createReminder(
        itemId: older.id,
        scheduledAt: DateTime.utc(2026, 1, 1, 8),
      );

      final overview = provider();
      await overview.load();

      expect(overview.itemCount, 2);
      expect(overview.locationCount, 2);
      expect(overview.reminderCount, 1);
      expect(overview.recentItems.map((entry) => entry.item.name), [
        'HDMI Adapter',
        'USB-C Cable',
      ]);
      expect(
        overview.recentItems.first.locationPath.map(
          (location) => location.name,
        ),
        ['Office', 'Desk'],
      );
      expect(overview.recentItems.first.tags.map((tag) => tag.name), [
        'cables',
      ]);
      overview.dispose();
    },
  );

  test('reports storage errors', () async {
    final overview = HomeOverviewProvider(
      FailingItemRepository(),
      locations,
      reminders,
      tags,
    );

    await overview.load();

    expect(overview.status, HomeOverviewStatus.error);
    expect(overview.errorMessage, testFailure.message);
    overview.dispose();
  });
}
