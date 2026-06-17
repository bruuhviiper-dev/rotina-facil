import 'package:flutter/material.dart';

/// Checkbox grande animado (escala + cor + bounce) ao marcar um hábito.
class HabitCheck extends StatefulWidget {
  final bool checked;
  final Color color;
  final VoidCallback onTap;
  final double size;

  const HabitCheck({
    super.key,
    required this.checked,
    required this.color,
    required this.onTap,
    this.size = 34,
  });

  @override
  State<HabitCheck> createState() => _HabitCheckState();
}

class _HabitCheckState extends State<HabitCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 60),
  ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!widget.checked) {
      _controller.forward(from: 0);
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      checked: widget.checked,
      label: widget.checked
          ? 'Hábito concluído. Toque para desmarcar.'
          : 'Hábito não concluído. Toque para marcar como feito.',
      child: GestureDetector(
        onTap: _handleTap,
        behavior: HitTestBehavior.opaque,
        child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: widget.checked ? widget.color : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.checked
                  ? widget.color
                  : theme.colorScheme.onSurface.withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: widget.checked ? 1 : 0,
            child: Icon(
              Icons.check_rounded,
              size: widget.size * 0.66,
              color: Colors.white,
            ),
          ),
        ),
        ),
      ),
    );
  }
}
