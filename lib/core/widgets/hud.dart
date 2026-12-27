import 'package:flutter/material.dart';

/// Horizontally centered row of HUD chips. Scales down on narrow screens
/// instead of overflowing.
class HudBar extends StatelessWidget {
  const HudBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact label/value pill used in game HUDs.
class HudChip extends StatelessWidget {
  const HudChip({
    super.key,
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (label == 'Score' && int.tryParse(value) != null)
            AnimatedScore(value: int.parse(value), style: TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:color ?? scheme.onSurface))
          else Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color ?? scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

/// A number that briefly pops whenever its value changes.
class AnimatedScore extends StatelessWidget {
  const AnimatedScore({
    super.key,
    required this.value,
    this.style,
  });

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(value),
      tween: Tween(begin: 1.25, end: 1),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Text('$value', style: style),
    );
  }
}

/// Thin horizontal timer bar that drains from [totalMs] to zero.
class CountdownBar extends StatelessWidget {
  const CountdownBar({
    super.key,
    required this.remainingMs,
    required this.totalMs,
  });

  final int remainingMs;
  final int totalMs;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fraction = totalMs <= 0 ? 0.0 : (remainingMs / totalMs).clamp(0, 1).toDouble();
    final color = fraction > 0.5
        ? scheme.primary
        : fraction > 0.25
            ? Colors.amber.shade700
            : Colors.red.shade600;
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: LinearProgressIndicator(
        value: fraction,
        minHeight: 8,
        backgroundColor: scheme.surfaceContainerHighest,
        color: color,
      ),
    );
  }
}