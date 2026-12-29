import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:excelapp2025/core/services/image_cache_service.dart';
import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/theme_cubit.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:excelapp2025/features/event_detail/view/event_detail_screen.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/widgets/contact_sheet.dart';
import 'package:excelapp2025/features/home/widgets/reach_us_sheet.dart';
import 'package:excelapp2025/features/home/view/notifications/views/notifications_screen.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

const String _r2ReelsBase =
    'https://pub-ed8f175869804db79cd50af33db33965.r2.dev/reels';
const String _r2VideosBase =
    'https://pub-ed8f175869804db79cd50af33db33965.r2.dev/videos';

class _HighlightClip {
  final String category;
  final String group; // launch | night | merch | e25
  final String title;
  final String subtitle;
  final String image;
  final String? videoUrl;
  final bool is2025;

  const _HighlightClip({
    required this.category,
    required this.group,
    required this.title,
    required this.subtitle,
    required this.image,
    this.videoUrl,
    this.is2025 = false,
  });
}

const List<_HighlightClip> _rawHighlightClips = [
  // === #1 SUPER-BOOSTED HERO REEL (1798567001794.publer.com.mp4) ===
  _HighlightClip(
    category: 'Excel 2026  •  Featured',
    group: 'night',
    title: 'Inside Excel',
    subtitle: 'Featured Excel reel.',
    image: 'https://pub-ed8f175869804db79cd50af33db33965.r2.dev/posters/reel_dl_17.webp',
    videoUrl: '$_r2VideosBase/reel_dl_17.mp4',
  ),
  // === TOP PRIORITY: custom 10s 9:16 MP4 montage reels (streamed from R2) ===
  // Each uses a bundled local poster underneath for 0ms instant first frame!
  _HighlightClip(
    category: 'Excel 2026  •  Launch',
    group: 'launch',
    title: 'Logo Launch',
    subtitle: 'Excel 2026 Logo Launch montage.',
    image: 'assets/reels/launch_logo_reveal.webp',
    videoUrl: '$_r2VideosBase/reel_logo_launch_2026.mp4',
  ),
  _HighlightClip(
    category: 'Excel 2025  •  Throwback',
    group: 'e25',
    title: 'Stage Smoke',
    subtitle: 'High-energy stage performance from Excel.',
    image: 'https://pub-ed8f175869804db79cd50af33db33965.r2.dev/posters/reel_featured_stage.webp',
    videoUrl: '$_r2VideosBase/reel_featured_stage.mp4',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Teaser',
    group: 'night',
    title: 'Night Sparks',
    subtitle: 'Late-night builds & workshop sparks at MEC.',
    image: 'https://pub-ed8f175869804db79cd50af33db33965.r2.dev/posters/reel_featured_sparks.webp',
    videoUrl: '$_r2VideosBase/reel_featured_sparks.mp4',
  ),

  // === Bundled hero images (0ms instant fallback) ===
  _HighlightClip(
    category: 'Excel 2026  •  Launch',
    group: 'launch',
    title: 'Logo Reveal',
    subtitle:
        'Unveiling the Multiverse identity for the 26th edition of Excel.',
    image: 'assets/reels/launch_logo_reveal.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Launch',
    group: 'launch',
    title: 'Iris Opening',
    subtitle: 'The countdown curtain parts as Excel 2026 goes live at MEC.',
    image: 'assets/reels/launch_logo_iris.webp',
  ),

  // === Bundled 2025 standout flashback shots (tagged 2025) ===
  _HighlightClip(
    category: 'Proshow  •  Stage',
    group: 'e25',
    title: 'Street Academics',
    subtitle: 'Neon lights, roaring crowd, and electric hip-hop energy at MEC.',
    image: 'assets/reels/e25_proshow_neon.webp',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Proshow  •  Moments',
    group: 'e25',
    title: 'Into the Smoke',
    subtitle: 'Monochrome spotlight magic from the main stage musical gala.',
    image: 'assets/reels/e25_proshow_bw.webp',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Night  •  DJ War',
    group: 'e25',
    title: 'Green Light Crowd',
    subtitle: 'Non-stop drops and packed dance floors lighting up Day 2.',
    image: 'assets/reels/e25_djwar_crowd.webp',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Showcase  •  Auto Show',
    group: 'e25',
    title: 'Classic BMW Lineup',
    subtitle: 'Vintage icons and roaring engines on the MEC grounds.',
    image: 'assets/reels/e25_autoshow_bmw.webp',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Competition  •  Robotics',
    group: 'e25',
    title: 'RoboSoccer',
    subtitle: 'Custom bots battling for the final goal on the arena pitch.',
    image: 'assets/reels/e25_robosoccer.webp',
    is2025: true,
  ),

  // === Cloudflare R2 — Excel 2026 Logo Launch (no 2025 tag) ===
  _HighlightClip(
    category: 'Excel 2026  •  Launch',
    group: 'launch',
    title: 'Logo Launch Stage',
    subtitle: 'Guest moments under the Excel 2026 launch banner.',
    image: '$_r2ReelsBase/e26_guest_banner.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Performance',
    group: 'launch',
    title: 'Launch Formation',
    subtitle: 'High-energy choreography lighting up the reveal ceremony.',
    image: '$_r2ReelsBase/e26_dance_1.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Performance',
    group: 'launch',
    title: 'Finale Pose',
    subtitle: 'Closing bow at the Excel 2026 Logo Launch celebration.',
    image: '$_r2ReelsBase/e26_dance_2.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Launch',
    group: 'launch',
    title: 'Guest on the Mic',
    subtitle: 'Behind the curtain vibes as Excel 2026 kicks off.',
    image: '$_r2ReelsBase/e26_guest_mic.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Keynote',
    group: 'launch',
    title: 'Launch Address',
    subtitle: 'Setting the tone for the biggest edition of Excel yet.',
    image: '$_r2ReelsBase/e26_speaker.webp',
  ),

  // === Cloudflare R2 — Night Vibes (no 2025 tag) ===
  _HighlightClip(
    category: 'Campus  •  Night',
    group: 'night',
    title: 'Warm Fairy Lights',
    subtitle: 'Golden curtains of light and late-night campus melodies.',
    image: '$_r2ReelsBase/night_fairylights.webp',
  ),
  _HighlightClip(
    category: 'Campus  •  Night',
    group: 'night',
    title: 'Violet Stage',
    subtitle: 'After-hours vocals framed by purple wash and bokeh.',
    image: '$_r2ReelsBase/night_violet.webp',
  ),
  _HighlightClip(
    category: 'Campus  •  Night',
    group: 'night',
    title: 'Golden Bokeh',
    subtitle: 'Warm backlit silhouettes echoing across the amphitheatre.',
    image: '$_r2ReelsBase/night_golden_bokeh.webp',
  ),
  _HighlightClip(
    category: 'Campus  •  Night',
    group: 'night',
    title: 'Emerald Haze',
    subtitle: 'Rhythms cutting through green stage fog past midnight.',
    image: '$_r2ReelsBase/night_emerald.webp',
  ),
  _HighlightClip(
    category: 'Campus  •  Night',
    group: 'night',
    title: 'Blue & Gold',
    subtitle: 'Quiet cinematic pauses between back-to-back sets.',
    image: '$_r2ReelsBase/night_cinematic.webp',
  ),

  // === Cloudflare R2 — Excel 26 Merch (no 2025 tag) ===
  _HighlightClip(
    category: 'Excel 2026  •  Merch',
    group: 'merch',
    title: 'Official Merch Drop',
    subtitle: 'Bold back prints and front logos built for the fest.',
    image: '$_r2ReelsBase/merch_fence.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Merch',
    group: 'merch',
    title: 'Dusk Court Crew',
    subtitle: 'The crew wearing the 2026 drop on the basketball court.',
    image: '$_r2ReelsBase/merch_court_crew.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Merch',
    group: 'merch',
    title: 'Golden Hour Duo',
    subtitle: 'Relaxed fits shot right as the sun dipped over MEC.',
    image: '$_r2ReelsBase/merch_court_duo.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Merch',
    group: 'merch',
    title: 'Black & White Tees',
    subtitle: 'Clean dual-tone tees from the Excel 2026 lookbook.',
    image: '$_r2ReelsBase/merch_duo_wall.webp',
  ),

  // === Cloudflare R2 — Excel 2025 Flashback (tagged 2025) ===
  _HighlightClip(
    category: 'Proshow  •  Stage',
    group: 'e25',
    title: 'Opening Smoke',
    subtitle: 'Two-piece opener tearing up the haze-filled main stage.',
    image: '$_r2ReelsBase/e25_proshow_duo.webp',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Proshow  •  Stage',
    group: 'e25',
    title: 'Spotlight Point',
    subtitle: 'Hands in the air as the chorus echoed across campus.',
    image: '$_r2ReelsBase/e25_proshow_spotlight.webp',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Proshow  •  Vocals',
    group: 'e25',
    title: 'Golden Vocals',
    subtitle: 'Raw energy and warm backlight at the gala finale.',
    image: '$_r2ReelsBase/e25_proshow_glow.webp',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Proshow  •  Crowd',
    group: 'e25',
    title: 'Crowd Hype',
    subtitle: 'Peak energy from the front barricades on Day 3.',
    image: '$_r2ReelsBase/e25_proshow_hype.webp',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Proshow  •  Finale',
    group: 'e25',
    title: 'Full Crew Finale',
    subtitle: 'The entire lineup closing out Excel 2025 in style.',
    image: '$_r2ReelsBase/e25_proshow_crew.webp',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Competition  •  Robotics',
    group: 'e25',
    title: 'Bot Close-Up',
    subtitle: 'Hand-wired Arduino power built by student teams.',
    image: '$_r2ReelsBase/e25_robosoccer_close.webp',
    is2025: true,
  ),
  _HighlightClip(
    category: 'Campus  •  Day 1',
    group: 'e25',
    title: 'Masked Sketch',
    subtitle: 'Creative chaos and surprise rounds kicking off Day 1.',
    image: '$_r2ReelsBase/e25_day1_activity.webp',
    is2025: true,
  ),
  // === Additional R2 photos so EVERY item from all 3 zip packs is live! ===
  _HighlightClip(
    category: 'Excel 2026  •  Launch',
    group: 'launch',
    title: 'Guest Close-Up',
    subtitle: 'Moments from the Excel 2026 Logo Launch stage.',
    image: '$_r2ReelsBase/e26_guest_closeup.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Launch',
    group: 'launch',
    title: 'Crowd Hype',
    subtitle: 'Electric energy during the Excel 2026 reveal.',
    image: '$_r2ReelsBase/e26_crowd_hype.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Launch',
    group: 'launch',
    title: 'Backlit Crowd',
    subtitle: 'Silhouettes and stage glow at the launch.',
    image: '$_r2ReelsBase/e26_crowd_silhouette.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Launch',
    group: 'launch',
    title: 'Launch Standee',
    subtitle: 'Stage guests beside the Excel 2026 standee.',
    image: '$_r2ReelsBase/e26_stage_banner.webp',
  ),
  _HighlightClip(
    category: 'Campus  •  Night',
    group: 'night',
    title: 'Crimson Lights',
    subtitle: 'Red stage lights and midnight vocals.',
    image: '$_r2ReelsBase/night_red_vocal.webp',
  ),
  _HighlightClip(
    category: 'Campus  •  Night',
    group: 'night',
    title: 'Cyan Beams',
    subtitle: 'Band silhouette framed by cool cyan beams.',
    image: '$_r2ReelsBase/night_cyan_beams.webp',
  ),
  _HighlightClip(
    category: 'Campus  •  Candid',
    group: 'night',
    title: 'Warm Candid',
    subtitle: 'Genuine laughs backstage at MEC.',
    image: '$_r2ReelsBase/candid_laugh.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Merch',
    group: 'merch',
    title: 'White Tee Lookbook',
    subtitle: 'Clean Excel 2026 official white tee.',
    image: '$_r2ReelsBase/merch_white_tee.webp',
  ),
  _HighlightClip(
    category: 'Excel 2026  •  Merch',
    group: 'merch',
    title: 'Duo Close-Up',
    subtitle: 'Tight lookbook frame from the merch shoot.',
    image: '$_r2ReelsBase/merch_duo_closeup.webp',
  ),
  _HighlightClip(
    category: 'Proshow  •  Stage',
    group: 'e25',
    title: 'Mic Check',
    subtitle: 'Final soundcheck energy from Excel 2025.',
    image: '$_r2ReelsBase/e25_proshow_mic.webp',
    is2025: true,
  ),
];

/// Builds a fresh per-session Reels feed:
/// - First 2 reels are ALWAYS the bundled Excel 2026 Logo Launch hero shots (0ms).
/// - Remaining reels are shuffled inside category buckets and interleaved
///   round-robin so no two consecutive reels share the same shoot or year.
const Set<String> _boostedVideoSuffixes = {
  '/reel_dl_17.mp4',
  '/reel_featured_stage.mp4',
  '/reel_featured_sparks.mp4',
};

const String _watchedReelsPrefKey = 'excel_watched_reel_urls';

/// Persisted watched-first, cached-first, no-duplicate Reels ranking:
/// 1. Every video appears **EXACTLY ONCE** per session.
/// 2. **Cached videos on disk** come first when available (so the card & first
///    reel start instantly with zero buffering).
/// 3. Within each tier, **unwatched videos ALWAYS come before watched videos**,
///    and boosted videos land randomly in the first 8 slots.
/// 4. When all videos have been watched, the watched set resets cleanly.
List<_HighlightClip> _buildBoostedVideoShuffle(
  List<_HighlightClip> videos, {
  Set<String> watchedUrls = const {},
  Set<String> cachedUrls = const {},
}) {
  final rng = math.Random();
  List<_HighlightClip> rankPool(List<_HighlightClip> pool) {
    final normal = <_HighlightClip>[];
    final boosted = <_HighlightClip>[];
    for (final v in pool) {
      final isBoosted = _boostedVideoSuffixes.any(
        (suffix) => v.videoUrl?.endsWith(suffix) ?? false,
      );
      if (isBoosted) {
        boosted.add(v);
      } else {
        normal.add(v);
      }
    }
    normal.shuffle(rng);
    boosted.shuffle(rng);
    final out = List<_HighlightClip>.from(normal);
    for (final b in boosted) {
      final maxPos = math.min(8, out.length);
      final pos = maxPos == 0 ? 0 : rng.nextInt(maxPos + 1);
      out.insert(pos, b);
    }
    return out;
  }

  final cachedUnwatched = <_HighlightClip>[];
  final uncachedUnwatched = <_HighlightClip>[];
  final cachedWatched = <_HighlightClip>[];
  final uncachedWatched = <_HighlightClip>[];

  for (final v in videos) {
    final url = v.videoUrl;
    final isWatched = url != null && watchedUrls.contains(url);
    final isCached = url != null && cachedUrls.contains(url);
    if (!isWatched) {
      if (isCached) {
        cachedUnwatched.add(v);
      } else {
        uncachedUnwatched.add(v);
      }
    } else {
      if (isCached) {
        cachedWatched.add(v);
      } else {
        uncachedWatched.add(v);
      }
    }
  }

  if (cachedUnwatched.isEmpty && uncachedUnwatched.isEmpty) {
    return [
      ...rankPool(cachedWatched),
      ...rankPool(uncachedWatched),
    ];
  }
  return [
    ...rankPool(cachedUnwatched),
    ...rankPool(uncachedUnwatched),
    ...rankPool(cachedWatched),
    ...rankPool(uncachedWatched),
  ];
}

List<_HighlightClip> _buildShuffledReelsFeed() {
  final videos = _rawHighlightClips.where((c) => c.videoUrl != null).toList();
  return _buildBoostedVideoShuffle(videos);
}

const String _r2ManifestUrl =
    'https://pub-ed8f175869804db79cd50af33db33965.r2.dev/manifest.json';

List<_HighlightClip> _highlightClips = _buildShuffledReelsFeed();

/// Renders a local bundled asset (`assets/...`) at 0ms OR a remote R2 WebP
/// cached permanently on-device via `CachedImage`.
class _ReelMediaImage extends StatelessWidget {
  final String source;
  final double? width;
  final double? height;
  final int cacheWidth;

  const _ReelMediaImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.cacheWidth = 960,
  });

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('http')) {
      return CachedImage(
        imageUrl: source,
        width: width,
        height: height,
        fit: BoxFit.cover,
        borderRadius: BorderRadius.zero,
      );
    }
    return Image.asset(
      source,
      fit: BoxFit.cover,
      width: width,
      height: height,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
    );
  }
}

/// Subtle frosted pill tag shown on flashback (`2025`) or `logo-launch` reels.
class _ReelBadgeTag extends StatelessWidget {
  final String label;

  const _ReelBadgeTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.56),
        borderRadius: ExcelRadius.pill,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.34),
          width: 0.9,
        ),
      ),
      child: Text(
        label,
        style: ExcelTypography.labelSm(color: Colors.white).copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Full, unclipped transparent Excel 2026 emblem extracted from
/// `excel_2026_lockup.png` (emblem rows 80..365 of 521; text starts at 386).
/// Crossfades smoothly to the crisp white monochrome mark when [whiteBlend] > 0.
class _Excel2026Mark extends StatelessWidget {
  final double size;
  final double whiteBlend;

  const _Excel2026Mark({
    required this.size,
    this.whiteBlend = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    const double sourceWidth = 479;
    const double sourceHeight = 521;
    const double cropTopFraction = 72 / sourceHeight;
    const double cropHeightFraction = (376 - 72) / sourceHeight;

    final double fullImageHeight = size / cropHeightFraction;
    final double fullImageWidth = fullImageHeight * (sourceWidth / sourceHeight);

    final colorMark = SizedBox(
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

    if (whiteBlend <= 0.01) return colorMark;

    // Smoothly tint the EXACT same emblem silhouette to monochrome white
    // (preserves alpha, zero image swap or alignment jump!).
    final t = whiteBlend.clamp(0.0, 1.0);
    final m = 1.0 - t;
    final b = 255.0 * t;

    return ColorFiltered(
      colorFilter: ColorFilter.matrix([
        m, 0, 0, 0, b,
        0, m, 0, 0, b,
        0, 0, m, 0, b,
        0, 0, 0, 1, 0,
      ]),
      child: colorMark,
    );
  }
}

/// Unified single-page Home + Reels experience:
/// - Scroll position `0.0`: Centered Excel 2026 logo + thin tall `EXCEL 2026`
///   + tagline + framed Highlight Reel card (left/right/bottom padding above nav).
/// - Scrolling UP smoothly expands the first clip into full-screen Reels and
///   hides the floating nav bar.
/// - Continuing to scroll snaps cleanly through the remaining Reels clips.
/// - Scrolling back DOWN naturally reveals the Home hero and nav bar again!
class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final PageController _pageController = PageController();
  late final AnimationController _entranceController;
  double _pageOffset = 0.0; // 0.0 = Centered Hero, 1.0 = Card View, 2.0 = Reel 0 fullscreen, 3.0+ = Reels...
  int _dragAnchorPage = 0;
  double _lastNavScrollPage = 0.0;
  bool _isLoopingHome = false;
  bool _lastNavVisible = true;
  bool _lastReelsMode = false;
  bool _isHomeTabActive = true;
  int _previewIndex = 0;
  Timer? _cycleTimer;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..forward();
    _pageController.addListener(_onPageScroll);
    _prefetchUpcoming(0);
    unawaited(_fetchRemoteReelsManifest());
    _cycleTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _pageOffset > 1.1) return;
      final next = (_previewIndex + 1) % _highlightClips.length;
      setState(() => _previewIndex = next);
      _prefetchUpcoming(next);
    });
  }

  Future<void> _fetchRemoteReelsManifest() async {
    try {
      final res = await http
          .get(Uri.parse(_r2ManifestUrl))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return;
      final decoded = jsonDecode(res.body);
      final items = (decoded is Map ? decoded['items'] : null) as List?;
      if (items == null || items.isEmpty) return;

      final seenKeys = <String>{};
      final remoteVideos = <_HighlightClip>[];
      final remotePhotos = <_HighlightClip>[];
      for (final raw in items) {
        if (raw is! Map) continue;
        final image = raw['image']?.toString().trim() ?? '';
        if (image.isEmpty) continue;
        final videoUrl = raw['videoUrl']?.toString().trim();
        final group = raw['group']?.toString().trim() ?? 'night';
        final is2025 = raw['is2025'] == true;
        final key = (videoUrl != null && videoUrl.isNotEmpty)
            ? 'v:$videoUrl'
            : 'i:$image';
        if (!seenKeys.add(key)) continue;
        final clip = _HighlightClip(
          category: group == 'launch'
              ? 'Excel 2026  •  Launch'
              : (is2025 ? 'Excel 2025' : 'Excel 2026'),
          group: group,
          title: '',
          subtitle: '',
          image: image,
          videoUrl: (videoUrl != null && videoUrl.isNotEmpty) ? videoUrl : null,
          is2025: is2025,
        );
        if (clip.videoUrl != null) {
          remoteVideos.add(clip);
        } else {
          remotePhotos.add(clip);
        }
      }

      if (remoteVideos.isEmpty && remotePhotos.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      final watched = (prefs.getStringList(_watchedReelsPrefKey) ?? const [])
          .toSet();
      final cachedUrls = await _ReelVideoPreloader.instance.cachedUrlsFor(
        remoteVideos.map((v) => v.videoUrl).whereType<String>(),
      );
      final merged = _buildBoostedVideoShuffle(
        remoteVideos,
        watchedUrls: watched,
        cachedUrls: cachedUrls,
      );
      if (merged.isEmpty) return;
      if (!mounted) return;
      setState(() => _highlightClips = merged);
      _lastPrefetchIndex = -1;
      _prefetchUpcoming(0);
      _syncActiveReelForPage(_pageOffset);
    } catch (_) {
      // Offline / error: seamlessly keep bundled + fallback catalog.
    }
  }

  Future<void> _markReelWatched(String url) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_watchedReelsPrefKey) ?? <String>[];
      if (list.contains(url)) return;
      final updated = [...list, url];
      // Once every video has been watched, reset so the next cycle is fresh!
      final totalVideos =
          _highlightClips.where((c) => c.videoUrl != null).length;
      if (totalVideos > 0 && updated.length >= totalVideos) {
        await prefs.remove(_watchedReelsPrefKey);
      } else {
        await prefs.setStringList(_watchedReelsPrefKey, updated);
      }
    } catch (_) {}
  }

  int _lastPrefetchIndex = -1;

  void _prefetchUpcoming(int centerReelIndex) {
    if (centerReelIndex == _lastPrefetchIndex) return;
    _lastPrefetchIndex = centerReelIndex;
    final urls = <String>[];
    for (var offset = 0; offset < 6; offset++) {
      final clip =
          _highlightClips[(centerReelIndex + offset) % _highlightClips.length];
      if (clip.image.startsWith('http')) {
        urls.add(clip.image);
      }
    }
    if (urls.isNotEmpty) {
      unawaited(ImageCacheService().preloadUrls(urls));
    }
    // Mark current reel as watched so future sessions prioritize unseen reels!
    final currentUrl =
        _highlightClips[centerReelIndex % _highlightClips.length].videoUrl;
    if (currentUrl != null && currentUrl.isNotEmpty) {
      unawaited(_markReelWatched(currentUrl));
    }
    // Pre-initialize only current + next 1 VideoPlayerController so Android
    // keeps decoding smooth without overloading memory/bandwidth.
    for (var offset = 0; offset < 2; offset++) {
      final clip =
          _highlightClips[(centerReelIndex + offset) % _highlightClips.length];
      final url = clip.videoUrl;
      if (url != null) {
        unawaited(_ReelVideoPreloader.instance.preload(url));
      }
    }
  }

  void _syncActiveReelForPage(double page) {
    if (!_isHomeTabActive) {
      _ReelVideoPreloader.instance.setActiveUrl(null);
      return;
    }
    if (page >= 1.55 && _highlightClips.isNotEmpty) {
      final reelOffset = (page.round() - 2).clamp(0, 100000);
      final activeClip =
          _highlightClips[(_previewIndex + reelOffset) % _highlightClips.length];
      _ReelVideoPreloader.instance.setActiveUrl(activeClip.videoUrl);
    } else {
      _ReelVideoPreloader.instance.setActiveUrl(null);
    }
  }

  void _onPageScroll() {
    final page = _pageController.page ?? 0.0;
    if ((page - _pageOffset).abs() > 0.002) {
      setState(() => _pageOffset = page);
    }

    // Intelligent nav bar:
    // - Always visible on Home Hero (0) and Card View (1).
    // - Inside Reels (page >= 1.22): swiping UP hides it, swiping DOWN shows it!
    bool? shouldShowNav;
    if (page < 1.22) {
      shouldShowNav = true;
      _lastNavScrollPage = page;
    } else {
      final delta = page - _lastNavScrollPage;
      if (delta > 0.025) {
        shouldShowNav = false;
        _lastNavScrollPage = page;
      } else if (delta < -0.025) {
        shouldShowNav = true;
        _lastNavScrollPage = page;
      }
    }

    if (shouldShowNav != null && shouldShowNav != _lastNavVisible) {
      _lastNavVisible = shouldShowNav;
      context.read<IndexCubit>().setNavBarVisible(shouldShowNav);
    }

    // Switch 4-tab nav dock to monochrome ONLY when crossing the threshold
    // (avoids emitting a global Cubit update on every single scroll pixel!).
    final inReels = page >= 1.25;
    if (inReels != _lastReelsMode) {
      _lastReelsMode = inReels;
      context.read<IndexCubit>().setReelsMode(inReels);
    }

    // Enforce single active audio owner across ALL reels (zero overlap!).
    _syncActiveReelForPage(page);
  }

  bool _onReelScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      final vp = notification.metrics.viewportDimension;
      if (vp > 0) {
        _dragAnchorPage = (notification.metrics.pixels / vp).round();
      }
    }
    // Looping past the last Reel smoothly returns straight to the Home screen (page 0).
    if (!_isLoopingHome &&
        notification is ScrollUpdateNotification &&
        notification.metrics.pixels > notification.metrics.maxScrollExtent + 56) {
      _isLoopingHome = true;
      _lastNavVisible = true;
      context.read<IndexCubit>().setNavBarVisible(true);
      _pageController
          .animateToPage(
            0,
            duration: const Duration(milliseconds: 580),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
        _isLoopingHome = false;
        _lastNavScrollPage = 0.0;
      });
    }
    return false;
  }

  @override
  void dispose() {
    _cycleTimer?.cancel();
    _entranceController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _openSheet(Widget Function(BuildContext) builder) {
    showModalBottomSheet<dynamic>(
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.16),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
      ),
      constraints: BoxConstraints(
        minWidth: MediaQuery.of(context).size.width,
      ),
      context: context,
      builder: (sheetCtx) => PredictiveBackWrapper(
        style: PredictiveBackStyle.sheet,
        onBack: () => Navigator.of(sheetCtx).pop(),
        child: Wrap(children: [builder(sheetCtx)]),
      ),
      isDismissible: true,
    ).then((_) {
      if (mounted) context.read<IndexCubit>().updateIndex(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final surfaces = context.excelSurfaces;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final screenW = MediaQuery.sizeOf(context).width;
    final screenH = MediaQuery.sizeOf(context).height;

    // 3-stop choreography driven directly by `PageView` (`_pageOffset`):
    // - Page 0.0 (Landing Hero): Centered logo + thin tall EXCEL 2026 + tagline,
    //   generous breathing space, and a tiny Reel card peeking at the bottom.
    // - Page 1.0 (Card View): Hero moves UP, EXCEL 2026 thickens slightly, and the
    //   Reel card rises to its full framed card size (nav bar still visible).
    // - Page 2.0 (Fullscreen Reel 0): Auto-snaps to docked top-left header + full
    //   screen Reel with nav bar hidden. Pages 3+ snap cleanly through remaining clips.
    final moveUp = Curves.easeOutCubic.transform(_pageOffset.clamp(0.0, 1.0));
    final dock = Curves.easeInOutCubic.transform((_pageOffset - 1.0).clamp(0.0, 1.0));

    // Shared responsive hero dimensions so hero & card stay locked in exact lockstep
    final expandedLogoSize = (screenW * 0.36).clamp(132.0, 168.0);
    final expandedTitleSize = (screenW * 0.165).clamp(58.0, 74.0);
    final taglineSize = (screenW * 0.033).clamp(12.0, 15.0);
    final heroBlockHeight =
        expandedLogoSize + 10 + expandedTitleSize + 8 + (taglineSize * 1.35);
    // True visual height on Page 0 accounts for the taller `scaleY: 1.24` title
    final page0HeroHeight =
        expandedLogoSize + 10 + (expandedTitleSize * 1.24) + 10 + (taglineSize * 1.35);

    // Page 0: center the logo + title + tagline EXACTLY in the available space
    // between the bottom of the Stories row and the top of the Reel card peek.
    final storiesBottom = topPad + 64 + 88;
    final cardRestTop = screenH - bottomPad - 216.0;
    final availableSpace = cardRestTop - storiesBottom;
    final centerLogoTop =
        (storiesBottom + (availableSpace - page0HeroHeight) / 2)
            .clamp(storiesBottom + 8.0, cardRestTop - page0HeroHeight - 16.0);
    // Page 1: top resting position right beneath the 3 action buttons
    final topRestLogoTop = topPad + 54;

    // Full framed card below the raised hero at Page 1
    final cardTopAtTopRest = topRestLogoTop + heroBlockHeight + 28.0;
    final cardTop = _pageOffset <= 1.0
        ? lerpDouble(cardRestTop, cardTopAtTopRest, moveUp)!
        : lerpDouble(cardTopAtTopRest, 0.0, dock)!;

    return MultiBlocListener(
      listeners: [
        BlocListener<IndexCubit, IndexState>(
          listenWhen: (prev, curr) => prev.navBarIndex != curr.navBarIndex,
          listener: (context, state) {
            final active = state.navBarIndex == 0;
            if (_isHomeTabActive != active) {
              setState(() => _isHomeTabActive = active);
            }
            if (!active) {
              _ReelVideoPreloader.instance.setActiveUrl(null);
            } else {
              _syncActiveReelForPage(_pageOffset);
            }
          },
        ),
        BlocListener<IndexCubit, IndexState>(
          listenWhen: (prev, curr) => prev.homeResetTick != curr.homeResetTick,
          listener: (context, _) {
            if (!_pageController.hasClients) return;
            _lastNavVisible = true;
            _lastNavScrollPage = 0.0;
            _pageController.animateToPage(
              0,
              duration: const Duration(milliseconds: 420),
              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
            );
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Unified vertical PageView with 3 clear snap stops:
            // index 0 = Landing Hero, index 1 = Card View, index 2..N+1 = Reels clips.
            // Scrolling past the last Reel smoothly loops back to Home (index 0).
            NotificationListener<ScrollNotification>(
              onNotification: _onReelScrollNotification,
              child: PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                allowImplicitScrolling: false,
                // CRITICAL: `pageSnapping: false` prevents Flutter's `PageView` from
                // wrapping our physics inside the default `_kPagePhysics` (365 px/s)!
                pageSnapping: false,
                physics: _SnappyPagePhysics(
                  getAnchorPage: () => _dragAnchorPage,
                  parent: const ClampingScrollPhysics(),
                ),
                onPageChanged: (index) {
                  if (index >= 2) {
                    final currentReel =
                        ((index - 2) + _previewIndex) % _highlightClips.length;
                    _prefetchUpcoming(currentReel);
                    _syncActiveReelForPage(index.toDouble());
                  } else {
                    _syncActiveReelForPage(index.toDouble());
                  }
                },
                // Infinite Reels scrolling: wraps seamlessly across all 38 items forever!
                itemCount: null,
                itemBuilder: (context, index) {
                  // Pages 0, 1, and 2 are all driven by the ONE unified Reel 0 widget
                  // below (peek -> expanded card -> fullscreen video -> scrolls out top),
                  // so pages 3+ are Reels 1, 2, 3... with ZERO handoff or double layer!
                  if (index < 3) {
                    return const ColoredBox(color: Colors.transparent);
                  }
                  final clipOffset = index - 2;
                  final clip = _highlightClips[
                      (_previewIndex + clipOffset) % _highlightClips.length];
                  return _FullscreenReelSlide(
                    clip: clip,
                    bottomPadding: bottomPad,
                    showSwipeCueAfter5s: clipOffset < 3,
                  );
                },
              ),
            ),

            // THE SINGLE UNIFIED REEL 0 WIDGET (zero handoff, zero duplicate layer!):
            // - Page 0: rounded peeking card at bottom (silent poster + Play badge)
            // - Page 1: expands cleanly into full framed card (same widget!)
            // - Page 2: fills 100% fullscreen & plays live video + audio!
            // - Page 2 -> 3: scrolls smoothly off the top in exact lockstep with Reel 1!
            if (_pageOffset < 3.0)
              AnimatedBuilder(
                animation: _entranceController,
                builder: (context, child) {
                  final cardIn = Curves.easeOutCubic.transform(
                    ((_entranceController.value - 0.56) / 0.44).clamp(0.0, 1.0),
                  );
                  final scrollPast =
                      _pageOffset > 2.0 ? -(_pageOffset - 2.0) * screenH : 0.0;
                  final radius = lerpDouble(ExcelRadius.xl, 0.0, dock)!;
                  return Positioned(
                    left: lerpDouble(ExcelSpacing.pageMargin, 0.0, dock)!,
                    right: lerpDouble(ExcelSpacing.pageMargin, 0.0, dock)!,
                    top: cardTop + (1.0 - cardIn) * 48.0 + scrollPast,
                    bottom: lerpDouble(bottomPad + 98.0, 0.0, dock)! - scrollPast,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(radius),
                      child: cardIn >= 0.999
                          ? child!
                          : Opacity(opacity: cardIn, child: child),
                    ),
                  );
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    IgnorePointer(
                      ignoring: _pageOffset < 1.55,
                      child: _FullscreenReelSlide(
                        key: const ValueKey('unified-reel-0'),
                        clip: _highlightClips[_previewIndex],
                        bottomPadding: bottomPad,
                        showSwipeCueAfter5s: _pageOffset >= 1.85,
                        // Plays live (muted) in Card View AND with audio in Fullscreen!
                        isPlaying: _isHomeTabActive && _pageOffset < 2.95,
                        audioEnabled: _isHomeTabActive && _pageOffset >= 1.55,
                        showChrome: _pageOffset >= 1.45,
                        externalScrollController: _pageController,
                      ),
                    ),
                    // Subtle Play badge ONLY in peeking / card states; tap opens fullscreen.
                    if (_pageOffset < 1.55)
                      Positioned(
                        right: ExcelSpacing.md + 4,
                        bottom: ExcelSpacing.md + 4,
                        child: Opacity(
                          opacity: (1.0 - (dock / 0.55)).clamp(0.0, 1.0),
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              _pageController.animateToPage(
                                2,
                                duration: const Duration(milliseconds: 360),
                                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: ExcelRadius.pill,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Color(0xFF1C1B22),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Play',
                                    style: ExcelTypography.labelMd(
                                      color: const Color(0xFF1C1B22),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

            // Persistent 3-stop morphing header (painted ON TOP of both the expanding
            // card AND fullscreen Reels so the transition is always crisp and visible):
            // - Page 0: centered logo + ultra-light condensed EXCEL 2026 + tagline.
            // - Page 1: raised to top resting spot + thick rounded tight EXCEL 2026.
            // - Page 2+: compact docked white top-left header across all Reels!
            AnimatedBuilder(
              animation: _entranceController,
              builder: (context, _) => _HomeHeroOverlay(
                entrance: _entranceController.value,
                moveUp: moveUp,
                dock: dock,
                topPadding: topPad,
                centerLogoTop: centerLogoTop,
                topRestLogoTop: topRestLogoTop,
                expandedLogoSize: expandedLogoSize,
                expandedTitleSize: expandedTitleSize,
                taglineSize: taglineSize,
                onReachUs: () => _openSheet(reachUsModal),
                onContact: () => _openSheet(contactUsModal),
                onNotifications: () {
                  showModalBottomSheet<dynamic>(
                    isScrollControlled: true,
                    useRootNavigator: true,
                    backgroundColor: Colors.transparent,
                    barrierColor: Colors.black.withValues(alpha: 0.16),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(32),
                        topRight: Radius.circular(32),
                      ),
                    ),
                    context: context,
                    builder: (sheetCtx) => PredictiveBackWrapper(
                      style: PredictiveBackStyle.sheet,
                      onBack: () => Navigator.of(sheetCtx).pop(),
                      child: notificationsModal(sheetCtx),
                    ),
                    isDismissible: true,
                  ).then((_) {
                    if (mounted) context.read<IndexCubit>().updateIndex(0);
                  });
                },
              ),
            ),

            // Instagram-story-style Upcoming Events row at the top of the centered-logo
            // Home view, fading out & drifting up as you scroll up!
            // Uses real registered events when loaded; in debug mode falls back to
            // realistic sample events matching EventModel for visual testing.
            if (moveUp < 0.48)
              AnimatedBuilder(
                animation: _entranceController,
                builder: (context, child) {
                  final storyIn = Curves.easeOutCubic.transform(
                    ((_entranceController.value - 0.42) / 0.38).clamp(0.0, 1.0),
                  );
                  return Positioned(
                    left: 0,
                    right: 0,
                    top: topPad + 64 - moveUp * 24.0 + (1.0 - storyIn) * 16.0,
                    child: Opacity(
                      opacity: storyIn,
                      child: child,
                    ),
                  );
                },
                child: BlocBuilder<ProfileBloc, ProfileState>(
                  builder: (context, profileState) {
                    final List<EventModel> events;
                    final Set<int> starredIds;
                    if (profileState is ProfileLoaded &&
                        profileState.profileModel.registeredEvents.isNotEmpty) {
                      events = List<EventModel>.from(
                        profileState.profileModel.registeredEvents,
                      );
                      starredIds = events.map((e) => e.id).toSet();
                    } else if (kDebugMode) {
                      events = debugPreviewUpcomingEvents();
                      starredIds = {102, 106};
                    } else {
                      return const SizedBox.shrink();
                    }
                    final now = DateTime.now();
                    events.sort((a, b) {
                      final aDone = a.datetime.difference(now).inMinutes < -180;
                      final bDone = b.datetime.difference(now).inMinutes < -180;
                      if (aDone != bDone) return aDone ? 1 : -1;
                      return a.datetime.compareTo(b.datetime);
                    });
                    final fade = (1.0 - moveUp / 0.45).clamp(0.0, 1.0);
                    return Opacity(
                      opacity: fade,
                      child: _UpcomingStoriesRow(
                        events: events,
                        starredIds: starredIds,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MorphingHomeReelCardBody extends StatelessWidget {
  final _HighlightClip clip;
  final double t;
  final double cardFull;
  final double topPad;
  final double bottomPad;
  final double screenW;
  final double screenH;
  final Color shadowColor;
  final VoidCallback onTap;

  const _MorphingHomeReelCardBody({
    required this.clip,
    required this.t,
    required this.cardFull,
    required this.topPad,
    required this.bottomPad,
    required this.screenW,
    required this.screenH,
    required this.shadowColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = lerpDouble(ExcelRadius.xl, 0.0, t)!;

    return Stack(
      fit: StackFit.expand,
      children: [
        // CRITICAL: The entire visual card (shadow, clip, photo, scrim, category pill,
        // title, subtitle, Swipe up pill) is wrapped in IgnorePointer so vertical drags
        // anywhere on the card ALWAYS pass straight through to the PageView underneath!
        IgnorePointer(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: t < 0.95
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10 * (1 - t)),
                        blurRadius: 18 * (1 - t),
                        offset: Offset(0, 6 * (1 - t)),
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 550),
                    child: _ReelMediaImage(
                      key: ValueKey(clip.image),
                      source: clip.image,
                      width: screenW,
                      height: screenH,
                      cacheWidth: 960,
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xEC0E0D14),
                          Color(0xBF0E0D14),
                          Color(0x4D0E0D14),
                          Colors.transparent,
                          Color(0xCC0E0D14),
                        ],
                        stops: [0.0, 0.28, 0.48, 0.68, 1.0],
                      ),
                    ),
                  ),
                  // Top event pill + title + 2-line description.
                  // Title & description stay hidden on the tiny Page 0 peek (so nothing overlaps!)
                  // and fade in cleanly as the card rises to full size on Page 1, then fade out
                  // before the bottom Reel caption takes over on Page 2.
                  if (t < 0.55)
                    Positioned(
                      left: ExcelSpacing.md + 4,
                      right: ExcelSpacing.md + 4,
                      top: ExcelSpacing.md + 4,
                      child: Opacity(
                        opacity: (1.0 - (t / 0.48)).clamp(0.0, 1.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.68),
                                borderRadius: ExcelRadius.pill,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.24),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                clip.category,
                                style: ExcelTypography.labelSm(
                                  color: Colors.white,
                                ).copyWith(fontSize: 11),
                              ),
                            ),
                            if (cardFull > 0.35 && !clip.is2025) ...[
                              const SizedBox(height: 10),
                              Opacity(
                                opacity: ((cardFull - 0.35) / 0.50).clamp(0.0, 1.0),
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 280),
                                  child: Align(
                                    key: ValueKey('badge-${clip.image}'),
                                    alignment: Alignment.centerLeft,
                                    child: _ReelBadgeTag(
                                      label: clip.group == 'launch'
                                          ? 'logo-launch'
                                          : '2026',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  // Bottom Reel caption (matches `_FullscreenReelSlide` pixel-for-pixel so
                  // the handoff at page 2.0 has ZERO jump from top to bottom!)
                  if (t > 0.40)
                    Positioned(
                      left: ExcelSpacing.lg,
                      right: ExcelSpacing.md,
                      bottom: bottomPad + ExcelSpacing.xl + 12,
                      child: Opacity(
                        opacity: ((t - 0.40) / 0.50).clamp(0.0, 1.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: !clip.is2025
                                  ? Align(
                                      alignment: Alignment.bottomLeft,
                                      child: _ReelBadgeTag(
                                        label: clip.group == 'launch'
                                            ? 'logo-launch'
                                            : '2026',
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            const SizedBox(width: ExcelSpacing.md),
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black.withValues(alpha: 0.62),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.24),
                                  width: 0.8,
                                ),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.favorite_border_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // Bottom swipe-up hint pill
                  if (t < 0.85)
                    Positioned(
                      left: ExcelSpacing.md + 4,
                      bottom: ExcelSpacing.md + 4,
                      child: Opacity(
                        opacity: (1.0 - t / 0.85).clamp(0.0, 1.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.68),
                            borderRadius: ExcelRadius.pill,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.keyboard_arrow_up_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Swipe up',
                                style: ExcelTypography.labelSm(
                                  color: Colors.white,
                                ).copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        // ONLY the bottom-right `Play` pill accepts taps; everything else passes straight through!
        if (t < 0.85)
          Positioned(
            right: ExcelSpacing.md + 4,
            bottom: ExcelSpacing.md + 4,
            child: Opacity(
              opacity: (1.0 - t / 0.85).clamp(0.0, 1.0),
              child: GestureDetector(
                onTap: onTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: ExcelRadius.pill,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: Color(0xFF1C1B22),
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Play',
                        style: ExcelTypography.labelMd(
                          color: const Color(0xFF1C1B22),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HomeHeroOverlay extends StatelessWidget {
  final double entrance;
  final double moveUp;
  final double dock;
  final double topPadding;
  final double centerLogoTop;
  final double topRestLogoTop;
  final double expandedLogoSize;
  final double expandedTitleSize;
  final double taglineSize;
  final VoidCallback onReachUs;
  final VoidCallback onContact;
  final VoidCallback onNotifications;

  const _HomeHeroOverlay({
    this.entrance = 1.0,
    required this.moveUp,
    required this.dock,
    required this.topPadding,
    required this.centerLogoTop,
    required this.topRestLogoTop,
    required this.expandedLogoSize,
    required this.expandedTitleSize,
    required this.taglineSize,
    required this.onReachUs,
    required this.onContact,
    required this.onNotifications,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    final screenW = MediaQuery.sizeOf(context).width;

    // Slow calm 2.8s staggered entrance (blur -> crisp unblur + fade in):
    final logoIn = Curves.easeOutCubic.transform((entrance / 0.50).clamp(0.0, 1.0));
    final titleIn = Curves.easeOutCubic.transform(((entrance - 0.18) / 0.50).clamp(0.0, 1.0));
    final actionsIn = Curves.easeOutCubic.transform(((entrance - 0.26) / 0.40).clamp(0.0, 1.0));
    final logoBlur = (1.0 - logoIn) * 16.0;
    final titleBlur = (1.0 - titleIn) * 14.0;

    // Midline of the 40x40 right-side action buttons
    final barCenterY = topPadding + 10 + 20;

    // Phase 1 (`moveUp`): Logo + title + tagline move straight UP while staying
    // centered and full size.
    // Phase 2 (`dock`): Only AFTER reaching `topRestLogoTop` do they shrink,
    // morph font axes, glide to top-left, and turn crisp white over Reels.
    final logoSize = lerpDouble(expandedLogoSize, 32, dock)!;
    final logoLeft =
        lerpDouble((screenW - logoSize) / 2, ExcelSpacing.pageMargin, dock)!;
    final logoTop = dock <= 0.0
        ? lerpDouble(centerLogoTop, topRestLogoTop, moveUp)!
        : lerpDouble(topRestLogoTop, barCenterY - 16, dock)!;

    // Dramatic 5-axis variable-font morph (Google Sans Flex):
    // - Page 0: Tall, razor-thin, upright editorial (`wght: 200, wdth: 48, ROND: 0, slnt: 0, opsz: 144`).
    // - Page 1: VERY chunky, wide, rounded, kinetic forward slant (`wght: 950, wdth: 126, ROND: 100, slnt: -8.5, opsz: 18`).
    // - Page 2: Crisp ultra-bold slightly slanted docked header (`wght: 960, wdth: 112, ROND: 100, slnt: -5.0, opsz: 22`).
    final titleFontSize = lerpDouble(expandedTitleSize, 22, dock)!;
    final titleWght = dock <= 0.0
        ? lerpDouble(200, 950, moveUp)!
        : lerpDouble(950, 960, dock)!;
    final titleWdth = dock <= 0.0
        ? lerpDouble(48, 126, moveUp)!
        : lerpDouble(126, 112, dock)!;
    final titleScaleY = dock <= 0.0
        ? lerpDouble(1.24, 1.0, moveUp)!
        : 1.0;
    final titleRond = dock <= 0.0
        ? lerpDouble(0, 100, moveUp)!
        : 100.0;
    final titleSlnt = dock <= 0.0
        ? lerpDouble(0.0, -8.5, moveUp)!
        : lerpDouble(-8.5, -5.0, dock)!;
    final titleOpsz = dock <= 0.0
        ? lerpDouble(144.0, 18.0, moveUp)!
        : lerpDouble(18.0, 22.0, dock)!;
    final titleLetterSpacing = dock <= 0.0
        ? lerpDouble(3.6, -2.0, moveUp)!
        : lerpDouble(-2.0, -1.4, dock)!;

    final colorBlend = (dock / 0.55).clamp(0.0, 1.0);
    final titleColor = Color.lerp(
      scheme.onSurface,
      Colors.white,
      colorBlend,
    )!;
    final actionSurface = Color.lerp(
      surfaces.glassNavBackground,
      Colors.black.withValues(alpha: 0.56),
      colorBlend,
    )!;
    final actionBorder = Color.lerp(
      surfaces.glassNavBorder,
      Colors.white.withValues(alpha: 0.22),
      colorBlend,
    )!;
    final actionIconColor = Color.lerp(
      scheme.onSurface,
      Colors.white,
      colorBlend,
    )!;

    final titleStyle = ExcelTypography.flex(
      fontSize: titleFontSize,
      wght: titleWght,
      wdth: titleWdth,
      rond: titleRond,
      slnt: titleSlnt,
      opsz: titleOpsz,
      height: 1.0,
      letterSpacing: titleLetterSpacing,
      color: titleColor,
    );

    final unDockedTitleTop = logoTop + expandedLogoSize + 10;
    // Align exact vertical midline of `EXCEL 2026` with the 32px logo / 40px action row
    final titleTop = dock <= 0.0
        ? unDockedTitleTop
        : lerpDouble(
            topRestLogoTop + expandedLogoSize + 10,
            barCenterY - 8.5,
            dock,
          )!;
    final titleLeftPad = lerpDouble(0, ExcelSpacing.pageMargin + 40, dock)!;
    final titleAlignment = Alignment.lerp(
      Alignment.topCenter,
      Alignment.topLeft,
      dock,
    )!;

    // Tagline moves up with the hero in Phase 1, staying cleanly below the taller
    // scaled title, then fades out smoothly in Phase 2.
    final taglineTop =
        titleTop + titleFontSize * titleScaleY + lerpDouble(10, 4, dock)!;
    final taglineOpacity = (1.0 - (dock / 0.45)).clamp(0.0, 1.0);

    // CRITICAL: Positioned strictly at the top — NEVER covers the Reels area below,
    // so every single swipe and double-tap on Reels works 100% natively!
    return Stack(
      fit: StackFit.expand,
      children: [
        // Stronger top scrim inside Reels so sticky white header & actions stay legible
        if (dock > 0.05)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: topPadding + 96,
            child: IgnorePointer(
              child: Opacity(
                opacity: (dock / 0.65).clamp(0.0, 1.0),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xD90E0D14),
                        Color(0x880E0D14),
                        Colors.transparent,
                      ],
                      stops: [0.0, 0.52, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Top-left Website button (opens excelmec.org); fades out cleanly as
        // the Excel 2026 logo glides into this exact spot when docking over Reels.
        if (dock < 0.6)
          Positioned(
            left: ExcelSpacing.pageMargin,
            top: topPadding + 10 - (1.0 - actionsIn) * 12.0,
            child: IgnorePointer(
              ignoring: dock > 0.35,
              child: Opacity(
                opacity: actionsIn * (1.0 - dock / 0.55).clamp(0.0, 1.0),
                child: _MiniFrostedIconButton(
                  icon: HugeIcons.strokeRoundedGlobe02,
                  surfaceColor: actionSurface,
                  borderColor: actionBorder,
                  iconColor: actionIconColor,
                  onTap: () => launchUrl(Uri.parse('https://excelmec.org')),
                ),
              ),
            ),
          ),

        Positioned(
          right: ExcelSpacing.pageMargin,
          top: topPadding + 10 - (1.0 - actionsIn) * 12.0,
          child: Opacity(
            opacity: actionsIn,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dock < 0.55)
                  IgnorePointer(
                    ignoring: dock > 0.30,
                    child: Opacity(
                      opacity: (1.0 - dock / 0.45).clamp(0.0, 1.0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _MiniFrostedIconButton(
                            icon:
                                Theme.of(context).brightness == Brightness.dark
                                    ? HugeIcons.strokeRoundedSun03
                                    : HugeIcons.strokeRoundedMoon02,
                            surfaceColor: actionSurface,
                            borderColor: actionBorder,
                            iconColor: actionIconColor,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              context.read<ThemeCubit>().toggle();
                            },
                          ),
                          const SizedBox(width: 8),
                          _MiniFrostedIconButton(
                            icon: HugeIcons.strokeRoundedLocation01,
                            surfaceColor: actionSurface,
                            borderColor: actionBorder,
                            iconColor: actionIconColor,
                            onTap: onReachUs,
                          ),
                          const SizedBox(width: 8),
                          _MiniFrostedIconButton(
                            icon: HugeIcons.strokeRoundedCall,
                            surfaceColor: actionSurface,
                            borderColor: actionBorder,
                            iconColor: actionIconColor,
                            onTap: onContact,
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                  ),
                _MiniFrostedIconButton(
                  icon: HugeIcons.strokeRoundedNotification03,
                  surfaceColor: actionSurface,
                  borderColor: actionBorder,
                  iconColor: actionIconColor,
                  showBadge: false,
                  onTap: onNotifications,
                ),
              ],
            ),
          ),
        ),

        Positioned(
          left: logoLeft,
          top: logoTop + (1.0 - logoIn) * 18.0,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: dock > 0.25
                ? () {
                    HapticFeedback.lightImpact();
                    context.read<IndexCubit>().requestHomeReset();
                  }
                : null,
            child: Transform.scale(
              scale: 0.90 + 0.10 * logoIn,
              child: Builder(
                builder: (context) {
                  // Phase A (0.00 -> 0.45): exact real PNG silhouette shimmers in.
                  // Phase B (0.36 -> 0.62): full-color glossy logo crossfades in cleanly!
                  final sweepT =
                      Curves.easeInOut.transform((entrance / 0.45).clamp(0.0, 1.0));
                  final realColorT = Curves.easeOutCubic
                      .transform(((entrance - 0.36) / 0.26).clamp(0.0, 1.0));
                  final ghostOpacity = (1.0 - realColorT).clamp(0.0, 1.0);

                  final realMark = logoBlur > 0.25
                      ? ImageFiltered(
                          imageFilter: ImageFilter.blur(
                            sigmaX: logoBlur * 0.60,
                            sigmaY: logoBlur * 0.60,
                          ),
                          child: _Excel2026Mark(
                            size: logoSize,
                            whiteBlend: colorBlend,
                          ),
                        )
                      : _Excel2026Mark(
                          size: logoSize,
                          whiteBlend: colorBlend,
                        );

                  if (ghostOpacity <= 0.01) {
                    return realMark;
                  }

                  final silhouette = Image.asset(
                    'assets/logos/excel_2026_silhouette.png',
                    width: logoSize,
                    height: logoSize,
                    fit: BoxFit.contain,
                    color: scheme.primary,
                    colorBlendMode: BlendMode.srcIn,
                  );

                  final edge = -0.25 + 1.50 * sweepT;
                  return SizedBox.square(
                    dimension: logoSize,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Opacity(
                          opacity: ghostOpacity,
                          child: ShaderMask(
                            blendMode: BlendMode.dstIn,
                            shaderCallback: (bounds) => LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: const [
                                Colors.white,
                                Colors.white,
                                Colors.transparent,
                              ],
                              stops: [
                                0.0,
                                (edge - 0.14).clamp(0.0, 1.0),
                                (edge + 0.14).clamp(0.0, 1.0),
                              ],
                            ).createShader(bounds),
                            child: silhouette,
                          ),
                        ),
                        Opacity(
                          opacity: realColorT,
                          child: realMark,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),

        Positioned(
          left: titleLeftPad,
          right: 0,
          top: titleTop + (1.0 - titleIn) * 20.0,
          child: IgnorePointer(
            child: Opacity(
              opacity: titleIn,
              child: Align(
                alignment: titleAlignment,
                child: Transform.scale(
                  scaleX: 1.0,
                  scaleY: titleScaleY,
                  alignment: Alignment.topCenter,
                  child: titleBlur > 0.25
                      ? ImageFiltered(
                          imageFilter: ImageFilter.blur(
                            sigmaX: titleBlur,
                            sigmaY: titleBlur,
                          ),
                          child: Text(
                            'EXCEL 2026',
                            maxLines: 1,
                            textHeightBehavior: const TextHeightBehavior(
                              applyHeightToFirstAscent: false,
                              applyHeightToLastDescent: false,
                            ),
                            style: titleStyle,
                          ),
                        )
                      : Text(
                          'EXCEL 2026',
                          maxLines: 1,
                          textHeightBehavior: const TextHeightBehavior(
                            applyHeightToFirstAscent: false,
                            applyHeightToLastDescent: false,
                          ),
                          style: titleStyle,
                        ),
                ),
              ),
            ),
          ),
        ),

        if (taglineOpacity > 0.01)
          Positioned(
            left: 0,
            right: 0,
            top: taglineTop + (1.0 - titleIn) * 24.0,
            child: IgnorePointer(
              child: Opacity(
                opacity: taglineOpacity * titleIn,
                child: Text(
                  'INSPIRE  •  INNOVATE  •  ENGINEER',
                  textAlign: TextAlign.center,
                  style: ExcelTypography.flex(
                    fontSize: taglineSize,
                    wght: 600,
                    wdth: 108,
                    rond: 30,
                    letterSpacing: 1.8,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.84),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FullscreenReelSlide extends StatefulWidget {
  final _HighlightClip clip;
  final double bottomPadding;
  final bool showSwipeCueAfter5s;
  final bool isPlaying;
  final bool audioEnabled;
  final bool showChrome;
  final PageController? externalScrollController;

  const _FullscreenReelSlide({
    super.key,
    required this.clip,
    required this.bottomPadding,
    this.showSwipeCueAfter5s = false,
    this.isPlaying = true,
    this.audioEnabled = true,
    this.showChrome = true,
    this.externalScrollController,
  });

  @override
  State<_FullscreenReelSlide> createState() => _FullscreenReelSlideState();
}

class _FullscreenReelSlideState extends State<_FullscreenReelSlide>
    with TickerProviderStateMixin {
  bool _isLiked = false;
  bool _isPaused = false;
  bool _showPauseFlash = false;
  Timer? _pauseFlashTimer;
  Timer? _singleTapTimer;
  DateTime? _lastTapAt;
  bool _showSwipeCue = false;
  Timer? _swipeCueTimer;
  Drag? _externalDrag;
  Offset? _burstPosition;
  late final AnimationController _heartBurstController;
  late final AnimationController _kenBurnsController;
  late final AnimationController _cueBobController;

  @override
  void initState() {
    super.initState();
    _heartBurstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _burstPosition = null);
        }
      });
    _kenBurnsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat(reverse: true);
    _cueBobController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.showSwipeCueAfter5s) {
      _swipeCueTimer = Timer(const Duration(seconds: 5), () async {
        if (!mounted) return;
        final prefs = await SharedPreferences.getInstance();
        const key = 'excel_reels_swipe_cue_count';
        final count = prefs.getInt(key) ?? 0;
        if (count >= 2 || !mounted) return;
        await prefs.setInt(key, count + 1);
        if (!mounted) return;
        setState(() => _showSwipeCue = true);
        _cueBobController.repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    _externalDrag?.cancel();
    _singleTapTimer?.cancel();
    _pauseFlashTimer?.cancel();
    _swipeCueTimer?.cancel();
    _cueBobController.dispose();
    _kenBurnsController.dispose();
    _heartBurstController.dispose();
    super.dispose();
  }

  void _togglePause() {
    if (widget.clip.videoUrl == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isPaused = !_isPaused;
      _showPauseFlash = true;
    });
    _pauseFlashTimer?.cancel();
    if (!_isPaused) {
      _pauseFlashTimer = Timer(const Duration(milliseconds: 520), () {
        if (mounted) setState(() => _showPauseFlash = false);
      });
    }
  }

  void _handleTapUp(TapUpDetails details) {
    final now = DateTime.now();
    final prev = _lastTapAt;
    if (prev != null && now.difference(prev).inMilliseconds <= 360) {
      // Double-tap detected: cancel pending pause/play and trigger Heart burst!
      _singleTapTimer?.cancel();
      _lastTapAt = null;
      setState(() {
        _isLiked = true;
        _burstPosition = details.localPosition;
      });
      _heartBurstController.forward(from: 0.0);
      return;
    }

    _lastTapAt = now;
    _singleTapTimer?.cancel();
    _singleTapTimer = Timer(const Duration(milliseconds: 280), () {
      _lastTapAt = null;
      if (mounted) _togglePause();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final effectivePaused = _isPaused || !widget.isPlaying;
    return RepaintBoundary(
      child: GestureDetector(
      behavior: widget.showChrome
          ? HitTestBehavior.opaque
          : HitTestBehavior.translucent,
      onTapUp: widget.showChrome ? _handleTapUp : null,
      onVerticalDragStart: widget.externalScrollController == null
          ? null
          : (details) {
              final ctrl = widget.externalScrollController;
              if (ctrl == null || !ctrl.hasClients) return;
              _externalDrag = ctrl.position.drag(details, () {
                _externalDrag = null;
              });
            },
      onVerticalDragUpdate: widget.externalScrollController == null
          ? null
          : (details) => _externalDrag?.update(details),
      onVerticalDragEnd: widget.externalScrollController == null
          ? null
          : (details) => _externalDrag?.end(details),
      onVerticalDragCancel: widget.externalScrollController == null
          ? null
          : () => _externalDrag?.cancel(),
      child: ColoredBox(
        color: const Color(0xFF0E0D14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Video reels play directly with instant bundled poster underneath;
            // photo reels get unique per-reel cinematic camera motion presets!
            if (widget.clip.videoUrl != null)
              _ReelVideoLayer(
                key: ValueKey(widget.clip.videoUrl!),
                videoUrl: widget.clip.videoUrl!,
                posterSource: widget.clip.image,
                isPaused: effectivePaused,
                audioEnabled: widget.audioEnabled,
              )
            else
              RepaintBoundary(
              child: AnimatedBuilder(
                animation: _kenBurnsController,
                builder: (context, child) {
                  final t = Curves.easeInOutSine
                      .transform(_kenBurnsController.value);
                  final preset = widget.clip.image.hashCode.abs() % 6;
                  final double scale;
                  final double dx;
                  final double dy;
                  final double angle;
                  switch (preset) {
                    case 0: // Slow dramatic push-in
                      scale = 1.02 + 0.13 * t;
                      dx = 0;
                      dy = 10.0 - 20.0 * t;
                      angle = 0;
                      break;
                    case 1: // Pull-back reveal
                      scale = 1.16 - 0.12 * t;
                      dx = 6.0 - 12.0 * t;
                      dy = -6.0 + 12.0 * t;
                      angle = 0;
                      break;
                    case 2: // Diagonal drift left
                      scale = 1.12 + 0.05 * t;
                      dx = 22.0 - 44.0 * t;
                      dy = -10.0 + 20.0 * t;
                      angle = 0;
                      break;
                    case 3: // Diagonal drift right
                      scale = 1.12 + 0.05 * t;
                      dx = -22.0 + 44.0 * t;
                      dy = 10.0 - 20.0 * t;
                      angle = 0;
                      break;
                    case 4: // Subtle tilt & zoom
                      scale = 1.08 + 0.09 * t;
                      dx = 0;
                      dy = 0;
                      angle = -0.022 + 0.044 * t;
                      break;
                    default: // Crane vertical tilt-pan
                      scale = 1.16;
                      dx = 0;
                      dy = 26.0 - 52.0 * t;
                      angle = 0;
                  }
                  return Transform.translate(
                    offset: Offset(dx, dy),
                    child: Transform.rotate(
                      angle: angle,
                      child: Transform.scale(scale: scale, child: child),
                    ),
                  );
                },
                child: _ReelMediaImage(
                  source: widget.clip.image,
                  cacheWidth: 960,
                ),
              ),
            ),
            // Smooth multi-band progressive blur on TOP (behind sticky white header)
            if (widget.showChrome)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: MediaQuery.paddingOf(context).top + 116,
                child: const _ProgressiveBlurEdge(fromTop: true),
              ),
            // Smooth multi-band progressive blur on BOTTOM (behind @excel_mec & like)
            if (widget.showChrome)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: screenH * 0.38,
                child: const _ProgressiveBlurEdge(fromTop: false),
              ),

          // Center subtle pause/play indicator flash on tap
          if (_showPauseFlash && widget.clip.videoUrl != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutBack,
                    scale: _isPaused ? 1.0 : 0.85,
                    child: Icon(
                      _isPaused
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 64,
                      shadows: const [
                        Shadow(
                          color: Color(0x88000000),
                          blurRadius: 18,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Center double-tap heart burst animation
          if (_burstPosition != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: AnimatedBuilder(
                    animation: _heartBurstController,
                    builder: (context, _) {
                      final v = _heartBurstController.value;
                      if (v <= 0.001 || v >= 0.999) {
                        return const SizedBox.shrink();
                      }
                      final scale = v < 0.25
                          ? Curves.easeOutBack.transform(v / 0.25) * 1.15
                          : (v < 0.65
                              ? 1.15 - ((v - 0.25) / 0.40) * 0.12
                              : 1.03 + ((v - 0.65) / 0.35) * 0.22);
                      final opacity = v < 0.65
                          ? 1.0
                          : (1.0 - (v - 0.65) / 0.35).clamp(0.0, 1.0);

                      return Opacity(
                        opacity: opacity,
                        child: Transform.scale(
                          scale: scale,
                          child: const Icon(
                            Icons.favorite_rounded,
                            size: 98,
                            color: Color(0xFFFF4D82),
                            shadows: [
                              Shadow(
                                color: Color(0x66000000),
                                blurRadius: 18,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

          // Bottom-center gentle "Swipe down" cue after lingering >5s on first few reels
          if (_showSwipeCue)
            Positioned(
              left: 0,
              right: 0,
              bottom: widget.bottomPadding + 168,
              child: IgnorePointer(
                child: Center(
                  child: AnimatedBuilder(
                    animation: _cueBobController,
                    builder: (context, child) {
                      final dy = math.sin(_cueBobController.value * math.pi) * 6;
                      return Transform.translate(
                        offset: Offset(0, dy),
                        child: child,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.56),
                        borderRadius: ExcelRadius.pill,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                          width: 0.9,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Swipe down for more',
                            style: ExcelTypography.labelSm(color: Colors.white)
                                .copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowDown01,
                            color: Colors.white,
                            size: 16,
                            strokeWidth: 2.4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Instagram Reels-style bottom bar: Excel page icon + @excel_mec + tag pill
          if (widget.showChrome)
            AnimatedPositioned(
            duration: const Duration(milliseconds: 280),
            curve: ExcelMotion.easeOut,
            left: ExcelSpacing.lg,
            right: ExcelSpacing.md,
            bottom: widget.bottomPadding +
                (context.select<IndexCubit, bool>(
                  (cubit) => cubit.state.isNavBarVisible,
                )
                    ? 102.0
                    : ExcelSpacing.xl + 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => launchUrl(
                      Uri.parse('https://www.instagram.com/excel_mec/'),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.62),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.36),
                              width: 1.0,
                            ),
                          ),
                          child: const Center(
                            child: _Excel2026Mark(size: 20),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Text(
                          '@excel_mec',
                          style: ExcelTypography.flex(
                            fontSize: 15,
                            wght: 820,
                            wdth: 106,
                            rond: 90,
                            color: Colors.white,
                          ).copyWith(
                            shadows: const [
                              Shadow(
                                color: Color(0xAA000000),
                                blurRadius: 8,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                        if (!widget.clip.is2025) ...[
                          const SizedBox(width: 8),
                          _ReelBadgeTag(
                            label: widget.clip.group == 'launch'
                                ? 'logo-launch'
                                : '2026',
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: ExcelSpacing.md),
                if (widget.clip.videoUrl != null) ...[
                  ValueListenableBuilder<bool>(
                    valueListenable: _reelsMuted,
                    builder: (context, muted, _) => GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _reelsMuted.value = !muted;
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.62),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                            width: 0.8,
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            muted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                GestureDetector(
                  onTap: () => setState(() => _isLiked = !_isLiked),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.62),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                        width: 0.8,
                      ),
                    ),
                    child: Center(
                      child: AnimatedScale(
                        duration: const Duration(milliseconds: 220),
                        curve: ExcelMotion.easeOut,
                        scale: _isLiked ? 1.14 : 1.0,
                        child: Icon(
                          _isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: _isLiked ? const Color(0xFFFF4D82) : Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
      ),
    );
  }
}

/// Lightweight autoplaying, looping video layer for R2 MP4 montage reels.
/// Shows the instant bundled poster underneath and crossfades smoothly
/// once the first hardware-decoded frame is ready (zero black flash).
class _ReelVideoLayer extends StatefulWidget {
  final String videoUrl;
  final String posterSource;
  final bool isPaused;
  final bool audioEnabled;

  const _ReelVideoLayer({
    super.key,
    required this.videoUrl,
    required this.posterSource,
    this.isPaused = false,
    this.audioEnabled = true,
  });

  @override
  State<_ReelVideoLayer> createState() => _ReelVideoLayerState();
}

/// Shared mute state across all video reels (Instagram Reels behavior):
/// starts WITH audio on; muting one reel keeps audio off as you swipe!
final ValueNotifier<bool> _reelsMuted = ValueNotifier<bool>(false);

/// Tiny LRU preloader & local MP4 disk cache:
/// - Downloads upcoming video MP4s silently into temp storage (`reel_video_cache`,
///   capped cleanly at 100 MB) so playback starts instantly from local disk!
/// - Keeps current + next 2 `VideoPlayerController`s initialized & ready on frame 0.
class _ReelVideoPreloader {
  _ReelVideoPreloader._();
  static final _ReelVideoPreloader instance = _ReelVideoPreloader._();

  static const int _maxCached = 3;
  static const int _maxDiskBytes = 100 * 1024 * 1024; // 100 MB cap
  final Map<String, VideoPlayerController> _controllers = {};
  final Map<String, Future<void>> _initializing = {};
  final Set<String> _downloading = {};
  final Map<String, int> _refCounts = {};
  final ValueNotifier<String?> activeUrl = ValueNotifier<String?>(null);

  String? get activeVideoUrl => activeUrl.value;

  /// Enforces a strict single-owner audio rule: immediately mutes every other
  /// controller so two reels can NEVER overlap audio.
  void setActiveUrl(String? url) {
    if (activeUrl.value == url) return;
    activeUrl.value = url;
    for (final entry in _controllers.entries) {
      if (entry.key != url) {
        try {
          entry.value.setVolume(0.0);
          // Pause non-active offscreen controllers (active card view manages
          // its own muted playback directly).
          if ((_refCounts[entry.key] ?? 0) == 0) {
            entry.value.pause();
          }
        } catch (_) {}
      }
    }
  }

  Future<Set<String>> cachedUrlsFor(Iterable<String> urls) async {
    final cached = <String>{};
    try {
      final temp = await getTemporaryDirectory();
      final dir = Directory('${temp.path}/reel_video_cache');
      if (!await dir.exists()) return cached;
      for (final url in urls) {
        final key = md5.convert(utf8.encode(url)).toString();
        final file = File('${dir.path}/$key.mp4');
        if (await file.exists() && await file.length() > 1024) {
          cached.add(url);
        }
      }
    } catch (_) {}
    return cached;
  }

  VideoPlayerController? getInitialized(String url) => _controllers[url];

  VideoPlayerController? acquire(String url) {
    _refCounts[url] = (_refCounts[url] ?? 0) + 1;
    return _controllers[url];
  }

  void release(String url) {
    final next = (_refCounts[url] ?? 1) - 1;
    if (next <= 0) {
      _refCounts.remove(url);
      final ctrl = _controllers[url];
      if (ctrl != null && activeUrl.value != url) {
        try {
          ctrl.setVolume(0.0);
          ctrl.pause();
        } catch (_) {}
      }
    } else {
      _refCounts[url] = next;
    }
    _evictIfNeeded();
  }

  Future<File?> _cachedFileFor(String url) async {
    final temp = await getTemporaryDirectory();
    final dir = Directory('${temp.path}/reel_video_cache');
    if (!await dir.exists()) await dir.create(recursive: true);
    final key = md5.convert(utf8.encode(url)).toString();
    return File('${dir.path}/$key.mp4');
  }

  Future<void> _downloadToDisk(String url) async {
    if (_downloading.contains(url)) return;
    final file = await _cachedFileFor(url);
    if (file == null || (await file.exists() && await file.length() > 1024)) {
      return;
    }
    _downloading.add(url);
    final client = http.Client();
    IOSink? sink;
    final tmp = File('${file.path}.part');
    try {
      final request = http.Request('GET', Uri.parse(url));
      final streamed = await client.send(request);
      if (streamed.statusCode == 200) {
        sink = tmp.openWrite();
        await streamed.stream.pipe(sink);
        await sink.close();
        sink = null;
        if (await tmp.exists() && await tmp.length() > 1024) {
          await tmp.rename(file.path);
          unawaited(_trimDiskCache());
        }
      }
    } catch (_) {
      try {
        await sink?.close();
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
    } finally {
      client.close();
      _downloading.remove(url);
    }
  }

  Future<void> _trimDiskCache() async {
    try {
      final temp = await getTemporaryDirectory();
      final dir = Directory('${temp.path}/reel_video_cache');
      if (!await dir.exists()) return;
      final files = <File>[];
      int total = 0;
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.endsWith('.mp4')) {
          files.add(entity);
          total += await entity.length();
        }
      }
      if (total <= _maxDiskBytes) return;
      files.sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));
      for (final f in files) {
        if (total <= _maxDiskBytes) break;
        final len = await f.length();
        await f.delete();
        total -= len;
      }
    } catch (_) {}
  }

  Future<void> preload(String url) {
    if (_controllers.containsKey(url)) return Future.value();
    final existing = _initializing[url];
    if (existing != null) return existing;
    final future = _doPreload(url);
    _initializing[url] = future;
    return future;
  }

  Future<void> _doPreload(String url) async {
    VideoPlayerController? ctrl;
    try {
      final file = await _cachedFileFor(url);
      final hasLocal =
          file != null && await file.exists() && await file.length() > 1024;
      if (hasLocal) {
        try {
          final localCtrl = VideoPlayerController.file(
            file,
            videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
          );
          await localCtrl.initialize();
          ctrl = localCtrl;
        } catch (e) {
          debugPrint('[Reels] cached file failed for $url ($e), falling back');
          try {
            await file.delete();
          } catch (_) {}
        }
      }
      if (ctrl == null) {
        unawaited(_downloadToDisk(url));
        final netCtrl = VideoPlayerController.networkUrl(
          Uri.parse(url),
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        );
        await netCtrl.initialize();
        ctrl = netCtrl;
      }
      await ctrl.setLooping(true);
      // Preloaded controllers ALWAYS start silent; only the single active
      // reel may unmute and play audio!
      await ctrl.setVolume(0.0);
      _controllers[url] = ctrl;
      _evictIfNeeded();
    } catch (e) {
      debugPrint('[Reels] video init failed for $url: $e');
      await ctrl?.dispose();
    } finally {
      _initializing.remove(url);
    }
  }

  void _evictIfNeeded() {
    while (_controllers.length > _maxCached) {
      final victimKey = _controllers.keys.firstWhere(
        (k) => (_refCounts[k] ?? 0) == 0 && activeUrl.value != k,
        orElse: () => '',
      );
      if (victimKey.isEmpty) break;
      final victim = _controllers.remove(victimKey);
      victim?.dispose();
    }
  }
}

class _ReelVideoLayerState extends State<_ReelVideoLayer> {
  VideoPlayerController? _controller;
  Timer? _audioRampTimer;
  double _currentGain = 0.0;
  bool _ready = false;
  bool _acquired = false;

  bool get _isAudioOwner =>
      _ReelVideoPreloader.instance.activeVideoUrl == widget.videoUrl;

  @override
  void initState() {
    super.initState();
    _reelsMuted.addListener(_syncVolume);
    _ReelVideoPreloader.instance.activeUrl.addListener(_onActiveUrlChanged);
    final cached = _ReelVideoPreloader.instance.getInitialized(widget.videoUrl);
    if (cached != null && cached.value.isInitialized) {
      _controller = _ReelVideoPreloader.instance.acquire(widget.videoUrl);
      _acquired = true;
      _ready = true;
      _applyPlaybackState();
    } else {
      _initFresh();
    }
  }

  void _onActiveUrlChanged() {
    if (!mounted) return;
    _applyPlaybackState();
  }

  void _applyPlaybackState() {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (widget.isPaused) {
      _audioRampTimer?.cancel();
      _currentGain = 0.0;
      ctrl.setVolume(0.0);
      ctrl.pause();
      return;
    }
    // Always play video when visible (both Card View muted & Fullscreen with audio!).
    final shouldPlayAudio =
        widget.audioEnabled && _isAudioOwner && !_reelsMuted.value;
    final targetVol = shouldPlayAudio ? 1.0 : 0.0;
    _audioRampTimer?.cancel();
    _currentGain = targetVol;
    ctrl.setVolume(targetVol);
    if (!ctrl.value.isPlaying) {
      ctrl.play();
    }
  }

  @override
  void didUpdateWidget(covariant _ReelVideoLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPaused != widget.isPaused ||
        oldWidget.audioEnabled != widget.audioEnabled) {
      _applyPlaybackState();
    }
  }

  Future<void> _initFresh() async {
    await _ReelVideoPreloader.instance.preload(widget.videoUrl);
    if (!mounted) return;
    final ctrl = _ReelVideoPreloader.instance.getInitialized(widget.videoUrl);
    if (ctrl == null || !ctrl.value.isInitialized) return;
    _ReelVideoPreloader.instance.acquire(widget.videoUrl);
    _acquired = true;
    ctrl.setVolume(0.0);
    setState(() {
      _controller = ctrl;
      _ready = true;
    });
    _applyPlaybackState();
  }

  void _rampVolumeTo(double target, Duration duration) {
    _audioRampTimer?.cancel();
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final start = _currentGain;
    const steps = 8;
    var step = 0;
    final stepMs = (duration.inMilliseconds / steps).round().clamp(12, 60);
    _audioRampTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
      if (!mounted || _controller != ctrl) {
        timer.cancel();
        return;
      }
      step++;
      final frac = (step / steps).clamp(0.0, 1.0);
      _currentGain = start + (target - start) * frac;
      ctrl.setVolume(_currentGain);
      if (step >= steps) timer.cancel();
    });
  }

  void _syncVolume() {
    if (!widget.audioEnabled || !_isAudioOwner || widget.isPaused) {
      _audioRampTimer?.cancel();
      _currentGain = 0.0;
      _controller?.setVolume(0.0);
      return;
    }
    _rampVolumeTo(
      _reelsMuted.value ? 0.0 : 1.0,
      const Duration(milliseconds: 140),
    );
  }

  @override
  void dispose() {
    _audioRampTimer?.cancel();
    _reelsMuted.removeListener(_syncVolume);
    _ReelVideoPreloader.instance.activeUrl.removeListener(_onActiveUrlChanged);
    final ctrl = _controller;
    if (ctrl != null) {
      ctrl.setVolume(0.0);
      ctrl.pause();
    }
    if (_acquired) {
      _acquired = false;
      _ReelVideoPreloader.instance.release(widget.videoUrl);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    final hasSize = ctrl != null &&
        ctrl.value.isInitialized &&
        ctrl.value.size.width > 0 &&
        ctrl.value.size.height > 0;
    return Stack(
      fit: StackFit.expand,
      children: [
        _ReelMediaImage(
          source: widget.posterSource,
          cacheWidth: 960,
        ),
        if (_ready && hasSize)
          AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: _ready ? 1.0 : 0.0,
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: ctrl.value.size.width,
                height: ctrl.value.size.height,
                child: VideoPlayer(ctrl),
              ),
            ),
          ),
      ],
    );
  }
}

/// Snaps to the next/previous page after dragging just 10% of the screen (~80px)
/// OR any gentle flick (`> 180 px/s`), instead of Flutter's stock 50% (~420px).
class _SnappyPagePhysics extends PageScrollPhysics {
  final int Function() getAnchorPage;

  const _SnappyPagePhysics({
    required this.getAnchorPage,
    super.parent,
  });

  @override
  _SnappyPagePhysics applyTo(ScrollPhysics? ancestor) {
    return _SnappyPagePhysics(
      getAnchorPage: getAnchorPage,
      parent: buildParent(ancestor),
    );
  }

  @override
  SpringDescription get spring => SpringDescription.withDampingRatio(
        mass: 0.6,
        stiffness: 320.0,
        ratio: 1.0,
      );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if ((velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final viewport = position.viewportDimension;
    if (viewport <= 0) {
      return super.createBallisticSimulation(position, velocity);
    }

    final page = position.pixels / viewport;
    final anchor = getAnchorPage().toDouble();
    final delta = page - anchor;

    double targetPage;
    if (delta.abs() >= 1.0) {
      targetPage = page.roundToDouble();
    } else if (velocity > 180.0) {
      targetPage = delta >= 0.0 ? page.floorToDouble() + 1.0 : anchor;
    } else if (velocity < -180.0) {
      targetPage = delta <= 0.0 ? page.ceilToDouble() - 1.0 : anchor;
    } else if (delta >= 0.10) {
      targetPage = anchor + 1.0;
    } else if (delta <= -0.10) {
      targetPage = anchor - 1.0;
    } else {
      targetPage = anchor;
    }

    final minPage = position.minScrollExtent / viewport;
    if (targetPage < minPage) targetPage = minPage;
    if (position.maxScrollExtent.isFinite) {
      final maxPage = position.maxScrollExtent / viewport;
      if (targetPage > maxPage) targetPage = maxPage;
    }

    final target = targetPage * viewport;
    if (target != position.pixels) {
      return ScrollSpringSimulation(
        spring,
        position.pixels,
        target,
        velocity,
        tolerance: toleranceFor(position),
      );
    }
    return null;
  }
}

/// Fast 120fps multi-stop gradient edge scrim for Reels (zero offscreen
/// `ShaderMask` / `BackdropFilter` passes so mid/low-end Android stays silky).
class _ProgressiveBlurEdge extends StatelessWidget {
  final bool fromTop;

  const _ProgressiveBlurEdge({required this.fromTop});

  @override
  Widget build(BuildContext context) {
    final begin = fromTop ? Alignment.bottomCenter : Alignment.topCenter;
    final end = fromTop ? Alignment.topCenter : Alignment.bottomCenter;

    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: begin,
            end: end,
            colors: fromTop
                ? const [
                    Colors.transparent,
                    Color(0x400E0D14),
                    Color(0x9E0E0D14),
                    Color(0xDB0E0D14),
                  ]
                : const [
                    Colors.transparent,
                    Color(0x450E0D14),
                    Color(0xAD0E0D14),
                    Color(0xE60E0D14),
                  ],
            stops: const [0.0, 0.36, 0.72, 1.0],
          ),
        ),
      ),
    );
  }
}

class _MiniFrostedIconButton extends StatelessWidget {
  final List<List<dynamic>> icon;
  final Color surfaceColor;
  final Color borderColor;
  final Color iconColor;
  final bool showBadge;
  final VoidCallback onTap;

  const _MiniFrostedIconButton({
    required this.icon,
    required this.surfaceColor,
    this.borderColor = Colors.transparent,
    required this.iconColor,
    this.showBadge = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Material(
              color: surfaceColor,
              shape: CircleBorder(
                side: BorderSide(color: borderColor, width: 0.9),
              ),
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: HugeIcon(
                      icon: icon,
                      color: iconColor,
                      size: 19,
                      strokeWidth: 1.8,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (showBadge)
          Positioned(
            top: 2,
            right: 2,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: ExcelColors.brandCoral,
              ),
            ),
          ),
      ],
    );
  }
}

/// Instagram-story-style horizontal row of scheduled upcoming events, sorted
/// chronologically with finished events moved to the end (like watched stories).
/// Starred/registered events get an Instagram-style green ring.
class _UpcomingStoriesRow extends StatelessWidget {
  final List<EventModel> events;
  final Set<int> starredIds;

  const _UpcomingStoriesRow({
    required this.events,
    this.starredIds = const {},
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final now = DateTime.now();

    return SizedBox(
      height: 88,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: ExcelSpacing.pageMargin),
        itemCount: events.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final event = events[index];
          final diff = event.datetime.difference(now);
          final isFinished = diff.inMinutes < -180;
          final isLive = !isFinished && diff.inMinutes <= 90;
          final isStarred = starredIds.contains(event.id);
          final shortLabel = event.name.length > 10
              ? '${event.name.substring(0, 9).trimRight()}…'
              : event.name;

          final Gradient ringGradient;
          if (isFinished) {
            ringGradient = LinearGradient(
              colors: [
                scheme.onSurfaceVariant.withValues(alpha: 0.28),
                scheme.onSurfaceVariant.withValues(alpha: 0.20),
              ],
            );
          } else if (isStarred) {
            ringGradient = const LinearGradient(
              colors: [
                Color(0xFF22C55E),
                Color(0xFF16A34A),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
          } else if (isLive) {
            ringGradient = const LinearGradient(
              colors: [
                ExcelColors.brandCoral,
                ExcelColors.brandMagenta,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
          } else {
            ringGradient = LinearGradient(
              colors: [
                scheme.primary.withValues(alpha: 0.72),
                ExcelColors.brandCoral.withValues(alpha: 0.55),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            );
          }

          return GestureDetector(
            onTap: () {
              Navigator.of(context, rootNavigator: true).push(
                PageRouteBuilder<void>(
                  opaque: false,
                  transitionDuration: const Duration(milliseconds: 420),
                  reverseTransitionDuration: const Duration(milliseconds: 420),
                  pageBuilder: (_, animation, __) => EventDetailScreen(
                    eventId: event.id,
                    previewEvent: event,
                    routeAnimation: animation,
                  ),
                  transitionsBuilder: (_, __, ___, child) => child,
                ),
              );
            },
            child: SizedBox(
              width: 66,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        padding: const EdgeInsets.all(2.4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: ringGradient,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: scheme.surface,
                          ),
                          child: ClipOval(
                            child: Opacity(
                              opacity: isFinished ? 0.54 : 1.0,
                              child: event.icon.startsWith('assets/')
                                  ? Image.asset(
                                      event.icon,
                                      fit: BoxFit.cover,
                                      cacheWidth: 160,
                                    )
                                  : event.icon.isNotEmpty
                                      ? Image.network(
                                          event.icon,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              _StoryMonogram(name: event.name),
                                        )
                                      : _StoryMonogram(name: event.name),
                            ),
                          ),
                        ),
                      ),
                      if (isLive || (!isFinished && index == 0))
                        Positioned(
                          bottom: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: isStarred
                                  ? const Color(0xFF16A34A)
                                  : ExcelColors.brandCoral,
                              borderRadius: ExcelRadius.pill,
                              border: Border.all(
                                color: scheme.surface,
                                width: 1.4,
                              ),
                            ),
                            child: Text(
                              isLive ? 'Live' : 'Next',
                              style: const TextStyle(
                                fontFamily: 'GoogleSansFlex',
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    shortLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: ExcelTypography.labelSm(
                      color: isFinished
                          ? scheme.onSurfaceVariant.withValues(alpha: 0.62)
                          : scheme.onSurface.withValues(alpha: 0.88),
                    ).copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StoryMonogram extends StatelessWidget {
  final String name;

  const _StoryMonogram({required this.name});

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'E';
    return Container(
      color: context.excelColors.primaryContainer,
      child: Center(
        child: Text(
          letter,
          style: ExcelTypography.titleMd(
            color: context.excelColors.primary,
          ),
        ),
      ),
    );
  }
}

/// Realistic debug-only preview events matching the exact `EventModel` schema
/// so the Instagram-story upcoming row can be tested while signed out.
List<EventModel> debugPreviewUpcomingEvents() {
  final now = DateTime.now();
  final d1 = DateTime(now.year, now.month, now.day);
  final d2 = d1.add(const Duration(days: 1));
  final d3 = d1.add(const Duration(days: 2));

  EventModel make({
    required int id,
    required String name,
    required String icon,
    required String type,
    required String category,
    required String venue,
    required int day,
    required DateTime at,
    int? prize,
    bool reg = true,
    bool team = false,
    String about = '',
  }) =>
      EventModel(
        id: id,
        name: name,
        icon: icon,
        eventType: type,
        category: category,
        venue: venue,
        needRegistration: reg,
        day: day,
        datetime: at,
        prizeMoney: prize,
        about: about,
        eventHead1Id: null,
        eventHead1: null,
        isTeam: team,
        eventHead2Id: null,
        eventHead2: null,
      );

  return [
    // ── Day 1 (9 events) ──
    make(id: 101, name: 'Remap 2.0', icon: 'assets/images/remap.png', type: 'talk', category: 'Flagship', venue: 'Main Auditorium, MEC', day: 1, at: now.add(const Duration(minutes: 20)), about: 'Hardware demos and live keynote drops.'),
    make(id: 102, name: 'CyberQuest', icon: 'assets/images/cyberquest.png', type: 'competition', category: 'CS-Tech', venue: 'CCF Lab, MEC Kochi', day: 1, at: now.add(const Duration(hours: 1, minutes: 30)), prize: 15000, team: true, about: 'Fast-paced Jeopardy CTF battle.'),
    make(id: 103, name: 'Decode Die', icon: 'assets/images/bts.png', type: 'competition', category: 'Gen-Tech', venue: 'EC Block, Room 302', day: 1, at: now.add(const Duration(hours: 3)), prize: 8000, team: true, about: 'Chip architecture reverse-engineering challenge.'),
    make(id: 108, name: 'TinyML Lab', icon: 'assets/images/lol.png', type: 'workshop', category: 'Workshops', venue: 'SDPK Hall, 2nd Floor', day: 1, at: d1.add(const Duration(hours: 10, minutes: 30)), about: 'Deploy neural nets directly on microcontrollers.'),
    make(id: 109, name: 'Pixel Craft', icon: 'assets/images/blindinglights.png', type: 'workshop', category: 'Workshops', venue: 'Design Studio A', day: 1, at: d1.add(const Duration(hours: 13, minutes: 0)), about: 'Hands-on kinetic typography and shaders.'),
    make(id: 110, name: 'Code Sprint', icon: 'assets/images/cyberquest.png', type: 'competition', category: 'CS-Tech', venue: 'CS Lab 1', day: 1, at: d1.add(const Duration(hours: 14, minutes: 30)), prize: 12000, team: true, about: 'Timed algorithmic problem-solving showdown.'),
    make(id: 111, name: 'AI Ethics', icon: 'assets/images/remap.png', type: 'talk', category: 'Talks', venue: 'Seminar Hall C', day: 1, at: d1.add(const Duration(hours: 16, minutes: 0)), reg: false, about: 'Panel on responsible frontier AI systems.'),
    make(id: 112, name: 'Laser Night', icon: 'assets/images/blindinglights.png', type: 'proshow', category: 'General', venue: 'Open Air Stage', day: 1, at: d1.add(const Duration(hours: 19, minutes: 0)), reg: false, about: 'Opening laser and synthwave showcase.'),
    // Finished sample event (renders at the end of Home stories with watched ring)
    make(id: 107, name: 'Inaugural', icon: 'assets/images/bts.png', type: 'talk', category: 'General', venue: 'Main Auditorium, MEC', day: 1, at: now.subtract(const Duration(hours: 5)), reg: false, about: 'Opening ceremony of Excel 2026.'),

    // ── Day 2 (8 events) ──
    make(id: 113, name: 'RoboWars', icon: 'assets/images/bts.png', type: 'competition', category: 'Gen-Tech', venue: 'Main Courtyard', day: 2, at: d2.add(const Duration(hours: 9, minutes: 30)), prize: 25000, team: true, about: 'Heavyweight combat robotics arena.'),
    make(id: 104, name: 'Logo Talk', icon: 'assets/images/lol.png', type: 'workshop', category: 'Workshops', venue: 'Seminar Hall B', day: 2, at: d2.add(const Duration(hours: 11, minutes: 0)), about: 'Inside the Excel 2026 Multiverse identity.'),
    make(id: 114, name: 'Cloud Native', icon: 'assets/images/cyberquest.png', type: 'workshop', category: 'Workshops', venue: 'CCF Lab 2', day: 2, at: d2.add(const Duration(hours: 12, minutes: 30)), about: 'Zero-downtime Kubernetes workshop.'),
    make(id: 115, name: 'Quiz Bowl', icon: 'assets/images/remap.png', type: 'competition', category: 'Non-Tech', venue: 'Auditorium Annex', day: 2, at: d2.add(const Duration(hours: 14, minutes: 0)), prize: 6000, team: true, about: 'Rapid-fire tech & pop-culture quiz.'),
    make(id: 116, name: 'Drone Dash', icon: 'assets/images/bts.png', type: 'competition', category: 'Gen-Tech', venue: 'MEC Ground', day: 2, at: d2.add(const Duration(hours: 15, minutes: 30)), prize: 18000, team: true, about: 'High-speed FPV obstacle course.'),
    make(id: 117, name: 'Founder Fire', icon: 'assets/images/lol.png', type: 'talk', category: 'Talks', venue: 'Innovation Hub', day: 2, at: d2.add(const Duration(hours: 16, minutes: 45)), reg: false, about: 'Stories from alumni startup founders.'),
    make(id: 118, name: 'Indie Jam', icon: 'assets/images/blindinglights.png', type: 'proshow', category: 'General', venue: 'Amphitheatre', day: 2, at: d2.add(const Duration(hours: 18, minutes: 15)), reg: false, about: 'Acoustic sunset session.'),
    make(id: 105, name: 'Blinding', icon: 'assets/images/blindinglights.png', type: 'proshow', category: 'General', venue: 'Open Air Stage', day: 2, at: d2.add(const Duration(hours: 20, minutes: 0)), reg: false, about: 'Night concert and laser showcase.'),

    // ── Day 3 (7 events) ──
    make(id: 119, name: 'UX Jam', icon: 'assets/images/lol.png', type: 'competition', category: 'Non-Tech', venue: 'Design Studio B', day: 3, at: d3.add(const Duration(hours: 9, minutes: 0)), prize: 10000, team: true, about: '3-hour product critique and redesign sprint.'),
    make(id: 106, name: 'HackMEC', icon: 'assets/images/multiverse_bg_light.jpg', type: 'competition', category: 'CS-Tech', venue: 'Innovation Hub', day: 3, at: d3.add(const Duration(hours: 10, minutes: 30)), prize: 50000, team: true, about: '24-hour product build sprint.'),
    make(id: 120, name: 'CTF Finals', icon: 'assets/images/cyberquest.png', type: 'competition', category: 'CS-Tech', venue: 'CS Seminar Hall', day: 3, at: d3.add(const Duration(hours: 12, minutes: 0)), prize: 20000, team: true, about: 'Live attack-defense security finale.'),
    make(id: 121, name: 'Game Forge', icon: 'assets/images/bts.png', type: 'workshop', category: 'Workshops', venue: 'EC Lab 3', day: 3, at: d3.add(const Duration(hours: 13, minutes: 30)), about: 'Build a playable 2D platformer in 2 hours.'),
    make(id: 122, name: 'Debate Arena', icon: 'assets/images/remap.png', type: 'competition', category: 'Non-Tech', venue: 'Mini Auditorium', day: 3, at: d3.add(const Duration(hours: 15, minutes: 0)), prize: 5000, about: 'Parliamentary style tech policy debate.'),
    make(id: 123, name: 'Keynote X', icon: 'assets/images/multiverse_bg_light.jpg', type: 'talk', category: 'Talks', venue: 'Main Auditorium, MEC', day: 3, at: d3.add(const Duration(hours: 16, minutes: 30)), reg: false, about: 'Closing keynote on future engineering.'),
    make(id: 124, name: 'Closing Night', icon: 'assets/images/blindinglights.png', type: 'proshow', category: 'General', venue: 'Open Air Stage', day: 3, at: d3.add(const Duration(hours: 18, minutes: 30)), reg: false, about: 'Awards, fireworks, and finale concert.'),
  ];
}
