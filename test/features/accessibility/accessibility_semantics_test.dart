import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/theme/app_theme.dart';
import 'package:stashly/core/widgets/confirm_delete_dialog.dart';
import 'package:stashly/core/widgets/glass_button.dart';
import 'package:stashly/features/items/data/models/item.dart';
import 'package:stashly/features/items/presentation/widgets/item_tile.dart';
import 'package:stashly/features/locations/data/models/location.dart';
import 'package:stashly/features/locations/presentation/widgets/location_tile.dart';
import 'package:stashly/features/tags/data/models/tag.dart';
import 'package:stashly/core/localizations/app_localizations.dart';

Widget _app(Widget home) {
  return MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: home),
  );
}

final _now = DateTime.utc(2026, 9, 20);

void main() {
  testWidgets('home search control is labeled for screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(GlassSearchBar(onTap: () {})));

    expect(find.bySemanticsLabel('Search items'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('item tiles expose name, location and tags together', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        ItemTile(
          item: Item(
            id: 'i1',
            name: 'HDMI Adapter',
            notes: null,
            locationId: 'desk',
            photoPath: null,
            createdAt: _now,
            updatedAt: _now,
          ),
          locationPath: 'Office, Desk, Drawer 2',
          tags: [Tag(id: 't1', name: 'electronics', createdAt: _now)],
          onTap: () {},
        ),
      ),
    );

    expect(
      find.bySemanticsLabel(
        'HDMI Adapter. Location: Office, Desk, Drawer 2. Tags: electronics',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('location tiles expose open and named options', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        LocationTile(
          location: Location(
            id: 'office',
            name: 'Office',
            parentId: null,
            createdAt: _now,
            updatedAt: _now,
          ),
          onOpen: () {},
          onRename: () {},
          onDelete: () {},
        ),
      ),
    );

    expect(find.bySemanticsLabel('Open Office'), findsOneWidget);
    expect(find.byTooltip('Options for Office'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('delete confirmation exposes cancel and delete actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showConfirmDeleteDialog(
              context,
              title: 'Delete “HDMI Adapter”?',
              message: 'This item will be removed from Stashly. This cannot be undone.',
            ),
            child: const Text('Delete HDMI Adapter'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Delete HDMI Adapter'));
    await tester.pumpAndSettle();

    expect(find.text('Delete “HDMI Adapter”?'), findsOneWidget);
    expect(
      find.text(
        'This item will be removed from Stashly. This cannot be undone.',
      ),
      findsOneWidget,
    );
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Delete'), findsOneWidget);
  });
}
