import 'package:flutter/material.dart';
import 'package:wellbeing_and_islamic_app/core/theme/app_theme.dart';

/// A tactile 3D depth and tilt card wrapper that responds smoothly to pointer
/// hover or drag, providing subtle perspective elevation without jank.
/// Fully respects reduced-motion settings.
class TactileTiltCard extends StatefulWidget {
  const TactileTiltCard({
    required this.child,
    this.onTap,
    this.maxTilt = 0.06,
    this.elevation = 1.0,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double maxTilt;
  final double elevation;

  @override
  State<TactileTiltCard> createState() => _TactileTiltCardState();
}

class _TactileTiltCardState extends State<TactileTiltCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Offset _pointerOffset = Offset.zero;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.fast,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updatePointer(Offset localPosition, Size size) {
    if (MediaQuery.of(context).disableAnimations) return;
    final dx = (localPosition.dx / size.width) - 0.5;
    final dy = (localPosition.dy / size.height) - 0.5;
    setState(() {
      _pointerOffset = Offset(dx, dy);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return RepaintBoundary(
          child: MouseRegion(
            onEnter: (_) => setState(() => _isHovered = true),
            onExit: (_) {
              setState(() {
                _isHovered = false;
                _pointerOffset = Offset.zero;
              });
            },
            onHover: (event) =>
                _updatePointer(event.localPosition, size),
            child: GestureDetector(
              onTapDown: (_) => setState(() => _isHovered = true),
              onTapUp: (_) => setState(() => _isHovered = false),
              onTapCancel: () => setState(() => _isHovered = false),
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: AppMotion.fast,
                transform: reduceMotion
                    ? Matrix4.identity()
                    : (Matrix4.identity()
                      ..setEntry(3, 2, 0.001) // perspective
                      ..rotateX(
                          -_pointerOffset.dy * widget.maxTilt * (_isHovered ? 1 : 0))
                      ..rotateY(
                          _pointerOffset.dx * widget.maxTilt * (_isHovered ? 1 : 0))),
                transformAlignment: Alignment.center,
                child: widget.child,
              ),
            ),
          ),
        );
      },
    );
  }
}
