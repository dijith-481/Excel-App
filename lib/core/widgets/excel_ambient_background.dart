import 'dart:async';
import 'dart:ui' as ui;

import 'package:excelapp2025/core/services/device_perf_service.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BakedBgPair {
  final ui.Image sharp;
  final ui.Image blurred;
  const BakedBgPair({required this.sharp, required this.blurred});
}

/// Static GPU texture cache for the Multiverse ambient background.
/// Produces 1 opaque `ui.Image` for screens and 1 tiny pre-blurred `ui.Image`
/// for modals/overlays (zero per-frame `BackdropFilter` cost).
class ExcelBackgroundCache {
  ExcelBackgroundCache._();

  static final Map<String, BakedBgPair> _cache = {};
  static final Map<String, Future<BakedBgPair>> _inFlight = {};

  static String _key(bool isDark, bool showWatermark, PerfTier tier) =>
      '${isDark ? "d" : "l"}_${showWatermark ? 1 : 0}_${tier.index}';

  static ui.Image? getSharpSync({
    required bool isDark,
    required bool showWatermark,
  }) =>
      _cache[_key(isDark, showWatermark, DevicePerfService.instance.tier)]
          ?.sharp;

  /// Use inside `ExcelLegacyOverlay`, `DeveloperCreditsSheet`, or modals
  /// instead of `BackdropFilter(sigma: 28)`!
  static ui.Image? getBlurredSync({
    required bool isDark,
    bool showWatermark = true,
  }) =>
      _cache[_key(isDark, showWatermark, DevicePerfService.instance.tier)]
          ?.blurred;

  static Future<void> prebake(
    BuildContext context, {
    bool showWatermark = true,
  }) {
    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    return ensureBaked(
      logicalSize: size,
      dpr: dpr,
      isDark: isDark,
      showWatermark: showWatermark,
      surfaceColor: scheme.surface,
      watermarkOpacity: surfaces.watermarkOpacity,
    );
  }

  static Future<BakedBgPair> ensureBaked({
    required Size logicalSize,
    required double dpr,
    required bool isDark,
    required bool showWatermark,
    required Color surfaceColor,
    required double watermarkOpacity,
  }) {
    final tier = DevicePerfService.instance.tier;
    final key = _key(isDark, showWatermark, tier);
    final hit = _cache[key];
    if (hit != null) return Future.value(hit);

    final inflight = _inFlight[key];
    if (inflight != null) return inflight;

    final future = _bakeInternal(
      logicalSize: logicalSize,
      dpr: dpr,
      isDark: isDark,
      showWatermark: showWatermark,
      surfaceColor: surfaceColor,
      watermarkOpacity: watermarkOpacity,
      scale: DevicePerfService.instance.backgroundBakeScale,
    ).then((pair) {
      _cache[key] = pair;
      return pair;
    }).whenComplete(() => _inFlight.remove(key));

    _inFlight[key] = future;
    return future;
  }

  static Future<ui.Image> _loadAssetImage(String path, int targetWidth) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: targetWidth,
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Rect _coverSrcRect(Size imageSize, Size dstSize) {
    final fitted = applyBoxFit(BoxFit.cover, imageSize, dstSize);
    final src = fitted.source;
    final dx = (imageSize.width - src.width) * 0.5;
    final dy = (imageSize.height - src.height) * 0.5;
    return Rect.fromLTWH(dx, dy, src.width, src.height);
  }

  static Future<BakedBgPair> _bakeInternal({
    required Size logicalSize,
    required double dpr,
    required bool isDark,
    required bool showWatermark,
    required Color surfaceColor,
    required double watermarkOpacity,
    required double scale,
  }) async {
    final safeW = logicalSize.width <= 0 ? 390.0 : logicalSize.width;
    final safeH = logicalSize.height <= 0 ? 844.0 : logicalSize.height;

    final int w = (safeW * dpr * scale).round().clamp(240, 600);
    final int h = (safeH * dpr * scale).round().clamp(480, 1280);
    final size = Size(w.toDouble(), h.toDouble());
    final rect = Offset.zero & size;

    final bgImg = await _loadAssetImage(
      isDark
          ? 'assets/images/multiverse_bg_dark.jpg'
          : 'assets/images/multiverse_bg_light.jpg',
      w,
    );
    ui.Image? logoImg;
    if (showWatermark) {
      logoImg = await _loadAssetImage(ExcelAssets.logoLockup, (w * 0.7).round());
    }

    // 1. Bake sharp ambient background (100% opaque result!)
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, rect);

    canvas.drawRect(rect, Paint()..color = surfaceColor);

    final bgSrc = _coverSrcRect(
      Size(bgImg.width.toDouble(), bgImg.height.toDouble()),
      size,
    );
    canvas.drawImageRect(
      bgImg,
      bgSrc,
      rect,
      Paint()
        ..color = Colors.white.withValues(alpha: isDark ? 0.44 : 0.58)
        ..filterQuality = FilterQuality.medium,
    );

    // Soft radial corner orbs (scaled proportionally to baked canvas)
    final unit = w / safeW;
    void blob(Offset c, double rLogical, Color color, double alpha) {
      final r = rLogical * unit;
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.36),
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, paint);
    }

    blob(Offset(w * 0.14, h * 0.12), 250, ExcelColors.brandMagenta,
        isDark ? 0.34 : 0.28);
    blob(Offset(w * 0.88, h * 0.26), 235, const Color(0xFFFC5929),
        isDark ? 0.30 : 0.24);
    blob(Offset(w * 0.78, h * 0.60), 215, const Color(0xFF7C3AED),
        isDark ? 0.24 : 0.18);
    blob(Offset(w * 0.20, h * 0.86), 235, ExcelColors.brandTeal,
        isDark ? 0.28 : 0.23);

    // Watermark baked directly into texture (zero runtime ClipRect/Opacity)
    if (logoImg != null) {
      const cropTop = 72.0 / 521.0;
      const cropH = (376.0 - 72.0) / 521.0;
      final srcRect = Rect.fromLTWH(
        0,
        logoImg.height * cropTop,
        logoImg.width.toDouble(),
        logoImg.height * cropH,
      );
      final markSize = 320.0 * unit;
      final dstRect = Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.5),
        width: markSize,
        height: markSize,
      );
      canvas.drawImageRect(
        logoImg,
        srcRect,
        dstRect,
        Paint()
          ..color = Colors.white.withValues(alpha: watermarkOpacity * 0.42)
          ..filterQuality = FilterQuality.low,
      );
    }

    // Surface veil
    canvas.drawRect(
      rect,
      Paint()..color = surfaceColor.withValues(alpha: isDark ? 0.36 : 0.32),
    );

    final sharpPic = recorder.endRecording();
    final sharpImg = await sharpPic.toImage(w, h);
    sharpPic.dispose();
    bgImg.dispose();
    logoImg?.dispose();

    // 2. Bake tiny 0.22x heavily-blurred copy for overlays/sheets/dev credits.
    final int bw = (w * 0.45).round().clamp(140, 260);
    final int bh = (h * 0.45).round().clamp(280, 560);
    final bRect = Rect.fromLTWH(0, 0, bw.toDouble(), bh.toDouble());
    final blurRecorder = ui.PictureRecorder();
    final blurCanvas = Canvas(blurRecorder, bRect);
    blurCanvas.drawRect(bRect, Paint()..color = surfaceColor);
    blurCanvas.drawImageRect(
      sharpImg,
      rect,
      bRect,
      Paint()
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: 10,
          sigmaY: 10,
          tileMode: TileMode.clamp,
        ),
    );
    final blurPic = blurRecorder.endRecording();
    final blurredImg = await blurPic.toImage(bw, bh);
    blurPic.dispose();

    return BakedBgPair(sharp: sharpImg, blurred: blurredImg);
  }
}

/// Shared Multiverse ambient background backed by a single pre-baked `ui.Image`.
class ExcelAmbientBackground extends StatefulWidget {
  final Widget child;
  final bool showWatermark;
  final bool usePreblurred;

  const ExcelAmbientBackground({
    super.key,
    required this.child,
    this.showWatermark = true,
    this.usePreblurred = false,
  });

  @override
  State<ExcelAmbientBackground> createState() => _ExcelAmbientBackgroundState();
}

class _ExcelAmbientBackgroundState extends State<ExcelAmbientBackground> {
  ui.Image? _baked;
  String? _activeKey;

  @override
  void initState() {
    super.initState();
    DevicePerfService.instance.tierNotifier.addListener(_onTierChanged);
  }

  @override
  void dispose() {
    DevicePerfService.instance.tierNotifier.removeListener(_onTierChanged);
    super.dispose();
  }

  void _onTierChanged() {
    if (mounted) _resolveTexture();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveTexture();
  }

  void _resolveTexture() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tier = DevicePerfService.instance.tier;
    final key =
        '${isDark ? "d" : "l"}_${widget.showWatermark}_${widget.usePreblurred}_${tier.index}';
    if (_activeKey == key && _baked != null) return;
    _activeKey = key;

    final syncImg = widget.usePreblurred
        ? ExcelBackgroundCache.getBlurredSync(
            isDark: isDark,
            showWatermark: widget.showWatermark,
          )
        : ExcelBackgroundCache.getSharpSync(
            isDark: isDark,
            showWatermark: widget.showWatermark,
          );

    if (syncImg != null) {
      if (_baked != syncImg) {
        setState(() => _baked = syncImg);
      }
      return;
    }

    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final surface = context.excelColors.surface;
    final wmAlpha = context.excelSurfaces.watermarkOpacity;

    ExcelBackgroundCache.ensureBaked(
      logicalSize: size,
      dpr: dpr,
      isDark: isDark,
      showWatermark: widget.showWatermark,
      surfaceColor: surface,
      watermarkOpacity: wmAlpha,
    ).then((pair) {
      if (!mounted || _activeKey != key) return;
      setState(() {
        _baked = widget.usePreblurred ? pair.blurred : pair.sharp;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: _baked != null
              ? RawImage(
                  image: _baked,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.low,
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: scheme.surface),
                    Opacity(
                      opacity: isDark ? 0.44 : 0.58,
                      child: Image.asset(
                        isDark
                            ? 'assets/images/multiverse_bg_dark.jpg'
                            : 'assets/images/multiverse_bg_light.jpg',
                        fit: BoxFit.cover,
                        cacheWidth: 640,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.low,
                      ),
                    ),
                  ],
                ),
        ),
        widget.child,
      ],
    );
  }
}
