import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Crisp monochrome loader using the **exact real Excel 2026 PNG silhouette**
/// (`assets/logos/excel_2026_silhouette.png`) with a smooth diagonal shimmer
/// sweep and subtle breathing pulse.
class ExcelMonochromeLoader extends StatefulWidget {
  final double size;
  final Color? color;

  const ExcelMonochromeLoader({
    super.key,
    this.size = 68,
    this.color,
  });

  @override
  State<ExcelMonochromeLoader> createState() => _ExcelMonochromeLoaderState();
}

class _ExcelMonochromeLoaderState extends State<ExcelMonochromeLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.color ?? Theme.of(context).colorScheme.primary;
    final logo = Image.asset(
      'assets/logos/excel_2026_silhouette.png',
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      color: ink,
      colorBlendMode: BlendMode.srcIn,
    );

    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final pulse = 0.95 + 0.05 * math.sin(t * 2 * math.pi);
          final shimmer = -0.35 + 1.70 * Curves.easeInOut.transform(t);

          return Transform.scale(
            scale: pulse,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Opacity(
                  opacity: 0.20,
                  child: logo,
                ),
                ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: const [
                      Colors.transparent,
                      Colors.white,
                      Colors.white,
                      Colors.transparent,
                    ],
                    stops: [
                      (shimmer - 0.34).clamp(0.0, 1.0),
                      (shimmer - 0.12).clamp(0.0, 1.0),
                      (shimmer + 0.12).clamp(0.0, 1.0),
                      (shimmer + 0.34).clamp(0.0, 1.0),
                    ],
                  ).createShader(bounds),
                  child: logo,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
