import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/excel_ambient_background.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:excelapp2025/features/profile/view/create_acc_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ShowProfileView extends StatefulWidget {
  const ShowProfileView({super.key});

  @override
  State<ShowProfileView> createState() => _ShowProfileViewState();
}

class _ShowProfileViewState extends State<ShowProfileView> {
  void _showQrModal(BuildContext context, String data, String name) {
    final scheme = context.excelColors;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.36),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: FrostedGlassContainer(
          borderRadius: BorderRadius.circular(32),
          blurSigma: 40,
          color: scheme.surface.withValues(alpha: 0.90),
          borderWidth: 1.0,
          borderColor: Colors.white.withValues(alpha: 0.90),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'EXCEL 2026 PASS',
                style: ExcelTypography.flex(
                  fontSize: 20,
                  wght: 900,
                  wdth: 112,
                  rond: 100,
                  slnt: -5,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                style: ExcelTypography.bodyMd(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: QrImageView(
                  data: data,
                  version: QrVersions.auto,
                  size: 210,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 18),
              Material(
                color: scheme.primary,
                borderRadius: ExcelRadius.pill,
                child: InkWell(
                  borderRadius: ExcelRadius.pill,
                  onTap: () => Navigator.of(context).pop(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    child: Text(
                      'Done',
                      style: ExcelTypography.labelLg(color: Colors.white),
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

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        if (state is! ProfileLoaded) {
          return Scaffold(
            backgroundColor: scheme.surface,
            body: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
              ),
            ),
          );
        }

        final profile = state.profileModel;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: ExcelAmbientBackground(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                ExcelSpacing.pageMargin,
                topPad + 12,
                ExcelSpacing.pageMargin,
                bottomPad + 32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Material(
                        color: Colors.white.withValues(alpha: 0.80),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.of(context).pop(),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: Icon(
                                Icons.chevron_left_rounded,
                                color: scheme.onSurface,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Material(
                            color: Colors.white.withValues(alpha: 0.80),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => _showQrModal(
                                context,
                                profile.id.toString(),
                                profile.name,
                              ),
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: Center(
                                  child: Icon(
                                    Icons.qr_code_rounded,
                                    color: scheme.primary,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Material(
                            color: scheme.primary,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => BlocProvider.value(
                                      value: context.read<ProfileBloc>(),
                                      child: const CreateAccScreen(
                                        mode: CreateAccMode.UPDATE,
                                      ),
                                    ),
                                  ),
                                );
                              },
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Center(
                                  child: Icon(
                                    Icons.edit_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // Avatar & funky name
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            scheme.primary,
                            const Color(0xFFFC5929),
                          ],
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 56,
                        backgroundColor: scheme.surface,
                        backgroundImage: NetworkImage(profile.picture),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    profile.name,
                    textAlign: TextAlign.center,
                    style: ExcelTypography.flex(
                      fontSize: 30,
                      wght: 920,
                      wdth: 110,
                      rond: 100,
                      slnt: -5,
                      letterSpacing: -0.9,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile.institutionName,
                    textAlign: TextAlign.center,
                    style: ExcelTypography.bodyMd(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Frosted detail tiles
                  Row(
                    children: [
                      Expanded(
                        child: DetailChips(
                          icon: Icons.person_outline_rounded,
                          title: 'Gender',
                          detail: profile.gender,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DetailChips(
                          icon: Icons.call_outlined,
                          title: 'Phone',
                          detail: profile.mobileNumber,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DetailChips(
                    icon: Icons.mail_outline_rounded,
                    title: 'Email',
                    detail: profile.email,
                  ),
                  const SizedBox(height: 10),
                  DetailChips(
                    icon: Icons.school_outlined,
                    title: 'Institution',
                    detail: profile.institutionName,
                  ),
                  const SizedBox(height: 22),

                  Material(
                    color: scheme.primary.withValues(alpha: 0.12),
                    borderRadius: ExcelRadius.pill,
                    child: InkWell(
                      borderRadius: ExcelRadius.pill,
                      onTap: () => _showQrModal(
                        context,
                        profile.id.toString(),
                        profile.name,
                      ),
                      child: SizedBox(
                        height: 54,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedQrCode,
                              color: scheme.primary,
                              size: 20,
                              strokeWidth: 2,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Show Excel 2026 Pass',
                              style: ExcelTypography.labelLg(
                                color: scheme.primary,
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
      },
    );
  }
}

class DetailChips extends StatelessWidget {
  const DetailChips({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.92),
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
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primary.withValues(alpha: 0.12),
            ),
            child: Icon(icon, color: scheme.primary, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: ExcelTypography.labelSm(
                    color: scheme.onSurfaceVariant,
                  ).copyWith(fontSize: 10.5),
                ),
                const SizedBox(height: 1),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ExcelTypography.flex(
                    fontSize: 14.5,
                    wght: 760,
                    wdth: 102,
                    rond: 70,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
