import 'package:flutter/material.dart';

import '../../../../core/extensions/date_time_extensions.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_input.dart';

/// What the user entered in [showLendSheet].
class LendDraft {
  const LendDraft({required this.person, this.until, this.remind = false});

  final String person;

  /// Local date the item is due back, if any.
  final DateTime? until;

  /// Whether to add a reminder on [until].
  final bool remind;
}

/// Asks who borrows the item and, optionally, when it comes back.
/// Resolves to null when dismissed.
Future<LendDraft?> showLendSheet(BuildContext context, {required String name}) {
  return showModalBottomSheet<LendDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _LendSheet(name: name),
    ),
  );
}

class _LendSheet extends StatefulWidget {
  const _LendSheet({required this.name});

  final String name;

  @override
  State<_LendSheet> createState() => _LendSheetState();
}

class _LendSheetState extends State<_LendSheet> {
  final TextEditingController _person = TextEditingController();

  /// Local date the item is due back. Each part of the sheet listens only to
  /// the value it shows, so typing a name does not rebuild the sheet.
  final ValueNotifier<DateTime?> _until = ValueNotifier(null);
  final ValueNotifier<bool> _remind = ValueNotifier(true);

  @override
  void dispose() {
    _person.dispose();
    _until.dispose();
    _remind.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final date = await showDatePicker(
      context: context,
      helpText: context.l10n.returnBy,
      initialDate: _until.value ?? today.add(const Duration(days: 7)),
      firstDate: today,
      lastDate: DateTime(now.year + 5, now.month, now.day),
    );
    if (date != null && mounted) _until.value = date;
  }

  void _submit() {
    final person = _person.text.trim();
    if (person.isEmpty) return;
    final until = _until.value;
    Navigator.of(context).pop(
      LendDraft(
        person: person,
        until: until,
        remind: until != null && _remind.value,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.lendTitle(widget.name),
              style: textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassInput(
            controller: _person,
            autofocus: true,
            labelText: l10n.lentToLabel,
            hintText: l10n.lentToHint,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.md),
          ValueListenableBuilder(
            valueListenable: _until,
            builder: (context, until, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.event_outlined),
                        label: Text(
                          until == null
                              ? l10n.returnByNone
                              : l10n.lentUntilDate(
                                  until.toDateLabel(locale: locale),
                                ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (until != null)
                      IconButton(
                        tooltip: l10n.clearReturnDate,
                        icon: const Icon(Icons.close),
                        onPressed: () => _until.value = null,
                      ),
                  ],
                ),
                if (until != null)
                  ValueListenableBuilder(
                    valueListenable: _remind,
                    builder: (context, remind, _) => SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: remind,
                      title: Text(l10n.remindOnReturnDate),
                      onChanged: (value) => _remind.value = value,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          // The controller is itself a ValueNotifier of the typed text.
          ValueListenableBuilder(
            valueListenable: _person,
            builder: (context, person, _) => FilledButton(
              onPressed: person.text.trim().isEmpty ? null : _submit,
              child: Text(l10n.lendItem),
            ),
          ),
        ],
      ),
    );
  }
}
