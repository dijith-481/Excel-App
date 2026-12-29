import 'dart:ui';

import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Shows a frosted QR modal encoding the canonical `excelmec.org` event / team link.
///
/// Link format:
/// - Individual / general event: `https://excelmec.org/events/<eventId>`
/// - Team invite (when registered in a team): `https://excelmec.org/events/<eventId>?teamCode=<teamId>`
void showEventQrDialog(
  BuildContext context, {
  required int eventId,
  required String eventName,
  required Color accent,
  String? teamCode,
}) {
  final hasTeam = teamCode != null && teamCode.trim().isNotEmpty;
  final url = hasTeam
      ? 'https://excelmec.org/events/$eventId?teamCode=${teamCode.trim()}'
      : 'https://excelmec.org/events/$eventId';

  showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (dialogCtx) => PredictiveBackWrapper(
      style: PredictiveBackStyle.dialog,
      onBack: () => Navigator.of(dialogCtx).pop(),
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: _EventQrCard(
          eventId: eventId,
          eventName: eventName,
          accent: accent,
          teamCode: hasTeam ? teamCode.trim() : null,
          url: url,
        ),
      ),
    ),
  );
}

class _EventQrCard extends StatefulWidget {
  final int eventId;
  final String eventName;
  final Color accent;
  final String? teamCode;
  final String url;

  const _EventQrCard({
    required this.eventId,
    required this.eventName,
    required this.accent,
    required this.url,
    this.teamCode,
  });

  @override
  State<_EventQrCard> createState() => _EventQrCardState();
}

class _EventQrCardState extends State<_EventQrCard> {
  bool _copied = false;

  void _copyLink() {
    Clipboard.setData(ClipboardData(text: widget.url));
    HapticFeedback.lightImpact();
    setState(() => _copied = true);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            color: (isDark ? const Color(0xFF1D1B26) : Colors.white)
                .withValues(alpha: isDark ? 0.86 : 0.92),
            border: Border.all(
              color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.88),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
                blurRadius: 32,
                offset: const Offset(0, 14),
                spreadRadius: -6,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.teamCode != null
                              ? 'TEAM INVITE QR'
                              : 'EVENT QR',
                          style: ExcelTypography.labelSm(
                            color: widget.accent,
                          ).copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.eventName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ExcelTypography.flex(
                            fontSize: 22,
                            wght: 920,
                            wdth: 110,
                            rond: 100,
                            slnt: -5,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: HugeIcon(
                      icon: HugeIcons.strokeRoundedCancel01,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                      strokeWidth: 2.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Always pure white behind QR for reliable camera scanning
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: widget.accent.withValues(alpha: 0.18),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                      spreadRadius: -6,
                    ),
                  ],
                ),
                child: QrImageView(
                  data: widget.url,
                  version: QrVersions.auto,
                  size: 196,
                  eyeStyle: QrEyeStyle(
                    eyeShape: QrEyeShape.circle,
                    color: widget.accent,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.circle,
                    color: Color(0xFF14121A),
                  ),
                ),
              ),
              if (widget.teamCode != null &&
                  widget.teamCode!.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white : Colors.black)
                        .withValues(alpha: 0.06),
                    borderRadius: ExcelRadius.pill,
                  ),
                  child: Text(
                    'TEAM ${widget.teamCode!.trim()}',
                    style: ExcelTypography.labelSm(
                      color: scheme.onSurface,
                    ).copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Material(
                color: _copied ? ExcelColors.success : widget.accent,
                borderRadius: ExcelRadius.pill,
                child: InkWell(
                  borderRadius: ExcelRadius.pill,
                  onTap: _copyLink,
                  child: SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        HugeIcon(
                          icon: _copied
                              ? HugeIcons.strokeRoundedTick02
                              : HugeIcons.strokeRoundedCopy01,
                          size: 18,
                          color: Colors.white,
                          strokeWidth: 2.2,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _copied ? 'Link Copied' : 'Copy Registration Link',
                          style: ExcelTypography.flex(
                            fontSize: 14.5,
                            wght: 820,
                            wdth: 106,
                            rond: 90,
                            color: Colors.white,
                          ),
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
    );
  }
}
