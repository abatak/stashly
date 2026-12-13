import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/theme/app_theme.dart';
import 'package:stashly/core/widgets/confirm_delete_dialog.dart';
import 'package:stashly/core/localizations/app_localizations.dart';

void main() {
  Future<bool?> openDialog(WidgetTester tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showConfirmDeleteDialog(
                context,
                title: 'Delete “Garage”?',
                message: 'This cannot be undone.',
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('delete confirmation looks native on iOS', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await openDialog(tester);

    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(find.byType(CupertinoDialogAction), findsNWidgets(2));
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('delete confirmation uses Material on Android', (tester) async {
    await openDialog(tester);

    expect(find.byType(CupertinoAlertDialog), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Delete'), findsOneWidget);
  });
}
