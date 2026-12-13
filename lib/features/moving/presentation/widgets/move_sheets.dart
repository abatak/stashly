import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_input.dart';
import '../../data/repositories/move_repository.dart';

/// What the user entered in [showStartMoveSheet].
typedef MoveDraft = ({String name, int boxCount});

/// Asks for a name and how many boxes. Resolves to null when dismissed.
Future<MoveDraft?> showStartMoveSheet(BuildContext context) {
  return showModalBottomSheet<MoveDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: const _MoveSheet(withName: true),
    ),
  );
}

/// Asks how many boxes to add. Resolves to null when dismissed.
Future<int?> showAddBoxesSheet(BuildContext context) async {
  final draft = await showModalBottomSheet<MoveDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const _MoveSheet(withName: false),
  );
  return draft?.boxCount;
}

class _MoveSheet extends StatefulWidget {
  const _MoveSheet({required this.withName});

  /// Starting a move asks for a name; adding boxes does not.
  final bool withName;

  @override
  State<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends State<_MoveSheet> {
  late final TextEditingController _name = TextEditingController();
  late final ValueNotifier<int> _count = ValueNotifier(
    widget.withName ? 10 : 5,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.withName && _name.text.isEmpty) {
      _name.text = context.l10n.defaultMoveName;
      _name.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _name.text.length,
      );
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _count.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (widget.withName && name.isEmpty) return;
    Navigator.of(context).pop((name: name, boxCount: _count.value));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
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
              widget.withName ? l10n.startMove : l10n.howManyBoxes,
              style: textTheme.titleLarge,
            ),
          ),
          if (widget.withName) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.movingIntroMessage,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.of(context).textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            GlassInput(
              controller: _name,
              autofocus: true,
              labelText: l10n.moveName,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (widget.withName)
            Text(l10n.numberOfBoxes, style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          BoxCountPicker(count: _count),
          const SizedBox(height: AppSpacing.lg),
          ListenableBuilder(
            listenable: _name,
            builder: (context, _) => FilledButton(
              onPressed: widget.withName && _name.text.trim().isEmpty
                  ? null
                  : _submit,
              child: Text(widget.withName ? l10n.createMove : l10n.addBoxes),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chooses a number of boxes: quick picks plus one-step buttons.
class BoxCountPicker extends StatelessWidget {
  const BoxCountPicker({required this.count, super.key});

  final ValueNotifier<int> count;

  static const List<int> _presets = [5, 10, 20, 30];
  static const int _max = MoveRepository.maxBoxesPerAdd;

  void _set(int value) {
    final clamped = value.clamp(1, _max);
    if (clamped != count.value) HapticFeedback.selectionClick();
    count.value = clamped;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    // Teal like the rest of the app, not the theme's violet secondary.
    final stepStyle = IconButton.styleFrom(
      backgroundColor: colors.primarySoft,
      foregroundColor: colors.primary,
      disabledBackgroundColor: colors.raised,
      disabledForegroundColor: colors.textSecondary,
    );
    return ValueListenableBuilder<int>(
      valueListenable: count,
      builder: (context, value, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton.filledTonal(
                style: stepStyle,
                tooltip: l10n.fewerBoxes,
                onPressed: value > 1 ? () => _set(value - 1) : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    '$value',
                    textAlign: TextAlign.center,
                    style: textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              IconButton.filledTonal(
                style: stepStyle,
                tooltip: l10n.moreBoxes,
                onPressed: value < _max ? () => _set(value + 1) : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final preset in _presets)
                ChoiceChip(
                  label: Text('$preset'),
                  selected: value == preset,
                  selectedColor: colors.primarySoft,
                  checkmarkColor: colors.primary,
                  labelStyle: TextStyle(
                    color: value == preset ? colors.primary : null,
                    fontWeight: value == preset ? FontWeight.w700 : null,
                  ),
                  side: BorderSide(
                    color: value == preset ? colors.primary : colors.line,
                  ),
                  onSelected: (_) => _set(preset),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
