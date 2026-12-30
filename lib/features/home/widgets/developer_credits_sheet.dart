import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/widgets/excel_ambient_background.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the fullscreen Developer Credits signature wall with a calm fade-in
/// over the live Excel Legacy frosted glass (zero zoom/RRect wipe).
Future<void> showDeveloperCreditsOverlay(
  BuildContext context, {
  Rect? originRect,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: const Duration(milliseconds: 360),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, animation, __) => DeveloperCreditsSheet(
        routeAnimation: animation,
      ),
      transitionsBuilder: (context, animation, _, child) => child,
    ),
  );
}

class _DevCredit {
  final String name;
  final String email;
  final String role;
  final Alignment alignment; // target organic spot relative to screen
  final double rotation; // subtle signature tilt (radians)
  final Color color;
  final double fontSize;
  final double wght;
  final double wdth;
  final double rond;
  final double slnt;
  final double letterSpacing;
  final bool underline;
  final bool is2026;

  const _DevCredit({
    required this.name,
    required this.email,
    required this.role,
    required this.alignment,
    required this.rotation,
    required this.color,
    required this.fontSize,
    required this.wght,
    required this.wdth,
    required this.rond,
    required this.slnt,
    required this.letterSpacing,
    this.underline = false,
    this.is2026 = false,
  });
}

/// Balanced vertical bands with loose, organic horizontal offsets so the wall
/// breathes evenly around the emblem like a set of scattered signatures.
const List<_DevCredit> _credits = [
  _DevCredit(
    name: 'Pranav M',
    email: 'pranavm265@gmail.com',
    role: 'Contributed in 2025',
    alignment: Alignment(-0.50, -0.80),
    rotation: -0.06,
    color: Color(0xFFFFC2DA),
    fontSize: 31,
    wght: 860,
    wdth: 94,
    rond: 90,
    slnt: -10,
    letterSpacing: -0.8,
    underline: true,
  ),
  _DevCredit(
    name: 'Anet Davis',
    email: 'anetndavis@gmail.com',
    role: 'Contributed in 2025',
    alignment: Alignment(0.44, -0.78),
    rotation: 0.045,
    color: Colors.white,
    fontSize: 25,
    wght: 520,
    wdth: 110,
    rond: 100,
    slnt: -8,
    letterSpacing: 0.1,
  ),
  _DevCredit(
    name: 'Nived R S',
    email: 'nivedrsalini@gmail.com',
    role: 'Contributed in 2025',
    alignment: Alignment(-0.55, -0.30),
    rotation: 0.04,
    color: Color(0xFFFFD4BE),
    fontSize: 25,
    wght: 720,
    wdth: 74,
    rond: 15,
    slnt: -10,
    letterSpacing: 0.5,
  ),
  _DevCredit(
    name: 'Ashwin Sajeev',
    email: 'ashmercesletifercoc@gmail.com',
    role: 'Contributed in 2025',
    alignment: Alignment(0.48, -0.31),
    rotation: -0.04,
    color: Color(0xFFB5F5EE),
    fontSize: 22,
    wght: 780,
    wdth: 96,
    rond: 100,
    slnt: -6,
    letterSpacing: -0.4,
    underline: true,
  ),
  _DevCredit(
    name: 'Aaron Kurian Abraham',
    email: 'aaronkuriabraham@gmail.com',
    role: 'Contributed in 2025',
    alignment: Alignment(-0.14, 0.28),
    rotation: -0.02,
    color: Color(0xFFFDE68A),
    fontSize: 20,
    wght: 540,
    wdth: 102,
    rond: 85,
    slnt: -9,
    letterSpacing: 0.1,
  ),
  _DevCredit(
    name: 'Joe Cyriac',
    email: 'joecyriac20@gmail.com',
    role: 'Contributed in 2025',
    alignment: Alignment(0.12, 0.50),
    rotation: -0.05,
    color: Color(0xFFFFD4BE),
    fontSize: 26,
    wght: 860,
    wdth: 84,
    rond: 100,
    slnt: -10,
    letterSpacing: -0.5,
    underline: true,
  ),
  _DevCredit(
    name: 'Isha Paulin I B',
    email: 'ishapaulinib246@gmail.com',
    role: 'Contributed in 2025',
    alignment: Alignment(0.48, 0.84),
    rotation: 0.045,
    color: Color(0xFFFFC2DA),
    fontSize: 21,
    wght: 620,
    wdth: 30,
    rond: 28,
    slnt: -9,
    letterSpacing: 0.2,
  ),
  _DevCredit(
    name: 'Dijith Dinesh',
    email: 'dijithdinesh481@gmail.com',
    role: 'Contributed in 2026',
    alignment: Alignment(-0.32, 0.74),
    rotation: -0.025,
    color: Colors.white,
    fontSize: 25,
    wght: 920,
    wdth: 110,
    rond: 100,
    slnt: -8,
    letterSpacing: -0.9,
    underline: true,
    is2026: true,
  ),
  _DevCredit(
    name: 'Niranjana A',
    email: 'niranjana6002@gmail.com',
    role: 'Contributed in 2025',
    alignment: Alignment(-0.42, 0.88),
    rotation: 0.035,
    color: Color(0xFFB5F5EE),
    fontSize: 22,
    wght: 540,
    wdth: 118,
    rond: 60,
    slnt: -6,
    letterSpacing: -0.2,
    underline: true,
  ),
  _DevCredit(
    name: 'Anjana Anoop',
    email: 'anjanaanoop60@gmail.com',
    role: 'Contributed in 2025',
    alignment: Alignment(0.08, -0.56),
    rotation: 0.03,
    color: Colors.white,
    fontSize: 24,
    wght: 840,
    wdth: 96,
    rond: 80,
    slnt: -8,
    letterSpacing: -0.4,
    underline: true,
  ),
];

class DeveloperCreditsSheet extends StatefulWidget {
  final Animation<double>? routeAnimation;

  const DeveloperCreditsSheet({
    super.key,
    this.routeAnimation,
  });

  @override
  State<DeveloperCreditsSheet> createState() => _DeveloperCreditsSheetState();
}

class _DeveloperCreditsSheetState extends State<DeveloperCreditsSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  _DevCredit? _selected;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final size = MediaQuery.sizeOf(context);
    final hasSelection = _selected != null;

    final routeAnim =
        widget.routeAnimation ?? const AlwaysStoppedAnimation<double>(1.0);
    final curvedRoute = CurvedAnimation(
      parent: routeAnim,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return PredictiveBackWrapper(
      style: PredictiveBackStyle.dialog,
      onBack: () => Navigator.of(context).pop(),
      child: AnimatedBuilder(
        animation: curvedRoute,
        builder: (context, content) {
          final t = curvedRoute.value;
          final alpha = t.clamp(0.0, 1.0);
          // Pre-baked blurred Multiverse backdrop + signature red glass gradient;
          // both fade out with `t` on close so it dissolves smoothly back into
          // the Excel Legacy screen underneath (no hard cut to a solid color).
          final backdrop = RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ExcelAmbientBackground(
                  usePreblurred: true,
                  child: SizedBox.expand(),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xE8C81D5E),
                        Color(0xF09C1449),
                        Color(0xF76B0A32),
                      ],
                      stops: [0.0, 0.52, 1.0],
                    ),
                  ),
                ),
                ColoredBox(
                  color: const Color(0xFF14040C).withValues(alpha: 0.07 * t),
                ),
              ],
            ),
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              if (alpha >= 0.999) backdrop else Opacity(opacity: alpha, child: backdrop),
              Opacity(
                opacity: alpha,
                child: Transform.scale(
                  scale: 0.94 + 0.06 * t,
                  child: content,
                ),
              ),
            ],
          );
        },
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (_selected != null) setState(() => _selected = null);
            },
            child: Stack(
              fit: StackFit.expand,
              children: [

            // Subtle luminous aura centered behind the active emblem/name
            IgnorePointer(
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutCubic,
                  width: hasSelection ? 360 : 280,
                  height: hasSelection ? 360 : 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        (_selected?.color ?? Colors.white)
                            .withValues(alpha: hasSelection ? 0.16 : 0.10),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Center Excel 2026 emblem — stays visible & rises higher above the huge focused name!
            Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final pop = Curves.easeOutBack.transform(
                    (_controller.value / 0.35).clamp(0.0, 1.0),
                  );
                  return Transform.scale(scale: 0.72 + 0.28 * pop, child: child);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 520),
                  curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                  transform: Matrix4.translationValues(
                    0,
                    hasSelection ? -178.0 : 0.0,
                    0,
                  ),
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 480),
                    curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                    scale: hasSelection ? 1.48 : 1.0,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 420),
                      switchInCurve: const Cubic(0.22, 1.0, 0.36, 1.0),
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.78, end: 1.0)
                              .animate(anim),
                          child: child,
                        ),
                      ),
                      child: (hasSelection && !(_selected?.is2026 ?? true))
                          ? SizedBox(
                              key: const ValueKey('credits-logo-2025'),
                              width: 92,
                              height: 92,
                              child: Image.asset(
                                'assets/logos/marks/2025.png',
                                fit: BoxFit.contain,
                              ),
                            )
                          : const _Credits2026Mark(
                              key: ValueKey('credits-logo-2026'),
                              size: 92,
                            ),
                    ),
                  ),
                ),
              ),
            ),

            // Handwritten-feeling Google Sans Flex signatures on balanced bands.
            // All names bloom together with one calm settle; tapping any name
            // glides it to center, straightens its tilt, and fades the rest away!
            ...List.generate(_credits.length, (i) {
              final dev = _credits[i];
              final isSelected = _selected?.name == dev.name;

              final restX = dev.alignment.x * (size.width * 0.38);
              final restY = dev.alignment.y * (size.height * 0.34);

              return AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final raw = ((_controller.value - 0.06) / 0.62).clamp(
                    0.0,
                    1.0,
                  );
                  final slide = const Cubic(0.05, 0.7, 0.1, 1.0).transform(raw);
                  final entranceFade =
                      Curves.easeOut.transform((raw / 0.65).clamp(0.0, 1.0));
                  final entranceScale = 0.72 + 0.28 * slide;

                  final targetOffset = isSelected
                      ? const Offset(0, -10)
                      : Offset(restX * slide, restY * slide);
                  final targetOpacity = !hasSelection
                      ? entranceFade
                      : (isSelected ? 1.0 : 0.0);
                  final targetRotation = isSelected ? 0.0 : dev.rotation;
                  final targetScale = isSelected ? 1.0 : entranceScale;

                  return Center(
                    child: TweenAnimationBuilder<Offset>(
                      tween: Tween<Offset>(end: targetOffset),
                      duration: const Duration(milliseconds: 520),
                      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                      builder: (context, offset, animatedChild) {
                        return Transform.translate(
                          offset: offset,
                          child: animatedChild,
                        );
                      },
                      child: IgnorePointer(
                        ignoring: hasSelection && !isSelected,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 340),
                          curve: Curves.easeOutCubic,
                          opacity: targetOpacity,
                          child: AnimatedRotation(
                            duration: const Duration(milliseconds: 480),
                            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                            turns: targetRotation / (2 * 3.141592653589793),
                            child: AnimatedScale(
                              duration: const Duration(milliseconds: 480),
                              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                              scale: targetScale,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() {
                                  _selected = isSelected ? null : dev;
                                }),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isSelected ? 22 : 0,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AnimatedDefaultTextStyle(
                                        duration:
                                            const Duration(milliseconds: 460),
                                        curve:
                                            const Cubic(0.22, 1.0, 0.36, 1.0),
                                        textAlign: TextAlign.center,
                                        style: isSelected
                                            ? ExcelTypography.flex(
                                                fontSize: 52,
                                                wght: 960,
                                                wdth: 118,
                                                rond: 100,
                                                slnt: -8,
                                                letterSpacing: -1.8,
                                                height: 0.96,
                                                color: dev.color,
                                              )
                                            : ExcelTypography.flex(
                                                fontSize: dev.fontSize,
                                                wght: dev.wght,
                                                wdth: dev.wdth,
                                                rond: dev.rond,
                                                slnt: dev.slnt,
                                                letterSpacing:
                                                    dev.letterSpacing,
                                                height: 1.05,
                                                color: dev.color,
                                              ),
                                        child: Text(
                                          dev.name,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      if (dev.underline && !isSelected)
                                        CustomPaint(
                                          size: Size(
                                            dev.name.length *
                                                (dev.fontSize * 0.36),
                                            6,
                                          ),
                                          painter: _SignatureUnderlinePainter(
                                            color: dev.color
                                                .withValues(alpha: 0.42),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            }),

            // Clean inline details directly below the huge chunky focused name
            // (no heavy bottom card!). Tap anywhere to return to the wall.
            IgnorePointer(
              ignoring: !hasSelection,
              child: Center(
                child: Transform.translate(
                  offset: const Offset(0, 108),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 380),
                    curve: hasSelection
                        ? const Interval(0.32, 1.0, curve: Curves.easeOutCubic)
                        : Curves.easeInCubic,
                    opacity: hasSelection ? 1.0 : 0.0,
                    child: _selected == null
                        ? const SizedBox.shrink()
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _selected!.role,
                                textAlign: TextAlign.center,
                                style: ExcelTypography.flex(
                                  fontSize: 17,
                                  wght: 720,
                                  wdth: 106,
                                  rond: 70,
                                  color: _selected!.color
                                      .withValues(alpha: 0.92),
                                ),
                              ),
                              if (_selected!.email.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                GestureDetector(
                                  onTap: () => launchUrl(
                                    Uri.parse('mailto:${_selected!.email}'),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      HugeIcon(
                                        icon: HugeIcons.strokeRoundedMail01,
                                        color: Colors.white
                                            .withValues(alpha: 0.90),
                                        size: 16,
                                        strokeWidth: 2,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _selected!.email,
                                        style: ExcelTypography.bodyMd(
                                          color: Colors.white
                                              .withValues(alpha: 0.92),
                                        ).copyWith(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          decoration: TextDecoration.underline,
                                          decorationColor: Colors.white
                                              .withValues(alpha: 0.45),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                ),
              ),
            ),

            // Bottom-left hint text swaps smoothly between wall & focused states
            Positioned(
              left: ExcelSpacing.pageMargin,
              right: 92,
              bottom: bottomPad + ExcelSpacing.md + 20,
              child: IgnorePointer(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: Text(
                    hasSelection
                        ? 'Tap anywhere to return'
                        : 'Tap any name to view contribution',
                    key: ValueKey(hasSelection),
                    textAlign: TextAlign.left,
                    style: ExcelTypography.labelSm(
                      color: Colors.white.withValues(alpha: 0.64),
                    ),
                  ),
                ),
              ),
            ),

            // Consistent bottom-right frosted `×` close button (matches dock & Legacy!)
            Positioned(
              right: ExcelSpacing.pageMargin,
              bottom: bottomPad + ExcelSpacing.md,
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.20),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    customBorder: const CircleBorder(),
                    child: const Center(
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}

class _SignatureUnderlinePainter extends CustomPainter {
  final Color color;

  const _SignatureUnderlinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.7)
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height * 0.1,
        size.width,
        size.height * 0.45,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SignatureUnderlinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _Credits2026Mark extends StatelessWidget {
  final double size;

  const _Credits2026Mark({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    const double sourceWidth = 479;
    const double sourceHeight = 521;
    const double cropTopFraction = 72 / sourceHeight;
    const double cropHeightFraction = (376 - 72) / sourceHeight;

    final double fullImageHeight = size / cropHeightFraction;
    final double fullImageWidth = fullImageHeight * (sourceWidth / sourceHeight);

    return SizedBox(
      width: size,
      height: size,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minWidth: fullImageWidth,
          maxWidth: fullImageWidth,
          minHeight: fullImageHeight,
          maxHeight: fullImageHeight,
          child: Transform.translate(
            offset: Offset(0, -fullImageHeight * cropTopFraction),
            child: Image.asset(
              ExcelAssets.logoLockup,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
