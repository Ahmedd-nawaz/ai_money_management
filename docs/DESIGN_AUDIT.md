# Design Audit — 2026-12-25

Holistic interface review (`better_interface`, full mode) of the Phase 0
app, triggered by Ahmed's first run on a real phone (light theme, empty
PKR 0 Home screenshot) and his three requests: move the **+** button to
the bottom-right because it covered Plan, make the app feel faster, and
audit/improve the design. He also asked for his four newly installed
design skills to be implemented in the app; each finding below cites
the skill that owns it.

**First impression (design_critique):** calm, premium, trustworthy —
the palette, whitespace, and tabular numerals work. But the empty
state shouted "PKR 0" twice, the centered FAB hid a navigation
destination, a content row was clipped behind the FAB/nav, and the
accent appeared in four places at once. The fixes below keep the
identity and remove the friction.

## Scope and coverage

- **Scope:** all five tabs (Home, Activity, Plan, Insights, Profile),
  the Add Transaction sheet, transaction detail, shared widgets/charts,
  theme tokens, and the shell/navigation. Auth/subscription screens
  were read for consistency (honest not-connected states, placeholder
  pricing) but not redesigned. Backend folders were out of scope.
- **Stack/idiom:** Flutter + Riverpod, semantic tokens in
  `lib/app/theme.dart`. Web/CSS-flavored skill examples were translated
  to Flutter idiom. Ahmed's exact light/dark hex palettes are preserved
  unchanged (`better_colors`: respect the established token system —
  no OKLCH conversion in Flutter code).
- **Convention documents found:** `premium_fintech_design` skill +
  Ahmed's two reference pictures, `README.md`, `docs/PHASE_0_NOTES.md`.
- **Companion skills not in the uploads** (`better-accessibility`,
  `better-writing`, `better-typography` and the better-* reference
  files) were substituted with the installed `accessibility_review`,
  `ux_copy`, `design_critique`, and `design_system` skills.

| Domain | Owning skill | Evidence inspected | Result |
| --- | --- | --- | --- |
| Accessibility | accessibility_review | Contrast ratios computed from token hex values (both themes), touch-target sizes in theme/widgets, semantics labels, reduced-motion handling | 3 findings |
| Layout | better_layout | Screenshot + all tab screens, spacing/alignment/safe-area code | 4 findings |
| Writing | ux_copy | Home copy, empty states, breakdown sheet | 1 finding |
| Typography | premium_fintech_design + design_system | Type scale in theme, tabular numerals, label sizes | 1 finding |
| Colors | better_colors | Token roles, accent usage count per screen, semantic colors in both appearances | 3 findings |
| UI polish & motion | better_ui | Radii nesting, icon family/states, press feedback, tab transition | 3 findings |

## Findings

Ordered by severity, then reach. Status: **Fixed** = implemented in
this change; **Deferred** = needs Ahmed's decision or device testing.

| # | Severity | Domain (skill) | Location | Before | After | Why | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | HIGH | Layout (better_layout) | `lib/app/app.dart:119` | Centered docked FAB overlapping the tab bar, covering the Plan icon/label in Ahmed's screenshot | `FloatingActionButtonLocation.endFloat` — bottom-right, above the bar; exactly 5 destinations unchanged; widget test asserts FAB center x > 75% of width, above nav, not overlapping Plan | A control must never hide another control (better_layout §10; premium_fintech §4). Ahmed explicitly superseded the centered requirement | Fixed |
| 2 | HIGH | Layout (better_layout) | Tab screens' scroll padding; `lib/app/theme.dart:53` | Bottom padding was an ad-hoc 120dp; a row was visibly clipped behind FAB/nav in the screenshot | Shared `AppSpacing.fabClearance` (104dp = 56 FAB + 16 margin + 32 breathing room) on every tab list, so the last row always scrolls fully clear | Grouping/clearance must be a token, not per-screen magic numbers (design_system); content must be reachable, not clipped (better_layout §10) | Fixed |
| 3 | HIGH | Colors (better_colors) | `lib/app/theme.dart:35`, semantic call sites | One semantic color set for both themes: negative `#B3261E` is 2.70:1 on the dark surface, positive 3.53:1 — delete/income text fails in dark mode | Appearance-aware semantic tokens (`positiveDark #7BD3A8`, `warningDark #E8C476`, `negativeDark #F2B8B5`, all ≥9.8:1 on dark surface) via `context.positiveColor` etc.; destructive filled buttons keep the base negative with white text (6.54:1) | Recheck every pair in both appearances; dark mode is tuned, not reversed (better_colors). Ahmed's core palettes untouched — these are semantic state colors outside them | Fixed |
| 4 | MEDIUM | Colors (better_colors) | Home hero card, `lib/shared/charts.dart` | Accent had four meanings at once: solid "Add expense", FAB, links, active nav — plus income chart bars | "Add expense"/"Add income" are both neutral outlined; the FAB is the single solid-accent primary action; accent = interactive/selected/link state; income bars/legend use the positive token (money-in meaning, matching income amounts) | One color, one meaning; fill only the single primary action (better_colors; premium_fintech: accent sparingly) | Fixed |
| 5 | MEDIUM | Layout (better_layout) | `lib/features/home/home_screen.dart` | Two stacked hero cards both displaying PKR 0; redundant "Home" AppBar title above them | One hero card: dominant Total balance, divider, secondary Available to spend with breakdown link; AppBar removed (selected nav destination already says Home), balance moves to the top | One dominant number per screen (premium_fintech §8, Ahmed's references); order by importance, group related figures with space+divider (better_layout §1, §4) | Fixed |
| 6 | MEDIUM | Writing (ux_copy) | `lib/features/home/home_screen.dart:307` | "After 0 confirmed bill(s) due in 30 days, savings goal pace, and your safety buffer." — even when nothing was deducted | Conditional natural copy: "No confirmed bills due in the next 30 days, so this matches your balance." / "After 1 confirmed bill… and your safety buffer." (only real deductions named, correct plural) | Clear, human, useful (ux_copy); never describe deductions that don't exist (premium_fintech trust) | Fixed |
| 7 | MEDIUM | Accessibility (accessibility_review) | `lib/shared/widgets.dart:51`, `lib/app/theme.dart:200` | Section-header actions were 32dp shrink-wrapped targets; text buttons had no minimum size; segmented control 40dp tall | 48dp minimum targets for section actions, all text buttons, and segmented controls | WCAG 2.5.5 / platform guidance ≥44–48dp (accessibility_review) | Fixed |
| 8 | MEDIUM | Accessibility + Typography | `lib/app/theme.dart` text theme | Light secondary `#737B84` is 4.29:1 on white and 3.97:1 on the app background — under AA 4.5:1 for the 12.5sp small text it was used at; segmented unselected labels used it at 13sp | Palette preserved (Ahmed's exact hex), mitigated: small secondary styles a step larger (13sp, labels semibold), Activity day labels (on background) use primary text, segmented unselected labels use muted primary, selected tint strengthened (14%→18% alpha) | Contrast is measured, not eyeballed (better_colors/accessibility_review). Fully fixing the token itself needs Ahmed to approve a palette change — see Deferred | Fixed (mitigated); token change approved + applied 2026-12-25 (#666E77) |
| 9 | MEDIUM | Layout (better_layout) | `lib/features/activity/activity_screen.dart` | Activity cards ran full-bleed to the screen edges while every other tab insets cards 16dp; Home card gaps (12dp) were smaller than card padding (16dp), so grouping read as noise | Activity cards inset 16dp like all tabs; Home inter-card gaps raised to 16dp; card links flush to the shared text edge with directional (start/end) padding for RTL | Align to shared edges; gap between groups ≥ gap within (better_layout §1, §3) | Fixed |
| 10 | MEDIUM | UI polish (better_ui) | `lib/app/app.dart:178` | Mixed icon glyphs: notebook (Activity), sparkle-chart (Insights), pie (Plan) read as different families/weights | One outline family: home / list-alt / track-changes / bar-chart / person; active destination uses the filled variant of the same glyph plus accent, semibold label, and dot | One icon set, outline default, fill marks active; state never by color alone (better_ui §13–14; premium_fintech §3) | Fixed |
| 11 | LOW | UI polish (better_ui) | `lib/app/theme.dart`, Insights chat bubble | Pill segmented control nested in an 18dp card (inner radius > outer, pinched); chat bubble radius equal to its card (18dp) | Segmented shape radius 14dp, chat bubble 14dp — inner corners less round than the card around them | Concentric border radius (better_ui §1) | Fixed |
| 12 | LOW | UI polish (better_ui) | `lib/app/app.dart:150` | FAB had no press feedback; tab switches cross-faded the whole screen for 220ms (and destroyed tab state) | FAB scales to 0.96 on press (110ms, respects reduced-motion); tab switch is instant with state preserved (see Performance) | Scale-on-press 0.96, never below 0.95; no animation on high-frequency interactions (better_ui §9, §15) | Fixed |
| 13 | LOW | Layout (better_layout) | `lib/shared/widgets.dart:102`, Plan/Insights/Home cards | Full-size empty states (36dp icon, 24dp padding) inside scrolling cards: Plan's three empty cards and Home's empty chart wasted most of the viewport | `EmptyState(compact: true)` inside cards (28dp icon, 16dp padding); full size kept for whole-screen empties (Activity) | Empty states must not look like unfinished wireframes or waste the fold (premium_fintech §2) | Fixed |
| 14 | LOW | Colors (better_colors) | Home next-action icon | Accent lightbulb icon added a fifth accent spot with no interactive meaning | Neutral secondary icon | Same hue must not mean two things; decorative use gets a neutral (better_colors) | Fixed |
| 15 | LOW | Typography (design_system) | Nav labels, small styles | 11.5sp nav labels in secondary; inconsistent small-text sizes | Nav labels 12sp; small-text scale consolidated (13/12sp); tabular numerals retained everywhere money appears | Disciplined type scale, no tiny low-contrast labels (premium_fintech §2–3) | Fixed |

### Correctness fix found during the audit

`Calc.balanceTrend` undercounted transfers between included accounts,
so the trend's last point did not equal Total balance. The delta now
nets internal transfers to zero; a hand-computed test locks
`points.last == totalBalance` (PKR 85,000.00 scenario). This is the
one deliberate calculation change; all other figures are unchanged.

## Contrast measurements (better_colors / accessibility_review)

WCAG 2.x ratios computed from the token hex values. AA needs 4.5:1
for normal text, 3:1 for large text and non-text UI.

| Pair | Ratio | Verdict |
| --- | --- | --- |
| Light primary `#17191C` on surface `#FFFFFF` | 17.61:1 | Pass |
| Light secondary `#737B84` on surface | 4.29:1 | **Below AA for small text** — mitigated (finding 8), token change approved + applied 2026-12-25 (#666E77) |
| Light secondary on background `#F5F6F8` | 3.97:1 | Below AA — essential labels on background moved to primary |
| Light accent `#287D69` on surface (links, active nav) | 4.97:1 | Pass |
| White on accent (FAB icon, filled buttons) | 4.97:1 | Pass |
| Positive `#2E7D5B` on light surface | 5.00:1 | Pass |
| Warning `#B7791F` on light surface (icon + text beside it) | 3.64:1 | Pass for non-text; never the only cue |
| Negative `#B3261E` on light surface | 6.54:1 | Pass |
| Dark primary `#F5F6F7` on surface `#15191D` | 16.33:1 | Pass |
| Dark secondary `#929AA3` on surface / background | 6.20:1 / 6.84:1 | Pass |
| Dark accent `#8BCEB8` on surface | 9.77:1 | Pass |
| Dark on-accent `#0B0D0F` on accent | 10.77:1 | Pass |
| Semantic dark variants on dark surface | 9.86–10.59:1 | Pass (finding 3) |

## Performance (why it felt slow, and what changed)

No speedups are claimed as measured — there is no device profiling in
this environment. The likely dominant cause is the **debug build**:
`flutter run` / `assembleDebug` are inherently janky (JIT, assertions,
no AOT). README now documents judging smoothness with
`flutter run --profile` or a release APK. Real code-level causes found
and fixed:

- **Tab switches rebuilt everything and lost state.** The shell used
  `AnimatedSwitcher`, disposing the previous tab on every switch
  (scroll, search text, AI chat, report period all reset; full rebuild
  + 220ms fade on return). Now: lazy `IndexedStack` — tabs build on
  first visit only, stay alive, switch instantly; `TickerMode` pauses
  animations in hidden tabs.
- **Whole-screen rebuilds on small changes.** Every screen watched the
  entire `AppData`, so e.g. toggling a Profile switch rebuilt Home
  (kept alive) and reran all its calculations. Screens now `select`
  only the slices they render. Home's report card and Insights' AI
  card own their local state, so period switches / chat messages
  rebuild only that card, not the screen's charts and calculations.
- **Charts repainted on every build.** `shouldRepaint` compared list
  identity, but callers rebuild bucket/slice/point lists each build —
  always "changed"; theme colors weren't compared at all. Now
  element-wise equality including colors, plus `RepaintBoundary`.
- **Balance trend was O(days × transactions)** — 30 full scans per
  Insights build. Now one sorted pass.
- **Activity built every transaction row eagerly** (`ListView`
  children). Now `ListView.builder` per day group. No `shrinkWrap`
  existed anywhere. Remaining: tiles within one very large day still
  build together (deferred, below).
- **Persistence wrote on every change.** Each update JSON-encoded the
  whole document and wrote `shared_preferences`. Now debounced
  (300ms, coalesced, flushed on provider dispose). Trade-off: killing
  the app within 300ms of a change could lose that last change.
- **Formatter allocation.** `Money.format` built a new `NumberFormat`
  (and `parseToMinor` new `RegExp`s) on every call — every money label,
  every rebuild. Formatters/date formats/regexes are now cached.
- **Theme rebuild.** `buildAppTheme` ran on every `MoneyApp` rebuild;
  light/dark `ThemeData` are now cached instances.
- **Startup:** `main()` awaits `shared_preferences` + JSON decode
  before `runApp`. Kept deliberately — it avoids a first-frame flash
  of empty/wrong data, and the document is small. No other startup
  work exists. Shadows/blur: only the FAB's subtle elevation; no
  backdrop blur anywhere.

## Considered but rejected

| Location | Candidate | Rejected because |
| --- | --- | --- |
| Cards (`lib/shared/widgets.dart`) | Replace card borders with layered shadows (better_ui §3) | Borders here communicate structure/tonal separation on a near-white background, which premium_fintech explicitly prefers ("borders and tonal surfaces before shadows"); shadows would also cost paint time on scrolling lists |
| Theme tokens | Convert palette to OKLCH notation (better_colors) | The skill itself says respect the established system; Ahmed's exact hex palettes are the token system and Flutter colors are sRGB values |
| Home | Keep the "Home" AppBar for consistency with other tabs | The selected nav destination + balance-first hierarchy make it redundant; other tabs keep titles because their section headers differ from the tab name |
| Shell | Keep a subtle tab cross-fade | High-frequency interaction; better_ui motion restraint + the fade masked a full rebuild. Instant switch with preserved state feels faster |
| Empty states | Illustrations in empty states | premium_fintech: illustrations sparingly; calm icon + clear next action is enough at this stage |

## Deferred

1. ~~**Light secondary token contrast (4.29:1).**~~ **Resolved
   2026-12-25:** Ahmed approved option B; light secondary is now
   `#666E77` (5.17:1 on white, 4.78:1 on app background — WCAG AA
   pass). Dark secondary `#929AA3` unchanged.
2. **Activity tiles within a single day** build eagerly (day groups
   are lazy). Flattening to per-tile slivers would change the grouped
   card look; revisit if a day ever holds hundreds of entries.
3. **On-device verification:** dark-theme screenshot, large-text
   (200%) layout, TalkBack/VoiceOver pass, and profile-mode
   smoothness on Ahmed's phone. Not verifiable in this environment.
4. **Debounce window:** if the 300ms persistence trade-off is
   unacceptable, flush on app-lifecycle pause as a follow-up.

## Verification

- `flutter pub get` — succeeds with restored SDK config
  (Dart ^3.14.4, `material_ui` ^1.1.0, Riverpod ^3.5.0,
  shared_preferences ^2.5.6, intl ^0.20.3, flutter_lints ^6.0.0).
- `flutter analyze` — **No issues found.**
- `flutter test` — **24 tests pass** (21 existing + FAB
  bottom-right/Plan-not-covered assertions, empty-Home copy test,
  balance-trend consistency test, persistence debounce test).
- Contrast ratios computed from token hex values (table above).
- **Not verified:** rendered appearance on a real device (light/dark),
  profile/release performance, screen-reader behavior.

## Verdict

**Needs changes** — all HIGH/MEDIUM findings are fixed; the verdict
stays short of Approve only because of the deferred secondary-token
contrast decision and pending on-device verification.
