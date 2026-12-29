import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/services/notification_service.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/excel_ambient_background.dart';
import 'package:excelapp2025/core/widgets/excel_monochrome_loader.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:excelapp2025/features/discover/bloc/discover_bloc.dart';
import 'package:excelapp2025/features/discover/bloc/discover_state.dart';
import 'package:excelapp2025/features/event_detail/view/event_detail_screen.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

/// 2-step expandable frosted-glass Notifications bottom sheet showing live
/// **winner alerts** for the user's Registered & Liked events.
Widget notificationsModal(BuildContext context) {
  final scheme = context.excelColors;
  final surfaces = context.excelSurfaces;
  final bottomPad = MediaQuery.paddingOf(context).bottom;

  return DraggableScrollableSheet(
    initialChildSize: 0.50,
    minChildSize: 0.34,
    maxChildSize: 0.90,
    snap: true,
    snapSizes: const [0.50, 0.90],
    expand: false,
    builder: (context, scrollController) {
      return FrostedGlassContainer(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
        blurSigma: 40,
        color: scheme.surface.withValues(alpha: 0.48),
        borderWidth: 1.0,
        borderColor: surfaces.glassCardBorder,
        padding: EdgeInsets.fromLTRB(
          ExcelSpacing.pageMargin,
          12,
          ExcelSpacing.pageMargin,
          bottomPad + ExcelSpacing.lg,
        ),
        child: _WinnerNotificationsFeed(scrollController: scrollController),
      );
    },
  );
}

class _WinnerNotificationsFeed extends StatefulWidget {
  final ScrollController? scrollController;

  const _WinnerNotificationsFeed({this.scrollController});

  @override
  State<_WinnerNotificationsFeed> createState() =>
      _WinnerNotificationsFeedState();
}

class _WinnerNotificationsFeedState extends State<_WinnerNotificationsFeed> {
  Future<List<WinnerAlert>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<List<WinnerAlert>> _load() async {
    final profileState = context.read<ProfileBloc>().state;
    final favIds = context.read<FavoritesBloc>().state.favoriteIds;
    final discoverState = context.read<DiscoverBloc>().state;

    final registeredIds = <int>{};
    final namesById = <int, String>{};
    if (profileState is ProfileLoaded) {
      for (final e in profileState.profileModel.registeredEvents) {
        registeredIds.add(e.id);
        namesById[e.id] = e.name;
      }
    }
    if (discoverState is DiscoverLoaded) {
      for (final e in discoverState.events) {
        namesById[e.id] = e.name;
      }
    }

    final alerts = await NotificationService.fetchWinnerAlerts(
      eventNamesById: namesById,
      registeredIds: registeredIds,
      likedIds: favIds,
    );
    if (alerts.isNotEmpty) {
      NotificationService.markAllSeen(alerts.map((a) => a.eventId));
      return alerts;
    }
    if (kDebugMode) {
      return const [
        WinnerAlert(
          eventId: 34,
          eventName: 'Reverse Coding',
          summary: '1st: Team ByteForce · 2nd: NullPointers · 3rd: SegFault',
          isRegistered: true,
          isLiked: true,
          isUnread: true,
        ),
        WinnerAlert(
          eventId: 12,
          eventName: 'CyberQuest',
          summary: '1st: ZeroDay Crew · 2nd: Kernel Panic · 3rd: CipherX',
          isRegistered: false,
          isLiked: true,
          isUnread: true,
        ),
        WinnerAlert(
          eventId: 19,
          eventName: 'Hack for Tomorrow',
          summary: 'Finalist shortlist published — check the event podium.',
          isRegistered: true,
          isLiked: false,
          isUnread: false,
        ),
      ];
    }
    return alerts;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;

    return FutureBuilder<List<WinnerAlert>>(
      future: _future,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final alerts = snapshot.data ?? const <WinnerAlert>[];

        return CustomScrollView(
          controller: widget.scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.30),
                        borderRadius: ExcelRadius.pill,
                      ),
                    ),
                  ),
                  const SizedBox(height: ExcelSpacing.lg),
                  Text(
                    'Notifications',
                    style: ExcelTypography.flex(
                      fontSize: 28,
                      wght: 860,
                      wdth: 108,
                      rond: 85,
                      slnt: -3,
                      letterSpacing: -0.9,
                      height: 1.05,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Winner lists for your registered & liked events',
                    style: ExcelTypography.bodySm(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
            if (loading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: ExcelMonochromeLoader(
                    size: 56,
                    color: scheme.primary,
                  ),
                ),
              )
            else if (alerts.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.notifications_rounded,
                        color: scheme.primary,
                        size: 56,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'ALL CAUGHT UP',
                        textAlign: TextAlign.center,
                        style: ExcelTypography.flex(
                          fontSize: 28,
                          wght: 920,
                          wdth: 118,
                          rond: 100,
                          slnt: -6,
                          letterSpacing: -1.0,
                          height: 1.0,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No winner announcements yet.\nResults for your registered & liked events will land here.',
                        textAlign: TextAlign.center,
                        style: ExcelTypography.bodyMd(
                          color: scheme.onSurfaceVariant,
                        ).copyWith(height: 1.45),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverList.separated(
                itemCount: alerts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final alert = alerts[index];
                  final isDark =
                      Theme.of(context).brightness == Brightness.dark;
                  return Material(
                    color: (isDark ? const Color(0xFF24222B) : Colors.white)
                        .withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          PageRouteBuilder<void>(
                            opaque: false,
                            transitionDuration:
                                const Duration(milliseconds: 420),
                            reverseTransitionDuration:
                                const Duration(milliseconds: 420),
                            pageBuilder: (_, anim, __) => EventDetailScreen(
                              eventId: alert.eventId,
                              routeAnimation: anim,
                            ),
                            transitionsBuilder: (_, __, ___, child) => child,
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: alert.isUnread
                                ? scheme.primary.withValues(alpha: 0.42)
                                : (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white
                                        : Colors.black)
                                    .withValues(alpha: 0.10),
                            width: 0.9,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: scheme.primary.withValues(alpha: 0.12),
                              ),
                              child: Icon(
                                Icons.emoji_events_rounded,
                                color: scheme.primary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${alert.eventName} Winners',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: ExcelTypography.flex(
                                            fontSize: 15,
                                            wght: 840,
                                            wdth: 104,
                                            rond: 85,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      if (alert.isUnread)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: scheme.primary,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    alert.summary,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: ExcelTypography.bodySm(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      if (alert.isRegistered)
                                        _badge('Registered', scheme.primary),
                                      if (alert.isLiked)
                                        _badge('Liked', ExcelColors.brandCoral),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: ExcelRadius.pill,
      ),
      child: Text(
        text,
        style: ExcelTypography.labelSm(color: color)
            .copyWith(fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    final topPad = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: ExcelAmbientBackground(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            ExcelSpacing.pageMargin,
            topPad + 12,
            ExcelSpacing.pageMargin,
            0,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Material(
                    color: surfaces.glassNavBackground,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 42,
                        height: 42,
                        child: Center(
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowLeft01,
                            color: scheme.onSurface,
                            size: 20,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'Notifications',
                    style: ExcelTypography.flex(
                      fontSize: 24,
                      wght: 860,
                      wdth: 108,
                      rond: 85,
                      slnt: -3,
                      letterSpacing: -0.7,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Expanded(child: _WinnerNotificationsFeed()),
            ],
          ),
        ),
      ),
    );
  }
}
