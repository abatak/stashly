import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';

import '../../../helpers/fake_notifications.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late ReminderRepositoryImpl reminders;
  late FakeNotificationService notifications;
  late Item adapter;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    reminders = ReminderRepositoryImpl(ReminderLocalDataSource(appDatabase));
    notifications = FakeNotificationService();
    final home = await locations.createLocation(name: 'Home');
    final office = await locations.createLocation(
      name: 'Office',
      parentId: home.id,
    );
    adapter = await items.createItem(
      name: 'HDMI Adapter',
      locationId: office.id,
    );
  });

  tearDown(() => appDatabase.close());

  Widget app() => buildTestApp(appDatabase, notificationService: notifications);

  Future<void> openAdapter(WidgetTester tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openLocationsTab(tester);
    await tapAndSettle(tester, findLocationNamed('Home'));
    await tapAndSettle(tester, find.text('Office'));
    await tapAndSettle(tester, find.text('HDMI Adapter'));
  }

  /// Accepts the suggested date (tomorrow) and time (9:00 AM), or changes
  /// the time to [hour]:[minute] AM by typing it.
  Future<void> pickDateAndTime(
    WidgetTester tester, {
    String? hour,
    String? minute,
  }) async {
    await tapAndSettle(tester, find.text('OK'));
    if (hour != null && minute != null) {
      await tapAndSettle(tester, find.byIcon(Icons.keyboard_outlined));
      final fields = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), hour);
      await tester.enterText(fields.at(1), minute);
      await tester.pumpAndSettle();
    }
    await tapAndSettle(tester, find.text('OK'));
  }

  testWidgets('add, edit and remove a reminder, then delete the item', (
    tester,
  ) async {
    await openAdapter(tester);
    expect(find.text('Reminder'), findsOneWidget);
    expect(find.text('No reminder'), findsOneWidget);

    // Add: tomorrow at 9:00 with a message.
    await tapAndSettle(tester, find.text('Add reminder'));
    await pickDateAndTime(tester);
    expect(find.text('Tomorrow, 9:00 AM'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Message (optional)'),
      'Take it to the office',
    );
    await tapAndSettle(tester, find.text('Save reminder'));

    expect(notifications.permissionRequests, 1);
    expect(find.text('Tomorrow, 9:00 AM'), findsOneWidget);
    expect(find.text('Take it to the office'), findsOneWidget);
    final stored = (await reminders.getRemindersForItem(adapter.id)).single;
    expect(stored.message, 'Take it to the office');
    final scheduled = notifications.scheduled[stored.id]!;
    expect(scheduled.scheduledAt, stored.scheduledAt);
    expect(scheduled.body, contains('Location: Home → Office'));

    // Edit: move it to 10:30; the old notification is replaced.
    await tapAndSettle(tester, find.text('Edit reminder'));
    await pickDateAndTime(tester, hour: '10', minute: '30');
    expect(
      find.widgetWithText(TextField, 'Take it to the office'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.text('Save reminder'));

    expect(find.text('Tomorrow, 10:30 AM'), findsOneWidget);
    expect(notifications.cancelled, [stored.id]);
    final edited = (await reminders.getRemindersForItem(adapter.id)).single;
    expect(edited.id, stored.id);
    expect(edited.scheduledAt.toLocal().hour, 10);
    expect(edited.scheduledAt.toLocal().minute, 30);
    expect(notifications.scheduled[stored.id]!.scheduledAt, edited.scheduledAt);

    // Remove after confirming.
    await tapAndSettle(tester, find.text('Delete reminder'));
    expect(find.text('Remove reminder?'), findsOneWidget);
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Remove'));

    expect(find.text('Reminder removed.'), findsOneWidget);
    expect(find.text('No reminder'), findsOneWidget);
    expect(notifications.scheduled, isEmpty);
    expect(await reminders.getRemindersForItem(adapter.id), isEmpty);

    // Add another, then delete the item: its notification stops, and the
    // reminder waits in the trash with the item.
    await tapAndSettle(tester, find.text('Add reminder'));
    await pickDateAndTime(tester);
    await tapAndSettle(tester, find.text('Save reminder'));
    final last = (await reminders.getRemindersForItem(adapter.id)).single;
    expect(notifications.scheduled.keys, [last.id]);

    await tapAndSettle(tester, find.byTooltip('Delete item'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Delete'));

    expect((await items.getItemById(adapter.id))!.isTrashed, isTrue);
    expect(await reminders.getReminderById(last.id), isNotNull);
    expect(notifications.scheduled, isEmpty);
  });

  testWidgets('explains when notifications are disabled', (tester) async {
    notifications.permissionGranted = false;
    await openAdapter(tester);

    await tapAndSettle(tester, find.text('Add reminder'));
    await pickDateAndTime(tester);
    await tapAndSettle(tester, find.text('Save reminder'));

    expect(
      find.text(
        'Notifications are disabled. Enable notifications in Settings to '
        'receive reminders.',
      ),
      findsOneWidget,
    );
    expect(find.text('No reminder'), findsOneWidget);
    expect(await reminders.getRemindersForItem(adapter.id), isEmpty);
  });

  testWidgets('cancelling the pickers changes nothing', (tester) async {
    await openAdapter(tester);

    await tapAndSettle(tester, find.text('Add reminder'));
    await tapAndSettle(tester, find.text('Cancel'));

    expect(find.text('No reminder'), findsOneWidget);
    expect(notifications.permissionRequests, 0);
  });

  testWidgets('tapping a reminder opens its item', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    notifications.tap(adapter.id);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'HDMI Adapter'), findsOneWidget);
    expect(find.text('Home → Office'), findsOneWidget);
  });

  testWidgets('a reminder that launched the app opens its item', (
    tester,
  ) async {
    notifications.launchItemId = adapter.id;

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'HDMI Adapter'), findsOneWidget);
  });
}
