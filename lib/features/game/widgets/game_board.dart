import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/game.dart';

/// The 3x3 board. Cells on the winning line are highlighted. [onTap] is
/// null when it isn't my turn, which disables every cell.
class GameBoard extends StatelessWidget {
  const GameBoard({
    super.key,
    required this.board,
    this.winLine = const [],
    this.onTap,
  });

  final List<Mark?> board;
  final List<int> winLine;
  final void Function(int cell)? onTap;

  @override
  Widget build(BuildContext context) {
    final onTap = this.onTap;
    Widget cell(int i) => GameCell(
      index: i,
      mark: board[i],
      highlighted: winLine.contains(i),
      onTap: onTap == null || board[i] != null ? null : () => onTap(i),
    );
    Widget row(int r) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.gameGap,
      children: [for (var c = 0; c < 3; c++) cell(r * 3 + c)],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.gameGap,
      children: [for (var r = 0; r < 3; r++) row(r)],
    );
  }
}

/// One square: empty, X (orange) or O (sky blue).
class GameCell extends StatelessWidget {
  const GameCell({
    super.key,
    required this.index,
    required this.mark,
    this.highlighted = false,
    this.onTap,
  });

  final int index;
  final Mark? mark;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mark = this.mark;
    final row = index ~/ 3 + 1;
    final column = index % 3 + 1;
    final markColor = highlighted
        ? colors.onOrange
        : mark == Mark.x
        ? colors.orangeText
        : colors.skyText;
    return Semantics(
      button: onTap != null,
      label:
          'Row $row, column $column, '
          '${mark == null ? 'empty' : mark.symbol}'
          '${highlighted ? ', winning line' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox.square(
        dimension: AppSpacing.gameCell,
        child: Material(
          color: highlighted ? colors.orange : colors.card,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Center(
              child: mark == null
                  ? null
                  : Text(
                      mark.symbol,
                      textScaler: TextScaler.noScaling,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: markColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
