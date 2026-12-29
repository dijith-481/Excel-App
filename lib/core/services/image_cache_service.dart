import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

class ImageCacheService {
  static final ImageCacheService _instance = ImageCacheService._internal();
  factory ImageCacheService() => _instance;
  ImageCacheService._internal();

  final Map<String, Uint8List> _memoryCache = {};
  final Map<String, Future<Uint8List?>> _inFlight = {};
  final int _maxMemoryCacheSize = 80;

  /// Synchronous memory-cache lookup for 0-frame instant rendering (no flash).
  Uint8List? getCachedSync(String url) => _memoryCache[url];

  /// Prefetch a batch of image URLs silently in the background into memory & disk.
  /// Caps concurrency at 3 so scrolling stays silky on midrange/low-end phones.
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

  /// Get cache directory for images
  Future<Directory> _getCacheDirectory() async {
    final directory = await getTemporaryDirectory();
    final cacheDir = Directory('${directory.path}/image_cache');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    return cacheDir;
  }

  /// Generate a unique filename from URL
  String _generateCacheKey(String url) {
    return md5.convert(utf8.encode(url)).toString();
  }

  /// Load image from cache or download (deduplicates concurrent requests)
  Future<Uint8List?> getImage(String url) async {
    // Check memory cache first
    if (_memoryCache.containsKey(url)) {
      return _memoryCache[url];
    }

    // Share in-flight fetch if another widget or preloader already started it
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
    // Check disk cache
    final cacheKey = _generateCacheKey(url);
    final cacheDir = await _getCacheDirectory();
    final file = File('${cacheDir.path}/$cacheKey');

    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      _addToMemoryCache(url, bytes);
      return bytes;
    }

    // Download and cache
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        await file.writeAsBytes(bytes);
        _addToMemoryCache(url, bytes);
        return bytes;
      }
    } catch (e) {
      // Silently fail for production
    }

    return null;
  }

  /// Add image to memory cache with LRU eviction
  void _addToMemoryCache(String url, Uint8List bytes) {
    if (_memoryCache.length >= _maxMemoryCacheSize) {
      _memoryCache.remove(_memoryCache.keys.first);
    }
    _memoryCache[url] = bytes;
  }

  /// Clear all cache
  Future<void> clearCache() async {
    _memoryCache.clear();
    final cacheDir = await _getCacheDirectory();
    if (await cacheDir.exists()) {
      await cacheDir.delete(recursive: true);
    }
  }

  /// Get cache size in bytes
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

/// Cached Image Widget
class CachedImage extends StatefulWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final BorderRadius? borderRadius;

  const CachedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.borderRadius,
  });

  @override
  State<CachedImage> createState() => _CachedImageState();
}

class _CachedImageState extends State<CachedImage> {
  final ImageCacheService _cacheService = ImageCacheService();
  Uint8List? _imageBytes;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    final sync = _cacheService.getCachedSync(widget.imageUrl);
    if (sync != null) {
      _imageBytes = sync;
      _isLoading = false;
    } else {
      _loadImage();
    }
  }

  @override
  void didUpdateWidget(covariant CachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      final sync = _cacheService.getCachedSync(widget.imageUrl);
      if (sync != null) {
        setState(() {
          _imageBytes = sync;
          _isLoading = false;
          _hasError = false;
        });
      } else {
        setState(() {
          _imageBytes = null;
          _isLoading = true;
          _hasError = false;
        });
        _loadImage();
      }
    }
  }

  Future<void> _loadImage() async {
    try {
      final bytes = await _cacheService.getImage(widget.imageUrl);
      if (mounted) {
        setState(() {
          _imageBytes = bytes;
          _isLoading = false;
          _hasError = bytes == null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget child;

    if (_isLoading) {
      child =
          widget.placeholder ??
          Container(
            width: widget.width,
            height: widget.height,
            color: Colors.black,
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white54),
                ),
              ),
            ),
          );
    } else if (_hasError || _imageBytes == null) {
      child =
          widget.errorWidget ??
          Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: widget.borderRadius,
            ),
            child: const Icon(
              Icons.event_rounded,
              color: Colors.white54,
              size: 28,
            ),
          );
    } else {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final int? targetW = (widget.width != null && widget.width!.isFinite)
          ? (widget.width! * dpr).round().clamp(32, 1280)
          : null;
      final int? targetH = (widget.height != null && widget.height!.isFinite)
          ? (widget.height! * dpr).round().clamp(32, 1280)
          : null;
      child = ColoredBox(
        color: Colors.black,
        child: Image.memory(
          _imageBytes!,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          cacheWidth: targetW,
          cacheHeight: targetW == null ? targetH : null,
          gaplessPlayback: true,
          filterQuality: FilterQuality.low,
        ),
      );
    }

    if (widget.borderRadius != null) {
      return ClipRRect(borderRadius: widget.borderRadius!, child: child);
    }

    return child;
  }
}
