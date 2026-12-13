import 'package:flutter/widgets.dart';

import '../localizations/app_localizations.dart';

export '../localizations/app_localizations.dart';

extension AppL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
