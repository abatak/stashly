import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/home/presentation/screens/home_screen.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';

import '../helpers/test_app.dart';
import '../helpers/test_database.dart';

/// The home-screen widget opens the app with stashly://open/stash and
/// stashly://open/search; the router sees their paths.
void main() {
  late AppDatabase appDatabase;

  setUp(() => appDatabase = createInMemoryAppDatabase());
  tearDown(() => appDatabase.close());

  GoRouter router(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(HomeScreen)));

  testWidgets('the stash link opens Quick add over Home, once', (tester) async {
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();

    router(tester).go('/stash');
    await tester.pumpAndSettle();
    expect(find.text('What is it?'), findsOneWidget);

    // Closing it lands on Home, which does not open it again.
    await tapAndSettle(tester, find.byType(CloseButton));
    expect(find.text('What is it?'), findsNothing);
    expect(find.text('Your spaces'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('What is it?'), findsNothing);
  });

  testWidgets('the search link opens the Search tab', (tester) async {
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();

    router(tester).go('/search');
    await tester.pumpAndSettle();

    expect(find.text('Search'), findsWidgets);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('a voice assistant link searches for the spoken thing', (
    tester,
  ) async {
    final office = await LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    ).createLocation(name: 'Office');
    await ItemRepositoryImpl(ItemLocalDataSource(appDatabase))
        .createItem(name: 'Passport', locationId: office.id);
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();

    router(tester).go('/search?q=passport');
    await tester.pumpAndSettle();

    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'passport',
    );
    expect(find.text('Passport'), findsOneWidget);
  });
}
