# Excel 2026 — Multiverse Design System (`DESIGN.md`)

> Single source of truth for visual language, typography, motion, layout, and component rules across **Excel 2026** (porcelain frosted-white light mode `#FCF8FF` + deep obsidian dark mode `#14121A`).

---

## 1. Core Principles
- **Translucent editorial minimalism**: Every screen breathes over the shared `ExcelAmbientBackground` — never stack heavy opaque dark cards or per-card `BackdropFilter`s inside scrolling lists.
- **One font family everywhere**: Exclusively **Google Sans Flex** (`assets/fonts/GoogleSansFlex.ttf`), using live variable-font axes (`wght`, `wdth`, `ROND`, `opsz`, `slnt`) for expressive hierarchy. Never import `Mulish` or other legacy fonts.
- **Concentric geometry**: Nested corner radii step down cleanly (`inner = outer - padding`). Pills use `ExcelRadius.pill` (`9999`).
- **120fps on mid/low-end Android**: Keep `BackdropFilter` strictly on floating chrome/modals (nav dock, sheets, overlays). Cards and chips use translucent tinted fills + crisp `0.8–1.0px` borders + `RepaintBoundary`.
- **Android-first native polish**: Material 3 monochrome animated splash (`values-v31`), predictive back (`PredictiveBackPageTransitionsBuilder` + `PredictiveBackWrapper`), edge-to-edge layout, `resizeToAvoidBottomInset: false` on screens with ambient backgrounds.

---

## 2. Color Tokens (`lib/core/theme/excel_tokens.dart`)

### Brand Anchors
| Token | Hex | Usage |
|---|---|---|
| `ExcelColors.brandMagenta` | `#C2185B` | Primary brand anchor, Competitions accent |
| `ExcelColors.lightScheme.primary` | `#C81D5E` | Active pills, CTAs, focus borders |
| `ExcelColors.brandCoral` | `#E64A19` | Proshows / General accent, live rings |
| `ExcelColors.brandTeal` | `#006978` | Workshops accent |
| Violet (category accent) | `#5B35B5` | Talks accent |
| `ExcelColors.success` | `#16A34A` | Registered / starred story rings |

### Surfaces
- **Light (`ExcelColors.lightScheme`)**: Porcelain white `#FCF8FF` base, soft lavender-white containers (`#F6F2FC` → `#E5E1EB`), ink `#1C1B22`, muted ink `#594045`.
- **Dark (`ExcelColors.darkScheme`)**: Deep obsidian `#14121A` (never pure `#000000`), ink `#E5E1EB`.
- **Frosted chrome**: `Color(0xFFDDD4E2).withValues(alpha: 0.72–0.90)` with `Colors.white.withValues(alpha: 0.88–0.92)` rim border.

### Do / Don't
- ✅ Use `context.excelColors` and `context.excelSurfaces` theme extensions.
- ✅ Keep `accent` consistent per event via `eventAccentColor(event)`.
- ❌ Never hardcode legacy 2025 rust/maroon (`#691701`, `#AA691700`) or dark scrims over old PNG backgrounds (`profile_background.png`, `welcome_background.png`).

---

## 3. Typography (`lib/core/theme/excel_typography.dart`)

Use `ExcelTypography.flex(...)` or semantic roles:

| Role | Size | `wght` | `wdth` | `ROND` | `slnt` | Usage |
|---|---|---|---|---|---|---|
| Hero / Sign-In Display | `40–56` | `900–960` | `112–122` | `100` | `-9 to -10` | `SIGN IN / WITH GOOGLE`, `COMPLETE / YOUR PROFILE` |
| Empty States | `28` | `940` | `118` | `100` | `-8` | `NO REGISTERED / EVENTS`, `NO LIKED / EVENTS` |
| `displayLg` | `32` | `800` | `115` | `100` | `0` | Page titles |
| `headlineMd` | `22` | `700` | `102` | `45` | `0` | Card / sheet headlines |
| `titleMd` | `16` | `600` | `100` | `20` | `0` | Section titles |
| `bodyMd` / `bodySm` | `14 / 13` | `400` | `100` | `0` | `0` | Body copy |
| `labelLg / Md / Sm` | `14 / 12 / 11.5` | `600` | `100–106` | `25–40` | `0` | Chips, pills, metadata (`tabularNums: true` for dates/times/prizes) |

---

## 4. Spacing & Radii
- **4px base unit**: `xs: 4`, `sm: 8`, `md: 16`, `lg: 24`, `xl: 32`, `section: 40`.
- **Page horizontal margin**: `ExcelSpacing.pageMargin` (`20px`).
- **Floating nav clearance**: `bottomPad + 96–108px` on every scrollable list.
- **Radii**: `sm: 8`, `md: 16`, `lg: 20`, `xl: 24`, `xxl: 32`, `pill: 9999`.
- **Concentric example (`DiscoverCard`)**: outer card `28px`, padding `12px` → thumbnail `16px`.

---

## 5. Motion & Gestures (`ExcelMotion`)
- **Primary curve**: `ExcelMotion.easeOut = Cubic(0.22, 1.0, 0.36, 1.0)`.
- **State changes**: `140ms`; **surface enter**: `280ms`; **exit**: `180ms`; **spring morph**: `380ms`.
- **Predictive Back (Android 14+)**:
  - `android:enableOnBackInvokedCallback="true"` in `AndroidManifest.xml`.
  - `PredictiveBackPageTransitionsBuilder()` in `ExcelTheme` for `MaterialPageRoute`.
  - `PredictiveBackWrapper` (`lib/core/widgets/predictive_back_wrapper.dart`) for all custom `PageRouteBuilder` overlays (`EventDetailScreen`, `ExcelLegacyOverlay`, `DeveloperCreditsSheet`).
- **Card Swipes (`DiscoverCard`, `CalendarCard`)**:
  - **Swipe LEFT** → Like / Unlike (bloom on like, broken-heart shrink-out on unlike; **no floating toast/SnackBar**).
  - **Swipe RIGHT** → Open / Register Event Detail.
  - Threshold: `92px` drag or `820 px/s` velocity. Only render reveal layers when `_dragX.abs() > 1.5 || _isBlooming`.
- **Marquee (`MarqueeText` / `MarqueeText.rich`)**:
  - Strictly constant `22 px/s` linear velocity — **no upper duration clamp** and no `easeInOut`.
  - Holds `2.4s` at start, `1.8s` at end, gently fades out → resets to `0` → fades back in.
  - Automatically resets silently to `0` when the parent `Scrollable` scrolls.

---

## 6. Navigation & Core Screens
- **Split Floating Dock** (`MainNavigationScreen`):
  - Left: `52px` frosted glass 4-tab pill (**Home · Explore · Schedule · You**) with solid filled active icons, sliding highlight pill, and horizontal drag scrubbing.
  - Right: `68px` solid primary circular **Excel 2026** emblem button (opens `ExcelLegacyOverlay` → `DeveloperCreditsSheet`).
  - **Tab state preservation**: `AutomaticKeepAliveClientMixin` keeps the active Reel, scroll position, and profile state when switching tabs; double-tapping **Home** resets to page `0`.
  - **Keyboard safety**: `FocusManager.instance.primaryFocus?.unfocus()` on every tab switch.
- **Home (`HomeContent`)**: 3-stop vertical `PageView` (Centered Hero → Card View → Fullscreen Reels with subtle `9s` Ken Burns drift). Slow blur→unblur post-onboarding entrance on logo & title.
- **Explore (`DiscoverScreen`)**: Shrinking scroll-linked top search bar + notification bell, filter chip strip aligned to exact search+bell width (`All | Liked | Registered | categories`), `fuzzywuzzy` fuzzy search (Enter opens first match, keeps query with keyboard closed), proportional `[2:3:4]` bottom switcher (`All | Events | Competitions`).
- **Schedule (`CalendarScreen`)**: Shares Explore's search/bell/chip architecture + vertical time rail + compact pill `CalendarCard` + bottom `All | Day 1/Today | Day 2 | Day 3` switcher (`Jan 15–17, 2027`).
- **Event Detail (`EventDetailScreen`)**: Fullscreen sheet (`maxChildSize: 1.0`) with status-bar inset padding, inline mini logo to the left of the event name when expanded, 2×3 frosted hero stat pills that fade out on fullscreen while a 3-line text-only metadata summary (Date, Time / Venue, Prize / Entry, Team size or Solo) reveals below the title above the tabs, full-area left/right swipe between `About | Format | Rules | Contact`, and sweeping `REGISTER NOW` CTA.
- **You / Profile (`lib/features/profile/`)**:
  - Signed out: Slanted `SIGN IN / WITH GOOGLE` + curved underline + Google `G` pill button (plus `kDebugMode`-only `Use real JWT (debug)` & `Preview UI`).
  - Incomplete: Chunky `COMPLETE / YOUR PROFILE` → redesigned `CreateAccScreen` with frozen ambient background (`resizeToAvoidBottomInset: false`), muted placeholders, and autofocused searchable College/School dropdown.
  - Signed in: Frosted header with QR Pass & Logout, avatar with initials fallback, pill switcher (`Registered | Liked`) reusing `DiscoverCard`, and chunky empty states.
- **Splash & Icon (Android M3)**:
  - Monochrome vector mark (`drawable/ic_excel_monochrome.xml`) used for both Material You `<monochrome>` adaptive icon and Android 12+ animated splash AVD (`values-v31` / `values-night-v31`).
  - In-app matching loader: `ExcelMonochromeLoader`.

---

## 7. Forms & Inputs
- Light translucent fill (`Colors.white.withValues(alpha: 0.78)`), `18px` radius, `1.0px` subtle border (`alpha: 0.14`), `1.5px` primary border on focus.
- Muted resting label (`alpha: 0.62`) + soft `hintText` (`alpha: 0.42`) so empty fields never look pre-filled.
- Always set `resizeToAvoidBottomInset: false` when rendering over `ExcelAmbientBackground`, and add `MediaQuery.viewInsetsOf(context).bottom` to the scrollable form's bottom padding.

---

## 8. Empty, Loading, Skeleton & Error States

### Icon Standard (Filled vs Outlined)
- **Selected / active items** (nav dock tabs, bottom switcher pills, filter chips, liked hearts) → **Filled** icons (`Icons.*_rounded`, solid filled SVG nav glyphs).
- **Empty & error state hero icons** → **Filled** icons (`Icons.confirmation_number_rounded`, `Icons.favorite_rounded`, `Icons.cloud_off_rounded`, `Icons.event_busy_rounded`).
- **Unselected / inactive items** (inactive nav tabs, unselected chips/pills, unliked hearts) → **Outlined** icons (`Icons.*_outline_rounded`, `Icons.favorite_border_rounded`, stroked SVG nav glyphs).

### Empty States
- **Icon**: `68×68` circle tinted with `scheme.primary.withValues(alpha: 0.12)` and a `30px` rounded icon in `scheme.primary`.
- **Headline**: Chunky uppercase slanted **Google Sans Flex** (`28px`, `wght: 940`, `wdth: 118`, `rond: 100`, `slnt: -8`, `height: 0.98`, `letterSpacing: -1.0`), split intentionally into 2 short lines (e.g. `NO REGISTERED\nEVENTS`, `NO LIKED\nEVENTS`, `NOTHING\nFOUND`).
- **Body**: Centered `14.5px` `bodyMd` in `scheme.onSurfaceVariant` explaining what to do next in 1–2 short lines.
- **Keyboard safety**: On searchable screens (`Discover`, `Schedule`), include `MediaQuery.viewInsetsOf(context).bottom` in bottom padding so empty states never hide behind the keyboard.

### Loading States & SWR
- **Stale-While-Revalidate (SWR)**: On cached feeds (`Explore`, `Schedule`), **never wipe existing data with a full-screen spinner** on tab revisit or refresh. Render cached items immediately and revalidate silently in the background.
- **Primary loader**: Use `ExcelMonochromeLoader` (`lib/core/widgets/excel_monochrome_loader.dart`) for full-view initial loads when no cache exists yet — matches the Android 12+ native splash AVD (`trimPathEnd` sweep + breathing orbital dot).
- **Compact button loaders**: Use a `22×22` `CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)` inside primary pill CTAs while saving/submitting.
- **Native splash**: Android 12+ uses `values-v31/styles.xml` (`#FCF8FF` light / `#14121A` dark) with the animated monochrome vector mark; never add an artificial Dart splash delay screen.

### Skeleton Placeholders
- Match the **exact geometry & concentric radii** of the target component (`28px` rounded card / `16px` thumbnail for Explore; `70px` pill + `50px` circle thumb for Schedule).
- Use soft translucent base fills (`scheme.surfaceContainerHigh.withValues(alpha: 0.72)`) pulsing gently toward `Colors.white.withValues(alpha: 0.85)` (~`1.2s` sine loop).
- Zero per-skeleton `BackdropFilter` so loading lists stay 120fps on low-end Android devices.

### Error States
- Same centered structure as Empty States: `52px` muted/primary icon (e.g. `Icons.cloud_off_rounded`), chunky headline (`UNABLE TO\nLOAD`), concise human-readable message (no raw stack traces in release), and a full-pill primary **`Try Again`** button.
- Always keep non-blocking fallback UIs graceful (e.g. initials avatar fallback when a profile image fails to load, `gaplessPlayback: true` on event images to prevent blink).

---

## 9. File Map
- Tokens & Theme: `lib/core/theme/{excel_tokens,excel_typography,excel_theme}.dart`
- Shared Widgets: `lib/core/widgets/{excel_ambient_background,excel_monochrome_loader,frosted_glass,marquee_text,predictive_back_wrapper}.dart`
- Navigation: `lib/features/navigation/main_navigation_screen.dart`
- Features: `lib/features/{welcome,home,discover,calendar,event_detail,profile}/`
