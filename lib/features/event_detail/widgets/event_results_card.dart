import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/features/event_detail/data/models/team_result_models.dart';
import 'package:flutter/material.dart';

/// Compact frosted **Winners / Results** podium card displayed inside
/// `EventDetailScreen` whenever `GET /api/Result/event/{eventId}` returns winners.
class EventResultsCard extends StatelessWidget {
  final EventResultsResponse data;
  final Color accent;

  const EventResultsCard({
    super.key,
    required this.data,
    required this.accent,
  });

  Color _medalColor(int pos) {
    switch (pos) {
      case 1:
        return const Color(0xFFD97706); // Gold
      case 2:
        return const Color(0xFF64748B); // Silver
      case 3:
        return const Color(0xFFB45309); // Bronze
      default:
        return accent;
    }
  }

  String _posLabel(int pos) {
    switch (pos) {
      case 1:
        return '1ST';
      case 2:
        return '2ND';
      case 3:
        return '3RD';
      default:
        return '#$pos';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF201F26).withValues(alpha: 0.90)
            : Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accent.withValues(alpha: 0.18),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F1228).withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.emoji_events_rounded, color: accent, size: 19),
              const SizedBox(width: 7),
              Text(
                'WINNERS',
                style: ExcelTypography.flex(
                  fontSize: 15,
                  wght: 920,
                  wdth: 112,
                  rond: 100,
                  slnt: -5,
                  color: scheme.onSurface,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: ExcelRadius.pill,
                ),
                child: Text(
                  data.isTeam ? 'Team' : 'Individual',
                  style: ExcelTypography.labelSm(color: accent)
                      .copyWith(fontSize: 10.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...data.results.map((item) {
            final medal = _medalColor(item.position);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 30,
                    decoration: BoxDecoration(
                      color: medal.withValues(alpha: 0.14),
                      borderRadius: ExcelRadius.pill,
                    ),
                    child: Center(
                      child: Text(
                        _posLabel(item.position),
                        style: ExcelTypography.labelSm(color: medal).copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ExcelTypography.flex(
                            fontSize: 14.5,
                            wght: 800,
                            wdth: 104,
                            rond: 80,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (item.teamMembers.trim().isNotEmpty)
                          Text(
                            item.teamMembers.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ExcelTypography.bodySm(
                              color: scheme.onSurfaceVariant,
                            ).copyWith(fontSize: 11.5),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
