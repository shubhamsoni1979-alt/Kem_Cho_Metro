import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/avatar_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_avatar_body.dart';
import '../../../core/widgets/app_button.dart';
import '../providers/avatar_providers.dart';

/// Opens the avatar editor. Returns the saved config, or null if the user
/// closed it without saving.
Future<AvatarConfig?> showAvatarEditor(
  BuildContext context, {
  required AvatarConfig initial,
}) {
  return showModalBottomSheet<AvatarConfig>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => AvatarEditorSheet(initial: initial),
  );
}

/// One row of choices in the editor.
@immutable
class _OptionSpec {
  const _OptionSpec({
    required this.label,
    required this.count,
    required this.read,
    required this.write,
    this.swatches,
  });

  final String label;
  final int count;
  final int Function(AvatarConfig) read;
  final AvatarConfig Function(AvatarConfig, int) write;

  /// Colour rows show swatches; the others show a mini avatar preview.
  final List<Color>? swatches;
}

final List<_OptionSpec> _options = [
  _OptionSpec(
    label: 'Skin',
    count: AvatarConfig.skinCount,
    read: (c) => c.skin,
    write: (c, v) => c.copyWith(skin: v),
    swatches: AvatarPalette.skinTones,
  ),
  _OptionSpec(
    label: 'Hair',
    count: AvatarConfig.hairStyleCount,
    read: (c) => c.hairStyle,
    write: (c, v) => c.copyWith(hairStyle: v),
  ),
  _OptionSpec(
    label: 'Hair colour',
    count: AvatarConfig.hairColorCount,
    read: (c) => c.hairColor,
    write: (c, v) => c.copyWith(hairColor: v),
    swatches: AvatarPalette.hair,
  ),
  _OptionSpec(
    label: 'Outfit',
    count: AvatarConfig.outfitCount,
    read: (c) => c.outfit,
    write: (c, v) => c.copyWith(outfit: v),
  ),
  _OptionSpec(
    label: 'Mood',
    count: AvatarConfig.moodCount,
    read: (c) => c.mood,
    write: (c, v) => c.copyWith(mood: v),
  ),
  _OptionSpec(
    label: 'Background',
    count: AvatarConfig.backgroundCount,
    read: (c) => c.background,
    write: (c, v) => c.copyWith(background: v),
    swatches: AvatarPalette.backgrounds,
  ),
];

class AvatarEditorSheet extends ConsumerStatefulWidget {
  const AvatarEditorSheet({super.key, required this.initial});

  final AvatarConfig initial;

  @override
  ConsumerState<AvatarEditorSheet> createState() => _AvatarEditorSheetState();
}

class _AvatarEditorSheetState extends ConsumerState<AvatarEditorSheet> {
  late final ValueNotifier<AvatarConfig> _draft = ValueNotifier(widget.initial);

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final config = _draft.value;
    final saved = await ref.read(avatarSaveProvider.notifier).save(config);
    if (saved && mounted) Navigator.of(context).pop(config);
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = ref.watch(avatarSaveProvider.select((s) => s.isLoading));
    final hasError = ref.watch(avatarSaveProvider.select((s) => s.hasError));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Preview(draft: _draft),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal,
              vertical: AppSpacing.sm,
            ),
            itemCount: _options.length,
            itemBuilder: (_, index) =>
                _OptionRow(spec: _options[index], draft: _draft),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.sm,
            AppSpacing.screenHorizontal,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasError)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    "Couldn't save your avatar. Check your connection and "
                    'try again.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.colors.error),
                  ),
                ),
              AppButton(label: 'Save', isLoading: isSaving, onPressed: _save),
            ],
          ),
        ),
      ],
    );
  }
}

/// Live full-body preview; rebuilds only itself when the draft changes.
class _Preview extends StatelessWidget {
  const _Preview({required this.draft});

  final ValueNotifier<AvatarConfig> draft;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AvatarConfig>(
      valueListenable: draft,
      builder: (_, config, _) => Container(
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
        ),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        width: double.infinity,
        decoration: BoxDecoration(
          color: AvatarPalette.backgrounds[config.background],
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Center(
          child: AppAvatarBody(
            config: config,
            size: AppSpacing.avatarBodyEditor,
            pose: AvatarPose.wave,
            semanticLabel: 'Avatar preview',
          ),
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.spec, required this.draft});

  final _OptionSpec spec;
  final ValueNotifier<AvatarConfig> draft;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(spec.label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: AppSpacing.minTouchTarget,
            child: ValueListenableBuilder<AvatarConfig>(
              valueListenable: draft,
              builder: (_, config, _) => ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: spec.count,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (_, index) {
                  final swatches = spec.swatches;
                  return _OptionButton(
                    label: '${spec.label} ${index + 1}',
                    selected: spec.read(config) == index,
                    onTap: () => draft.value = spec.write(config, index),
                    child: swatches != null
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: swatches[index],
                              shape: BoxShape.circle,
                            ),
                          )
                        : AppAvatar(config: spec.write(config, index)),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Round 48px choice with an orange ring when selected.
class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: AppSpacing.minTouchTarget,
          height: AppSpacing.minTouchTarget,
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? colors.orange : colors.muted,
              width: selected ? AppSpacing.ringWidth : 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
