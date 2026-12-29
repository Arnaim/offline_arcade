import 'package:flutter/material.dart';

/// Thumb-friendly inverted-T direction pad. Keep the controls in their
/// spatial positions on narrow phones rather than allowing a wrapping row.
class ArcadeDirectionPad extends StatelessWidget {
  const ArcadeDirectionPad({super.key, required this.onDirection});

  final ValueChanged<String> onDirection;
  static const double _side = 56;

  Widget _button(String command, String label, IconData icon) =>
      SizedBox.square(
        dimension: _side,
        child: IconButton.filledTonal(
          tooltip: label,
          style: IconButton.styleFrom(
            minimumSize: const Size.square(_side),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => onDirection(command),
          icon: Icon(icon, size: 30),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _button('↑', 'Move up', Icons.keyboard_arrow_up),
      const SizedBox(height: 4),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _button('←', 'Move left', Icons.keyboard_arrow_left),
          const SizedBox(width: 4),
          _button('↓', 'Move down', Icons.keyboard_arrow_down),
          const SizedBox(width: 4),
          _button('→', 'Move right', Icons.keyboard_arrow_right),
        ],
      ),
    ],
  );
}
