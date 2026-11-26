import 'package:flutter/material.dart';

/// Gentle pulsing status dot for active workshop status and urgent badges.
class PulseStatusDot extends StatefulWidget {
  const PulseStatusDot({
    super.key,
    required this.color,
    this.size = 8.0,
    this.duration = const Duration(milliseconds: 1800),
  });

  final Color color;
  final double size;
  final Duration duration;

  @override
  State<PulseStatusDot> createState() => _PulseStatusDotState();
}

class _PulseStatusDotState extends State<PulseStatusDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size * 1.8,
      height: widget.size * 1.8,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final haloScale = 1.0 + (_controller.value * 0.75);
          final haloOpacity = (1.0 - _controller.value) * 0.45;
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: haloScale,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: haloOpacity),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
