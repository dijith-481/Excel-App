import 'package:excelapp2025/core/widgets/predictive_back_wrapper.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:excelapp2025/features/event_detail/data/repository/team_result_repo.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens the frosted Multiverse **Team Registration** sheet following `DESIGN.md`:
/// - `Create Team` | `Join Team` swipeable pill switcher
/// - Creates a new team via `POST /api/Team` then registers with `POST /api/registration`
/// - Or joins/switches an existing team by ID via `POST /api/registration` / `PUT /api/registration/team`
Future<void> showTeamRegistrationSheet(
  BuildContext context, {
  required int eventId,
  required String eventName,
  required Color accent,
  bool isAlreadyRegistered = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.24),
    builder: (sheetCtx) => PredictiveBackWrapper(
      style: PredictiveBackStyle.sheet,
      onBack: () => Navigator.of(sheetCtx).pop(),
      child: _TeamRegistrationSheet(
        eventId: eventId,
        eventName: eventName,
        accent: accent,
        isAlreadyRegistered: isAlreadyRegistered,
      ),
    ),
  );
}

class _TeamRegistrationSheet extends StatefulWidget {
  final int eventId;
  final String eventName;
  final Color accent;
  final bool isAlreadyRegistered;

  const _TeamRegistrationSheet({
    required this.eventId,
    required this.eventName,
    required this.accent,
    required this.isAlreadyRegistered,
  });

  @override
  State<_TeamRegistrationSheet> createState() => _TeamRegistrationSheetState();
}

class _TeamRegistrationSheetState extends State<_TeamRegistrationSheet> {
  final _teamNameController = TextEditingController();
  final _teamIdController = TextEditingController();
  final _ambassadorController = TextEditingController();
  int _mode = 0; // 0 = Create, 1 = Join/Switch
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _teamNameController.dispose();
    _teamIdController.dispose();
    _ambassadorController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(
    ColorScheme scheme, {
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20, color: widget.accent.withValues(alpha: 0.85)),
      labelStyle: ExcelTypography.bodyMd(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
      ).copyWith(fontSize: 14),
      floatingLabelStyle: ExcelTypography.labelSm(
        color: widget.accent,
      ).copyWith(fontSize: 12, fontWeight: FontWeight.w700),
      hintStyle: ExcelTypography.bodyMd(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.42),
      ).copyWith(fontSize: 14),
      filled: true,
      fillColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF26242E).withValues(alpha: 0.88)
          : Colors.white.withValues(alpha: 0.82),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: Colors.black.withValues(alpha: 0.14),
          width: 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: widget.accent, width: 1.5),
      ),
    );
  }

  String _friendlyError(Object err) {
    final raw = err.toString().toLowerCase();
    if (raw.contains('team name already taken')) {
      return 'That team name is already taken. Try a different name.';
    }
    if (raw.contains('registration closed')) {
      return 'Registrations are currently closed for this event.';
    }
    if (raw.contains('already registered')) {
      return 'You are already registered for this event.';
    }
    if (raw.contains('team is full')) {
      return 'This team is already full.';
    }
    if (raw.contains('team id is invalid') || raw.contains('invalid team')) {
      return 'Invalid team code. Please double-check the Team ID and try again.';
    }
    if (raw.contains('ambassador') || raw.contains('referral')) {
      return 'That referral code is invalid or inactive.';
    }
    if (raw.contains('complete profile')) {
      return 'Please complete your profile before registering.';
    }
    if (raw.contains('401') || raw.contains('unauthorized')) {
      return 'Your session expired. Please sign in again.';
    }
    if (raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('timeout')) {
      return 'No internet connection. Check your network and try again.';
    }
    return 'Something went wrong. Please try again.';
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _error = null;
      _submitting = true;
    });
    HapticFeedback.mediumImpact();

    try {
      final ambassador = _ambassadorController.text.trim();
      int resolvedTeamId;
      String successMessage;

      if (_mode == 0) {
        final name = _teamNameController.text.trim();
        if (name.isEmpty) {
          setState(() {
            _error = 'Enter a team name.';
            _submitting = false;
          });
          return;
        }
        final team = await TeamResultRepo.createTeam(
          eventId: widget.eventId,
          name: name,
          ambassadorCode: ambassador,
        );
        resolvedTeamId = team.id;
        successMessage = 'Team "${team.name}" created (ID: ${team.id})!';
      } else {
        final parsed = int.tryParse(_teamIdController.text.trim());
        if (parsed == null || parsed <= 0) {
          setState(() {
            _error = 'Enter a valid numeric Team ID.';
            _submitting = false;
          });
          return;
        }
        resolvedTeamId = parsed;
        successMessage = widget.isAlreadyRegistered
            ? 'Switched to Team #$parsed!'
            : 'Joined Team #$parsed!';
      }

      if (widget.isAlreadyRegistered) {
        await TeamResultRepo.changeTeam(
          eventId: widget.eventId,
          teamId: resolvedTeamId,
          ambassadorCode: ambassador,
        );
      } else {
        await TeamResultRepo.registerWithTeam(
          eventId: widget.eventId,
          teamId: resolvedTeamId,
          ambassadorCode: ambassador,
        );
      }

      if (!mounted) return;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('event_${widget.eventId}_teamId', resolvedTeamId);
      } catch (_) {}
      context.read<ProfileBloc>().add(LoadProfileData());
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1F1C26),
          shape: const StadiumBorder(),
          content: Text(
            successMessage,
            style: ExcelTypography.labelSm(color: Colors.white),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _friendlyError(e);
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardBottom),
      child: FrostedGlassContainer(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
        blurSigma: 36,
        color: scheme.surface.withValues(alpha: 0.94),
        borderWidth: 1.0,
        borderColor: Colors.white.withValues(alpha: 0.90),
        padding: EdgeInsets.fromLTRB(
          ExcelSpacing.pageMargin,
          12,
          ExcelSpacing.pageMargin,
          bottomPad + 20,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: widget.accent.withValues(alpha: 0.34),
                    borderRadius: ExcelRadius.pill,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.isAlreadyRegistered
                    ? 'MANAGE TEAM'
                    : 'TEAM REGISTRATION',
                style: ExcelTypography.flex(
                  fontSize: 24,
                  wght: 920,
                  wdth: 114,
                  rond: 100,
                  slnt: -6,
                  letterSpacing: -0.8,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.eventName,
                style: ExcelTypography.labelSm(
                  color: widget.accent,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),

              // Swipeable Create | Join pill switcher
              Container(
                height: 44,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: ExcelRadius.pill,
                  color: (Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF2A2931)
                          : const Color(0xFFDDD4E2))
                      .withValues(alpha: 0.88),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: Theme.of(context).brightness == Brightness.dark
                          ? 0.12
                          : 0.90,
                    ),
                    width: 1.0,
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final half = constraints.maxWidth / 2;
                    void selectByX(double dx) {
                      final idx = dx < half ? 0 : 1;
                      if (idx != _mode) {
                        HapticFeedback.selectionClick();
                        FocusManager.instance.primaryFocus?.unfocus();
                        setState(() {
                          _mode = idx;
                          _error = null;
                        });
                      }
                    }

                    return GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onHorizontalDragStart: (d) =>
                          selectByX(d.localPosition.dx),
                      onHorizontalDragUpdate: (d) =>
                          selectByX(d.localPosition.dx),
                      child: Stack(
                        children: [
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 240),
                            curve: ExcelMotion.easeOut,
                            left: _mode * half,
                            top: 0,
                            bottom: 0,
                            width: half,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: widget.accent,
                                borderRadius: ExcelRadius.pill,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              _tabItem('Create Team', 0),
                              _tabItem(
                                widget.isAlreadyRegistered
                                    ? 'Switch Team'
                                    : 'Join Team',
                                1,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              if (_mode == 0)
                TextField(
                  key: const ValueKey('team-name-field'),
                  controller: _teamNameController,
                  keyboardType: TextInputType.text,
                  textCapitalization: TextCapitalization.words,
                  style: ExcelTypography.bodyMd(color: scheme.onSurface),
                  decoration: _inputDecoration(
                    scheme,
                    label: 'Team Name',
                    hint: 'e.g. Multiverse Builders',
                    icon: Icons.groups_rounded,
                  ),
                )
              else
                TextField(
                  key: const ValueKey('team-id-field'),
                  controller: _teamIdController,
                  keyboardType: TextInputType.number,
                  style: ExcelTypography.bodyMd(color: scheme.onSurface),
                  decoration: _inputDecoration(
                    scheme,
                    label: 'Team ID',
                    hint: 'Enter numeric team ID from your captain',
                    icon: Icons.tag_rounded,
                  ),
                ),

              const SizedBox(height: 12),
              TextField(
                controller: _ambassadorController,
                style: ExcelTypography.bodyMd(color: scheme.onSurface),
                decoration: _inputDecoration(
                  scheme,
                  label: 'Referral / CA Code (optional)',
                  hint: 'Leave blank if none',
                  icon: Icons.confirmation_number_outlined,
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: ExcelTypography.labelSm(color: scheme.error),
                ),
              ],

              const SizedBox(height: 18),
              Material(
                color: widget.accent,
                borderRadius: ExcelRadius.pill,
                child: InkWell(
                  borderRadius: ExcelRadius.pill,
                  onTap: _submitting ? null : _submit,
                  child: SizedBox(
                    height: 54,
                    width: double.infinity,
                    child: Center(
                      child: _submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _mode == 0
                                  ? 'Create & Register'
                                  : (widget.isAlreadyRegistered
                                      ? 'Switch Team'
                                      : 'Join & Register'),
                              style: ExcelTypography.flex(
                                fontSize: 16.5,
                                wght: 860,
                                wdth: 106,
                                rond: 95,
                                slnt: -3,
                                color: Colors.white,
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
    );
  }

  Widget _tabItem(String label, int index) {
    final active = _mode == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() {
            _mode = index;
            _error = null;
          });
        },
        child: Center(
          child: Text(
            label,
            style: ExcelTypography.labelSm(
              color: active ? Colors.white : context.excelColors.onSurface,
            ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
