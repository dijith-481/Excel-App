import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:excelapp2025/core/services/device_perf_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class ImageCacheService {
  static final ImageCacheService _instance = ImageCacheService._internal();
  factory ImageCacheService() => _instance;
  ImageCacheService._internal();

  final http.Client _httpClient = http.Client();
  final LinkedHashMap<String, Uint8List> _memoryCache =
      LinkedHashMap<String, Uint8List>();
  final LinkedHashMap<String, ImageProvider> _providerCache =
      LinkedHashMap<String, ImageProvider>();
  final Map<String, Future<Uint8List?>> _inFlight = {};
  Future<Directory>? _cacheDirFuture;

  static const int _maxMemoryCacheSize = 120;
  static const int _maxProviderCacheSize = 180;

  /// Synchronous LRU memory-cache lookup for 0-frame instant rendering.
  Uint8List? getCachedSync(String url) {
    final bytes = _memoryCache.remove(url);
    if (bytes != null) {
      _memoryCache[url] = bytes;
    }
    return bytes;
  }

  /// Returns a stable cached [ImageProvider] keyed by `(url, targetW, targetH)`
  /// so Flutter's native [ImageCache] reuses already-decoded GPU textures
  /// without re-decoding when list items recycle during fast scrolling.
  ImageProvider providerFor(
    String url,
    Uint8List bytes, {
    int? cacheWidth,
    int? cacheHeight,
  }) {
    final key = '$url|$cacheWidth|$cacheHeight';
    final existing = _providerCache.remove(key);
    if (existing != null) {
      _providerCache[key] = existing;
      return existing;
    }

    ImageProvider provider = MemoryImage(bytes);
    if (cacheWidth != null || cacheHeight != null) {
      provider = ResizeImage(
        provider,
        width: cacheWidth,
        height: cacheWidth == null ? cacheHeight : null,
      );
    }

    if (_providerCache.length >= _maxProviderCacheSize) {
      _providerCache.remove(_providerCache.keys.first);
    }
    _providerCache[key] = provider;
    return provider;
  }

  /// Prefetch a batch of image URLs silently in the background into memory & disk.
  Future<void> preloadUrls(Iterable<String> urls) async {
    final pending = urls
        .where((u) => u.startsWith('http') && !_memoryCache.containsKey(u))
        .toSet()
        .toList();
    if (pending.isEmpty) return;

    const batchSize = 3;
    for (var i = 0; i < pending.length; i += batchSize) {
      final slice = pending.skip(i).take(batchSize);
      await Future.wait(slice.map(getImage));
    }
  }

  Future<Directory> _getCacheDirectory() {
    return _cacheDirFuture ??= () async {
      final directory = await getTemporaryDirectory();
      final cacheDir = Directory('${directory.path}/image_cache');
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }
      return cacheDir;
    }();
  }

  String _generateCacheKey(String url) =>
      md5.convert(utf8.encode(url)).toString();

  Future<Uint8List?> getImage(String url) async {
    final mem = getCachedSync(url);
    if (mem != null) return mem;

    final existing = _inFlight[url];
    if (existing != null) return existing;

    final future = _fetchAndCache(url);
    _inFlight[url] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(url);
    }
  }

  Future<Uint8List?> _fetchAndCache(String url) async {
    final cacheKey = _generateCacheKey(url);
    final cacheDir = await _getCacheDirectory();
    final file = File('${cacheDir.path}/$cacheKey');

    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      _addToMemoryCache(url, bytes);
      return bytes;
    }

    try {
      final response = await _httpClient.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        file.writeAsBytes(bytes, flush: false).catchError((_) => file);
        _addToMemoryCache(url, bytes);
        return bytes;
      }
    } catch (_) {
      // Silently fail for production
    }

    return null;
  }

  void _addToMemoryCache(String url, Uint8List bytes) {
    _memoryCache.remove(url);
    if (_memoryCache.length >= _maxMemoryCacheSize) {
      _memoryCache.remove(_memoryCache.keys.first);
    }
    _memoryCache[url] = bytes;
  }

  Future<void> clearCache() async {
    _memoryCache.clear();
    _providerCache.clear();
    final cacheDir = await _getCacheDirectory();
    if (await cacheDir.exists()) {
      await cacheDir.delete(recursive: true);
    }
    _cacheDirFuture = null;
  }

  Future<int> getCacheSize() async {
    final cacheDir = await _getCacheDirectory();
    if (!await cacheDir.exists()) return 0;

    int totalSize = 0;
    await for (final entity in cacheDir.list(recursive: true)) {
      if (entity is File) {
        totalSize += await entity.length();
      }
    }
    return totalSize;
  }
}

/// Cached Image Widget tuned for 120Hz scrolling lists.
class CachedImage extends StatefulWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final BorderRadius? borderRadius;
  final FilterQuality filterQuality;
  final bool skipResize;
  final ImageFrameBuilder? frameBuilder;

  const CachedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.borderRadius,
    this.filterQuality = FilterQuality.low,
    this.skipResize = false,
    this.frameBuilder,
  });

  @override
  State<CachedImage> createState() => _CachedImageState();
}

class _CachedImageState extends State<CachedImage> {
  final ImageCacheService _cacheService = ImageCacheService();
  Uint8List? _imageBytes;
  bool _isLoading = true;
  bool _hasError = false;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _syncOrLoad();
  }

  @override
  void didUpdateWidget(covariant CachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _loadToken++;
      _syncOrLoad();
    }
  }

  void _syncOrLoad() {
    final sync = _cacheService.getCachedSync(widget.imageUrl);
    if (sync != null) {
      _imageBytes = sync;
      _isLoading = false;
      _hasError = false;
    } else {
      _imageBytes = null;
      _isLoading = true;
      _hasError = false;
      _loadImage(_loadToken);
    }
  }

  Future<void> _loadImage(int token) async {
    try {
      final bytes = await _cacheService.getImage(widget.imageUrl);
      if (!mounted || token != _loadToken) return;
      setState(() {
        _imageBytes = bytes;
        _isLoading = false;
        _hasError = bytes == null;
      });
    } catch (_) {
      if (!mounted || token != _loadToken) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget child;

    if (_isLoading) {
      // Static placeholder: avoids spawning CircularProgressIndicator tickers
      // on every off-screen/loading card during fast 120Hz flings.
      child = widget.placeholder ??
          ColoredBox(
            color: const Color(0xFF1A1725),
            child: SizedBox(width: widget.width, height: widget.height),
          );
    } else if (_hasError || _imageBytes == null) {
      child = widget.errorWidget ??
          Container(
            width: widget.width,
            height: widget.height,
            color: const Color(0xFF14121A),
            child: const Icon(
              Icons.event_rounded,
              color: Colors.white54,
              size: 24,
            ),
          );
    } else {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final maxCap = DevicePerfService.instance.maxImageDecodeWidth;
      int? targetW = (widget.width != null && widget.width!.isFinite)
          ? (widget.width! * dpr).round().clamp(32, maxCap)
          : null;
      final int? targetH = (widget.height != null && widget.height!.isFinite)
          ? (widget.height! * dpr).round().clamp(32, maxCap)
          : null;

      // Never allow null/infinite dimensions to decode raw 4K textures!
      if (targetW == null && targetH == null) {
        final screenW = MediaQuery.sizeOf(context).width;
        targetW = (screenW * dpr).round().clamp(128, maxCap);
      }

      final provider = widget.skipResize
          ? _cacheService.providerFor(widget.imageUrl, _imageBytes!)
          : _cacheService.providerFor(
              widget.imageUrl,
              _imageBytes!,
              cacheWidth: targetW,
              cacheHeight: targetW == null ? targetH : null,
            );

      child = Image(
        image: provider,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        gaplessPlayback: true,
        filterQuality: widget.filterQuality,
        frameBuilder: widget.frameBuilder,
      );
    }

    if (widget.borderRadius != null && widget.borderRadius != BorderRadius.zero) {
      return ClipRRect(borderRadius: widget.borderRadius!, child: child);
    }

    return child;
  }
}
