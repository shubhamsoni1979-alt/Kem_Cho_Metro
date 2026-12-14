import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_snack.dart';
import '../data/chat_message.dart';

/// Play button, waveform, speed chip and length. Display only for now.
class VoiceNoteRow extends StatelessWidget {
  const VoiceNoteRow({super.key, required this.meta, required this.color});

  final VoiceMeta meta;

  /// Waveform colour (the sender's colour).
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final length = formatCountdown(meta.duration);
    return Semantics(
      label: 'Voice note, $length',
      excludeSemantics: true,
      button: true,
      onTap: () => _comingSoon(context),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.voiceRowMax),
          child: Row(
            children: [
              IconButton.filled(
                tooltip: 'Play',
                style: IconButton.styleFrom(
                  backgroundColor: colors.orange,
                  foregroundColor: colors.onOrange,
                ),
                onPressed: () => _comingSoon(context),
                icon: const Icon(Icons.play_arrow_rounded),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SizedBox(
                  height: AppSpacing.voiceWave,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _WavePainter(bars: meta.bars, color: color),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs / 2,
                ),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text('1x', style: textTheme.labelSmall),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                length,
                style: textTheme.labelMedium?.copyWith(color: colors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _comingSoon(BuildContext context) =>
      showAppSnack(context, 'Playing voice notes is coming soon.');
}

class _WavePainter extends CustomPainter {
  const _WavePainter({required this.bars, required this.color});

  final List<double> bars;
  final Color color;

  /// Used when a voice note has no waveform.
  static const List<double> _flat = [0.3, 0.5, 0.4, 0.6, 0.35, 0.5, 0.3];

  @override
  void paint(Canvas canvas, Size size) {
    final values = bars.isEmpty ? _flat : bars;
    const gap = AppSpacing.voiceBarGap;
    const width = AppSpacing.voiceBar;
    final count = ((size.width + gap) / (width + gap)).floor();
    if (count <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    final mid = size.height / 2;
    for (var i = 0; i < count; i++) {
      final v = values[(i * values.length / count).floor()];
      final h = (size.height - width) * v.clamp(0.1, 1) / 2;
      final x = width / 2 + i * (width + gap);
      canvas.drawLine(Offset(x, mid - h), Offset(x, mid + h), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.color != color || !identical(old.bars, bars);
}
