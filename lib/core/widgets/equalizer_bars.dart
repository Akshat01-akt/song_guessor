import 'dart:math';
import 'package:flutter/material.dart';

/// Small animated equalizer — decorative "audio is playing" motif used on
/// the splash screen and anywhere else that wants a music-app heartbeat
/// rather than a bare spinner.
class EqualizerBars extends StatefulWidget {
  const EqualizerBars({super.key, this.color, this.barCount = 4, this.height = 28});

  final Color? color;
  final int barCount;
  final double height;

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<double> _phaseOffsets;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
    final random = Random(7); // fixed seed — a stable, pleasant-looking pattern
    _phaseOffsets = List.generate(widget.barCount, (_) => random.nextDouble() * pi * 2);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < widget.barCount; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                _Bar(
                  color: color,
                  maxHeight: widget.height,
                  value:
                      0.25 +
                      0.75 * (0.5 + 0.5 * sin(_controller.value * pi * 2 + _phaseOffsets[i])),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.color, required this.maxHeight, required this.value});

  final Color color;
  final double maxHeight;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      height: (maxHeight * value).clamp(4, maxHeight),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
    );
  }
}
