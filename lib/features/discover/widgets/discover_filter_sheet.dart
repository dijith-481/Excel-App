import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/features/discover/data/models/event_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Structured filter options applied from the Discover filter bottom sheet.
class DiscoverFilterOptions {
  final bool? isFree; // null = any, true = no prize pool/free, false = has prize pool
  final int minPrize; // 0 = any, else minimum prizeMoney
  final int? day; // null = any, 0 = Jan 15, 1 = Jan 16, 2 = Jan 17, 3 = Jan 18
  final bool? needsRegistration; // null = any, true = needs reg, false = open entry
  final bool hideEnded;
  final bool winnersOnly;
  final Set<String> selectedEventTypes; // normalized API eventType values
  final Set<String> selectedCategories; // normalized API category values

  const DiscoverFilterOptions({
    this.isFree,
    this.minPrize = 0,
    this.day,
    this.needsRegistration,
    this.hideEnded = false,
    this.winnersOnly = false,
    this.selectedEventTypes = const {},
    this.selectedCategories = const {},
  });

  static const DiscoverFilterOptions empty = DiscoverFilterOptions();

  bool get hasActiveFilters => activeCount > 0;

  int get activeCount {
    int count = 0;
    if (isFree != null) count++;
    if (minPrize > 0) count++;
    if (day != null) count++;
    if (needsRegistration != null) count++;
    if (hideEnded) count++;
    if (winnersOnly) count++;
    count += selectedEventTypes.length;
    count += selectedCategories.length;
    return count;
  }

  DiscoverFilterOptions copyWith({
    bool? isFree,
    bool clearIsFree = false,
    int? minPrize,
    int? day,
    bool clearDay = false,
    bool? needsRegistration,
    bool clearNeedsRegistration = false,
    bool? hideEnded,
    bool? winnersOnly,
    Set<String>? selectedEventTypes,
    Set<String>? selectedCategories,
  }) {
    return DiscoverFilterOptions(
      isFree: clearIsFree ? null : (isFree ?? this.isFree),
      minPrize: minPrize ?? this.minPrize,
      day: clearDay ? null : (day ?? this.day),
      needsRegistration: clearNeedsRegistration
          ? null
          : (needsRegistration ?? this.needsRegistration),
      hideEnded: hideEnded ?? this.hideEnded,
      winnersOnly: winnersOnly ?? this.winnersOnly,
      selectedEventTypes: selectedEventTypes ?? this.selectedEventTypes,
      selectedCategories: selectedCategories ?? this.selectedCategories,
    );
  }

  bool matches(EventModel e, {Set<int> resultsOutIds = const {}}) {
    if (isFree == true && e.hasPrizePool) return false;
    if (isFree == false && !e.hasPrizePool) return false;
    if (minPrize > 0 && (e.prizeMoney ?? 0) < minPrize) return false;
    if (day != null && e.day != day) return false;
    if (needsRegistration == true && !(e.needRegistration ?? false)) {
      return false;
    }
    if (needsRegistration == false && (e.needRegistration ?? false)) {
      return false;
    }
    if (hideEnded && e.isEnded) return false;
    if (winnersOnly && !resultsOutIds.contains(e.id)) return false;

    if (selectedEventTypes.isNotEmpty) {
      final t = e.eventType.toLowerCase().trim();
      if (!selectedEventTypes.contains(t)) return false;
    }
    if (selectedCategories.isNotEmpty) {
      final c = e.category.toLowerCase().trim();
      if (!selectedCategories.contains(c)) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DiscoverFilterOptions) return false;
    return isFree == other.isFree &&
        minPrize == other.minPrize &&
        day == other.day &&
        needsRegistration == other.needsRegistration &&
        hideEnded == other.hideEnded &&
        winnersOnly == other.winnersOnly &&
        _setEq(selectedEventTypes, other.selectedEventTypes) &&
        _setEq(selectedCategories, other.selectedCategories);
  }

  static bool _setEq(Set<String> a, Set<String> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    return a.containsAll(b);
  }

  @override
  int get hashCode => Object.hash(
        isFree,
        minPrize,
        day,
        needsRegistration,
        hideEnded,
        winnersOnly,
        Object.hashAllUnordered(selectedEventTypes),
        Object.hashAllUnordered(selectedCategories),
      );
}

/// Human-friendly label for raw backend `eventType` values.
String formatApiEventType(String raw) {
  switch (raw.toLowerCase().trim()) {
    case 'competition':
      return 'Competition';
    case 'workshop':
      return 'Workshop';
    case 'talk':
      return 'Talk';
    case 'general':
      return 'General';
    case 'conference':
      return 'Conference';
    default:
      final s = raw.replaceAll('_', ' ').replaceAll('-', ' ').trim();
      if (s.isEmpty) return 'Event';
      return s
          .split(RegExp(r'\s+'))
          .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' ');
  }
}

/// Human-friendly label for raw backend `category` values.
String formatApiCategory(String raw) {
  switch (raw.toLowerCase().trim()) {
    case 'cs_tech':
      return 'CS Tech';
    case 'general_tech':
      return 'Gen Tech';
    case 'non_tech':
      return 'Non Tech';
    case 'other':
      return 'Other';
    default:
      final s = raw.replaceAll('_', ' ').replaceAll('-', ' ').trim();
      if (s.isEmpty) return 'Other';
      return s
          .split(RegExp(r'\s+'))
          .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' ');
  }
}

/// M3 Expressive frosted bottom sheet for detailed event filtering.
class DiscoverFilterSheet extends StatefulWidget {
  final DiscoverFilterOptions initial;
  final List<EventModel> allEvents;
  final Set<int> resultsOutIds;
  final ValueChanged<DiscoverFilterOptions> onApply;

  const DiscoverFilterSheet({
    super.key,
    required this.initial,
    required this.allEvents,
    required this.resultsOutIds,
    required this.onApply,
  });

  @override
  State<DiscoverFilterSheet> createState() => _DiscoverFilterSheetState();
}

class _DiscoverFilterSheetState extends State<DiscoverFilterSheet> {
  late DiscoverFilterOptions _draft;
  late final List<String> _availableTypes;
  late final List<String> _availableCategories;
  late final List<int> _availableDays;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;

    final types = <String>{};
    final cats = <String>{};
    final days = <int>{};
    for (final e in widget.allEvents) {
      final t = e.eventType.toLowerCase().trim();
      final c = e.category.toLowerCase().trim();
      if (t.isNotEmpty) types.add(t);
      if (c.isNotEmpty) cats.add(c);
      if (e.day != null) days.add(e.day!);
    }
    _availableTypes = types.toList()..sort();
    _availableCategories = cats.toList()..sort();
    _availableDays = (days.isEmpty ? [0, 1, 2, 3] : days.toList())..sort();
  }

  int get _matchCount {
    int count = 0;
    for (final e in widget.allEvents) {
      if (_draft.matches(e, resultsOutIds: widget.resultsOutIds)) count++;
    }
    return count;
  }

  String _dayLabel(int day) {
    switch (day) {
      case 0:
        return 'Day 0 · Jan 15';
      case 1:
        return 'Day 1 · Jan 16';
      case 2:
        return 'Day 2 · Jan 17';
      case 3:
        return 'Day 3 · Jan 18';
      default:
        return 'Day $day';
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final count = _matchCount;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.84,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1822) : const Color(0xFFFBF8FD),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(
          color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
          width: 0.9,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.onSurfaceVariant.withValues(alpha: 0.28),
              borderRadius: ExcelRadius.pill,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
            child: Row(
              children: [
                Text(
                  'Filter Events',
                  style: ExcelTypography.flex(
                    fontSize: 22,
                    wght: 880,
                    wdth: 106,
                    rond: 90,
                    color: scheme.onSurface,
                  ),
                ),
                const Spacer(),
                if (_draft.hasActiveFilters)
                  TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _draft = DiscoverFilterOptions.empty);
                    },
                    child: Text(
                      'Reset',
                      style: ExcelTypography.labelSm(color: scheme.primary)
                          .copyWith(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle(scheme, 'Status & Entry'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip(
                        scheme: scheme,
                        isDark: isDark,
                        label: 'Hide Ended',
                        selected: _draft.hideEnded,
                        onTap: () => setState(
                          () => _draft =
                              _draft.copyWith(hideEnded: !_draft.hideEnded),
                        ),
                      ),
                      _chip(
                        scheme: scheme,
                        isDark: isDark,
                        label: 'Needs Registration',
                        selected: _draft.needsRegistration == true,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            needsRegistration: true,
                            clearNeedsRegistration:
                                _draft.needsRegistration == true,
                          ),
                        ),
                      ),
                      _chip(
                        scheme: scheme,
                        isDark: isDark,
                        label: 'Open Entry',
                        selected: _draft.needsRegistration == false,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            needsRegistration: false,
                            clearNeedsRegistration:
                                _draft.needsRegistration == false,
                          ),
                        ),
                      ),
                      _chip(
                        scheme: scheme,
                        isDark: isDark,
                        label: 'Winners Out',
                        icon: Icons.emoji_events_rounded,
                        selected: _draft.winnersOnly,
                        onTap: () => setState(
                          () => _draft =
                              _draft.copyWith(winnersOnly: !_draft.winnersOnly),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _sectionTitle(scheme, 'Prize Pool'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip(
                        scheme: scheme,
                        isDark: isDark,
                        label: 'Has Prize Pool',
                        selected: _draft.isFree == false,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            isFree: false,
                            clearIsFree: _draft.isFree == false,
                          ),
                        ),
                      ),
                      _chip(
                        scheme: scheme,
                        isDark: isDark,
                        label: 'Free / No Prize',
                        selected: _draft.isFree == true,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            isFree: true,
                            clearIsFree: _draft.isFree == true,
                            minPrize: _draft.isFree == true ? _draft.minPrize : 0,
                          ),
                        ),
                      ),
                      for (final amount in const [3000, 5000, 10000])
                        _chip(
                          scheme: scheme,
                          isDark: isDark,
                          label: '₹${amount ~/ 1000}K+',
                          selected: _draft.minPrize == amount,
                          onTap: () => setState(
                            () => _draft = _draft.copyWith(
                              minPrize: _draft.minPrize == amount ? 0 : amount,
                              clearIsFree: true,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _sectionTitle(scheme, 'Event Day'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _availableDays.map((d) {
                      final active = _draft.day == d;
                      return _chip(
                        scheme: scheme,
                        isDark: isDark,
                        label: _dayLabel(d),
                        selected: active,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            day: d,
                            clearDay: active,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (_availableTypes.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _sectionTitle(scheme, 'Event Type'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _availableTypes.map((type) {
                        final active = _draft.selectedEventTypes.contains(type);
                        return _chip(
                          scheme: scheme,
                          isDark: isDark,
                          label: formatApiEventType(type),
                          selected: active,
                          onTap: () {
                            final next =
                                Set<String>.from(_draft.selectedEventTypes);
                            if (active) {
                              next.remove(type);
                            } else {
                              next.add(type);
                            }
                            setState(
                              () => _draft =
                                  _draft.copyWith(selectedEventTypes: next),
                            );
                          },
                        );
                      }).toList(),
                    ),
                  ],
                  if (_availableCategories.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _sectionTitle(scheme, 'Category'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _availableCategories.map((cat) {
                        final active = _draft.selectedCategories.contains(cat);
                        return _chip(
                          scheme: scheme,
                          isDark: isDark,
                          label: formatApiCategory(cat),
                          selected: active,
                          onTap: () {
                            final next =
                                Set<String>.from(_draft.selectedCategories);
                            if (active) {
                              next.remove(cat);
                            } else {
                              next.add(cat);
                            }
                            setState(
                              () => _draft =
                                  _draft.copyWith(selectedCategories: next),
                            );
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPad + 14),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.primary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  widget.onApply(_draft);
                  Navigator.of(context).pop();
                },
                child: Text(
                  'Show $count ${count == 1 ? 'event' : 'events'}',
                  style: ExcelTypography.flex(
                    fontSize: 15.5,
                    wght: 780,
                    wdth: 102,
                    rond: 90,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(ColorScheme scheme, String text) {
    return Text(
      text,
      style: ExcelTypography.labelSm(
        color: scheme.onSurfaceVariant,
      ).copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.2,
      ),
    );
  }

  Widget _chip({
    required ColorScheme scheme,
    required bool isDark,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: ExcelMotion.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary
              : (isDark ? const Color(0xFF282532) : const Color(0xFFEDE6F2)),
          borderRadius: ExcelRadius.pill,
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.22)
                : (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? Colors.white : scheme.primary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: ExcelTypography.labelSm(
                color: selected ? Colors.white : scheme.onSurface,
              ).copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
