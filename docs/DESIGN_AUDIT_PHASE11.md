# Design Audit — Phase 11 (code-level, read-only)

Date: 2026-12-27. Scope: Home, Activity, Plan (incl. Udhar Khata section),
Insights, Profile, AI chat, and auth screens in `lib/`, both themes.
No app code was edited for this audit; this document is the only output.

**Snapshot note:** `lib/app/theme.dart`, `lib/shared/charts.dart`,
`lib/features/insights/insights_screen.dart`, and
`lib/features/ai/ai_chat_screen.dart` changed during the audit
(08:08–08:09 PKT, parallel Phase 11 work landing the categorical
palette + stable category→color mapping). Line numbers below were
re-verified against the tree after that change; if those files move
again, re-check citations there first.

## Skills applied

- `better_interface` — orchestration, severity scale, consolidation
  (one root cause = one finding), evidence rule (file:line for every
  finding), considered-but-rejected, verdict.
- `better_ui` — concentric radius, icon family/weight, press feedback,
  motion restraint.
- `better_colors` — semantic tokens, one color/one meaning, contrast
  measured per appearance, dark tuned not reversed. Ahmed's exact hex
  palettes are preserved; no OKLCH conversion in Flutter code.
- `better_layout` — grouping by space, shared edges, controls distinct
  from content, growth/clipping, RTL/logical direction.
- `design_critique` — first impression, hierarchy, consistency,
  what works well.
- `accessibility_review` — WCAG 2.1 AA: contrast 4.5:1 normal text /
  3:1 large + non-text, touch targets, labels, name/role/value.
- `premium_fintech_design` + `references/README.md` — one dominant
  number, calm surfaces, one deep-teal accent used sparingly, charts
  only where they answer a question, honest states, no AI-slop
  (identical card grids, pill/badge excess, tiny low-contrast text,
  empty states that look like wireframes).

Companion skills named inside the better-* files (`better-accessibility`,
`better-typography`, `better-writing` and their reference files) were not
in Ahmed's uploads; `accessibility_review` / `design_critique` /
`premium_fintech_design` cover those domains here, as in the Phase 0
audit (`docs/DESIGN_AUDIT.md`). Those domains are therefore *reviewed*,
not "Not reviewed", but typography/writing findings are folded into the
owning findings rather than reported as separate domains.

## First impression (design_critique)

Calm, premium, trustworthy — the token system, tabular numerals,
outline icon family, and one-dominant-balance Home all work and match
Ahmed's reference pictures. The problems are now mostly *systemic
leftovers*: a few dark-mode color pairings that were never re-measured,
40dp targets in AI chat, silent form failures, destructive actions
without confirmation in sheets, semantics that lag the visual design,
and empty/zero states that stack up on a new account. Nothing here
needs a redesign; most fixes are small and safe (see Implement-now).

## Coverage

| Domain | Owning skill | Evidence inspected | Result |
| --- | --- | --- | --- |
| Accessibility | accessibility_review | Contrast computed from token hex (both themes, incl. alpha blends), every interactive widget's target size, Semantics/tooltip/labels grep + read | Findings 1, 3, 4, 6, 9 |
| Layout | better_layout | All 8 surfaces' padding/spacing/edges, fixed heights/widths, physical vs directional insets | Findings 7, 10, 13 |
| Color | better_colors | Token roles in `theme.dart`, every hard-coded `Color(0x…)`/`Colors.` outside theme, accent usage count | Findings 1, 2, 5, 11, 12 |
| UI polish & motion | better_ui | Radii nesting, icon sizes/weights, Animated* inventory, reduced-motion handling | Findings 14, 15 |
| Hierarchy / consistency | design_critique + premium_fintech_design | Screen-by-screen read, empty/zero/loading/error states, copy | Findings 8, 13, 16, 17, 18 |
| Charts / categorical color | premium_fintech_design + better_colors | `shared/charts.dart`, Insights donut/legend, Home bars | Finding 12 + palette proposal |

Stack/idiom: Flutter + Riverpod, tokens in `lib/app/theme.dart`
(`AppColors`/`AppSpacing`/`AppRadius`), shared widgets in
`lib/shared/widgets.dart`. All fixes below are written in that idiom.

## Contrast measurements (both themes)

WCAG 2.x ratios computed from the exact token hex values.
AA: 4.5:1 normal text, 3:1 large text and non-text UI (1.4.11).

### Core palette — passes

| Pair | Light | Dark | Verdict |
| --- | --- | --- | --- |
| Primary text on background | `#17191C`/`#F5F6F8` 16.29:1 | `#F5F6F7`/`#0B0D0F` 17.99:1 | Pass |
| Primary text on surface | 17.61:1 | 16.33:1 (elevated 14.84:1) | Pass |
| Secondary text on background | `#666E77` 4.78:1 | `#929AA3` 6.84:1 | Pass |
| Secondary on surface / elevated | 5.17:1 | 6.20:1 / 5.64:1 | Pass |
| Accent as text/icon on surface | `#287D69` 4.97:1 (bg 4.59:1) | `#8BCEB8` 9.77:1 (elevated 8.89:1) | Pass |
| On-accent on accent fill | white 4.97:1 | `#0B0D0F` 10.77:1 | Pass |
| Positive text | `#2E7D5B` 5.00:1 | `#7BD3A8` 9.86:1 | Pass |
| Negative text (appearance-aware) | `#B3261E` 6.54:1 | `#F2B8B5` 10.35:1 | Pass |
| Warning icon | `#B7791F` 3.64:1 | `#E8C476` 10.59:1 | Pass non-text; light value must never be small text (3.37:1 on bg) |
| Expense chart bars/legend dot | `#D96C6C` 3.33:1 | `#F28B82` 7.40:1 | Pass non-text (light is close to the floor) |
| Segmented unselected label (alpha blend) | 72% primary = 7.00:1 | 75% primary = 8.90:1 | Pass |
| Selected chip/segment label (primary on accent tint) | 13.91:1 | 7.74:1 | Pass |
| Google button (brand colors, hard-coded) | `#1F1F1F`/`#FFFFFF` 16.48:1, border 4.53:1 | `#E3E3E3`/`#131314` 14.47:1, border 5.83:1 | Pass — justified brand exception |

### Failing / borderline pairs — see Findings 1, 2, 5

| Pair | Ratio | Where |
| --- | --- | --- |
| White text on dark `negativeColor` `#F2B8B5` | **1.71:1** | Delete-account filled button, dark theme |
| Dark form error text `#B3261E` on bg/surface/elevated | **2.98 / 2.70 / 2.46:1** | `ColorScheme.error` + `errorBorder` never got the dark variant |
| Interactive border `#E8EAED` on white / bg (light) | 1.21 / 1.11:1 | Inputs, outlined buttons, chips, segmented |
| Interactive border white-12% on dark surface/bg | 1.43 / 1.33:1 | Same components, dark |
| Card surface vs app background | 1.08:1 light, 1.10:1 dark | Cards separated almost only by the 1.2:1 border |
| Accent text on selected-chip tint (light) | 3.92:1 | Only if accent-colored text is ever placed on the tint — currently labels stay primary, so this is a guardrail, not a live failure |
| Bills & Utilities amber `#C98A2D` on white | 2.93:1 | New categorical palette (see proposal) |

## Findings

Ordered by severity, then reach/leverage (better_interface).
Bucket: **Now** = small, safe, implement in Phase 11;
**Later** = deferred (needs a decision, device testing, or a bigger change).

### HIGH

| # | Skill | Location | Finding → concrete fix | Bucket |
| --- | --- | --- | --- | --- |
| 1 | better_colors, accessibility_review 1.4.3 | `lib/features/profile/account_deletion.dart:267-283`; cf. correct pattern `lib/shared/widgets.dart:419-425` | **Dark-mode destructive button is unreadable.** Background is `context.negativeColor` (dark: pale `#F2B8B5`) with white foreground = 1.71:1; the spinner is also white. `showConfirmDialog` does it right (fixed `AppColors.negative` + white = 6.54:1 in both themes). Fix: use `AppColors.negative` background + white foreground here too (one-line change), or dark foreground `#17191C` on the pale fill (10.32:1). Prefer the former for consistency with every other destructive fill. | Now |
| 2 | better_colors, accessibility_review 1.4.3/1.4.11 | `lib/app/theme.dart:135` (`error: AppColors.negative`), `:270-273` (`errorBorder`) | **Dark theme never got an error variant.** Semantic text colors were made appearance-aware (`negativeDark`), but `ColorScheme.error`/`onError` and the input `errorBorder` still use the light `#B3261E` in both themes. Every form error message in dark mode (auth, DOB, add-transaction) renders at 2.46–2.98:1. Fix: `error: dark ? AppColors.negativeDark : AppColors.negative`, `onError: dark ? Color(0xFF17191C) : Colors.white`, same for `errorBorder` (drop the `const`). | Now |
| 3 | accessibility_review 2.5.5, premium_fintech §4 | `lib/features/ai/ai_chat_screen.dart:775-788` (mic), `:825-836` (send), `:1005-1020` (Undo/Edit) | **40dp touch targets in AI chat** — mic and send are explicitly `minWidth/minHeight: 40` with `VisualDensity.compact`, Undo/Edit are `Size(48, 40)`. Everything else in the app is ≥48 (buttons 50, text buttons 48, segmented 48, ListTiles ≥56, nav 68). The mic also sits 0dp from the text field and send 4dp from it, so misses land in the field. Fix: 48×48 constraints for mic/send (visual glyph stays 20–22), `minimumSize: Size(48, 48)` for Undo/Edit, `AppSpacing.xs` gap on both sides of the field. The bar grows ~8dp — acceptable; Ahmed asked for compact, not sub-48. | Now |
| 4 | premium_fintech §5 (AI), design_critique usability | `lib/features/ai/ai_chat_screen.dart:736`, `:848-894` (`_EmptyChat`) | **Example chips execute real entries.** Tapping "Ahmed se 5000 udhar liye hain aaj" calls `_send`, which auto-adds a khata entry + transaction. An example must never mutate financial data. Fix: examples fill the input (`_inputController.text = example`, focus) instead of sending, or label them as actions with a confirmation. Filling the box also teaches the format better. | Now |
| 5 | better_layout §2, accessibility_review 1.4.11 | `lib/app/theme.dart:141-142` (`outline`/`outlineVariant` = border), outlined/input/chip/segmented themes `:233-302` | **Interactive boundaries are nearly invisible.** One border token serves both card separation (fine at 1.21:1 light / 1.43:1 dark — decorative) and control identification (inputs, outlined buttons, chips, segmented track), where 1.4.11 wants 3:1. On the light background an unfocused input is white-on-`#F5F6F8` (1.08:1) with a 1.11:1 edge. Fix: add `outlineStrong` (light `#7C858E` = 3.47:1 on bg, 3.75:1 on white; dark `#707A84` = 3.68–4.46:1) and use it for input enabled border, outlined-button side, chip side, segmented side. Keep card/divider border as-is (premium restraint). This slightly darkens control edges — Ahmed should eyeball it once, but it is a token-only change. | Now (token) |
| 6 | accessibility_review 3.3.1, premium_fintech §4 | Silent returns: `lib/features/plan/plan_screen.dart:339` (budget), `:503-507` (goal), `:649-653` (bill); `lib/features/profile/profile_screen.dart:668` (amount), `:773` (account name). Unconfirmed deletes: plan `:360` (budget), `:532` (goal), `:172-174`+`:869` (bill), profile `:794-801` (account) | **Forms fail silently and deletes don't ask.** Tapping Save with an empty/invalid amount does literally nothing — no error text, no shake, no announcement (auth forms do this correctly with validators). Delete budget/goal/bill/account are one tap, no confirm, no undo — while khata person/entry and transaction deletes have confirm+undo. Fix (small): inline `errorText` state in each sheet (or disable Save until valid + helper text), and route the four deletes through existing `showConfirmDialog(destructive: true)` or `showUndoSnackBar`. | Now |

### MEDIUM

| # | Skill | Location | Finding → concrete fix | Bucket |
| --- | --- | --- | --- | --- |
| 7 | accessibility_review 4.1.2/1.3.1, better_layout §2 | `lib/features/plan/plan_screen.dart:54-58,94-98,133-137`, `lib/features/khata/khata_screens.dart:51-55`, `lib/features/profile/profile_screen.dart:207-211` ("Add" ×5); profile `:249-256` (account Switch); `lib/shared/charts.dart:44-45,175-176,255-256` (chart labels); `lib/shared/google_logo.dart:39-44`; `lib/features/activity/activity_screen.dart:86-92` (search); auth loading buttons e.g. `auth_screens.dart:335-352` | **Semantics lag the visuals.** (a) Five identical "Add" buttons — screen-reader users hear "Add, Add, Add" with no object; give `SectionHeader` an optional `actionSemanticLabel` ("Add budget"…) or rename labels. (b) Account include-in-overview Switch has no label at all. (c) Chart semantics are generic ("Category spending donut chart") with no values — pass a summary label from callers (top category + share; trend start→end; bars earned/spent). (d) Google logo announces "Google" inside a button already named "Continue with Google" — wrap in `ExcludeSemantics`. (e) Search field is hint-only; hint disappears and is a weak label — add `labelText: 'Search transactions'` semantics or a clear (×) button that also fixes the no-clear-affordance problem. (f) Loading buttons swap label→spinner, so the button loses its accessible name mid-action; keep text + spinner, or `Semantics(label: 'Logging in')`. (g) No heading semantics anywhere (`SectionHeader`, screen titles) — add `Semantics(header: true)` in `SectionHeader` once. | Now (a–g are each a few lines) |
| 8 | premium_fintech §2/§8, design_critique | `lib/features/activity/activity_screen.dart:112-128`; `lib/features/insights/insights_screen.dart:83-242`; `lib/features/home/home_screen.dart:462-492`; `lib/features/plan/plan_screen.dart:59-246`; `lib/shared/widgets.dart:201-255` | **Empty/zero states stack and mislead.** Activity empty state is top-aligned in the `Expanded` (not centered), says "with the + button" although + is Home-only since Phase 10, and "Nothing matches" offers no Clear search/filter action. Insights on a new account = four empty cards + a Month-over-month card showing three zeros and "Spending matches the same point last month" (no empty state at all). Home report empty state is followed by Earned/Spent/Difference all zero. Plan = three empty cards + khata empty + cash-flow zeros. Fix now: center Activity empty, fix copy, add Clear action, hide MoM/report detail rows when both values are zero. Later: one consolidated first-run state per tab instead of a scroll of empty cards. | Now (copy/center/hide-zeros); Later (consolidation) |
| 9 | accessibility_review (text scaling), better_layout §10 | `lib/app/app.dart:326-327,378-385` (nav 68dp fixed, 12sp labels); `lib/features/insights/insights_screen.dart:90-132` (150dp donut + legend row); `lib/features/home/home_screen.dart:195-256` (half-width cards); `lib/shared/widgets.dart:353-374` (`DetailRow` value), `:305-331` (`TransactionTile` trailing); `lib/features/ai/ai_chat_screen.dart:685-697` (two-line AppBar title); `lib/features/auth/auth_screens.dart:25-87` (Welcome `Spacer` column, not scrollable) | **Large text / narrow width will clip.** Nav column (icon 23 + label + dot) in fixed 68dp overflows around 200% text; "Insights" in a ~72dp slot wraps. Donut row leaves ~90dp for category+amount at 320dp width — names ellipsize to nothing. Half-cards: `titleLarge` amounts wrap mid-number; the two cards also have unequal heights (ragged bottoms, misaligned links) because the Row isn't stretched. `DetailRow` value and tile trailing amount have no flex/ellipsis, so long values squeeze labels. AI AppBar title+subtitle exceeds toolbar height at large text. Welcome overflows on short screens/large text. Fix: `LayoutBuilder` breakpoints (donut above legend <360dp or donut 120dp; stack half-cards <340dp), `IntrinsicHeight`+stretch for half-cards, `Flexible`+ellipsis on values, scrollable Welcome, nav height from text scaler. Verify on device at 200% (deferred in Phase 0 audit, still open). | Now (donut/half-card/DetailRow); Later (device pass) |
| 10 | better_layout §1/§3, better_ui §1 | `lib/shared/widgets.dart:146-164` (`SectionHeader` bottom padding 4, action inset 8); `lib/features/home/home_screen.dart:264-273` vs tile padding; divider `indent: 68` ×12 (activity `:176`, plan `:158`, profile ×9, khata `:106`); `lib/shared/widgets.dart:354` (vertical 5), insights `:100` / subscription `:77` (vertical 3), khata `:138` (height 2) | **Grouping/edge noise.** Section headers sit 4dp above their card but 24dp below the previous card — direction is right, 4 is too tight vs 16dp card padding; header action text ends 8dp short of the amount edge below it. Divider indent 68 vs title edge 72 (16 padding + 40 min leading + 16 gap) leaves a consistent 4dp misalignment. Off-scale spacings (2/3/5) bypass `AppSpacing`. Fix: header bottom `AppSpacing.sm`, action padding end 0 (flush right edge), indent 72 (or a named token), snap 2/3/5 → 4. Pure polish, zero risk. | Now |
| 11 | better_colors (one color, one meaning), premium_fintech §3 | Accent used as: FAB fill, nav selected, links/text buttons, AI user bubble (`ai_chat_screen.dart:952-954`), trend line (`charts.dart:264`), budget/goal progress (plan `:729,785`), switch on-state, selected chip/segment tint, welcome/verify icons, profile avatar (default `primaryContainer` fallback, `profile_screen.dart:50-52`, radius 20 vs 19 elsewhere), Food & Dining category color (new palette) | **Accent means too many things.** It currently signals primary action, selection, navigation, links, *and* data (trend, progress, a whole chat bubble, one category). The reference pictures use deep teal sparingly. Fix direction: keep accent = interactive/selected; trend line → primary text color or positive token; progress → positive when on-track (accent only for goal? pick one); AI user bubble → elevated surface with primary text (also calmer, WhatsApp-like without the solid block); avatar → `surfaceContainerHighest` + secondary icon like every other avatar; category palette → see proposal (Food off accent). Each is small; together they restore the "one solid-accent element" rule the FAB comment claims. | Now (avatar, trend, bubble); Later (progress semantics decision) |
| 12 | premium_fintech §5H/§8, better_colors | `lib/features/insights/insights_screen.dart:92,97` (`take(7)`), `:98-127` (legend: no %); `lib/shared/charts.dart:118-128` (10.5sp axis labels, no text scaler), `:194-243` (donut gaps/track), `:275-343` (trend auto-scale); `lib/app/theme.dart:53-84` (new palette) | **Charts under-answer their questions.** Donut silently drops categories past 7, so slices don't sum to spending and shares are wrong; legend shows amount but no %. Axis labels are fixed 10.5sp ignoring text scaling (smallest text in the app). Donut track is the 1.21:1 border color; fixed angular gap erases slices <~0.5%. Trend auto-scales min→max with area fill to the bottom, exaggerating tiny changes; flat data draws at the bottom; end dot clips at the edge; first/last labels have no dates. Fix: top-6 + aggregated "Other" (sums to total), % in legend, center total in donut, axis labels ≥11sp via `MediaQuery.textScaler`, trend min/max + date labels or a zero-baseline note. Palette refinement in the proposal below. | Now (Other/%, center total); Later (trend axis) |
| 13 | design_critique hierarchy, premium_fintech §7/§8 | `lib/features/home/home_screen.dart:99-151` + FAB stack `lib/app/app.dart:160-175`; home `:163-191` (next-action card, no action); plan `:186-246` (cash flow last); `lib/features/profile/profile_screen.dart:42-527` (six sections, one scroll) | **Hierarchy/ordering.** Home has four add affordances at once (+ FAB, AI pill, Add expense, Add income — the latter two with ambiguous −/+ icons). "Next action" card is not tappable and has no button, despite copy like "Open Insights…". Plan buries cash-flow projection/shortfall below budgets, goals, bills, and khata. Profile mixes identity, auth actions, Premium, sync, accounts, preferences, notifications, and destructive data actions in one long scroll; Sign out wears a chevron (navigation affordance for an action) and sits above Connected methods/Premium. Fix later with Ahmed: drop the two outlined add buttons or the FAB menu duplication; make next-action tappable to its destination; move cash flow above khata (or surface shortfall on Home); group Profile (Account / Money / App / Data) and move Sign out to the end without chevron. | Later (needs Ahmed's call) |
| 14 | better_ui §13/§14, premium_fintech §3 | Icon sizes: 16 (ai `:984,1007,1015`), 18 (home `:135,146`, plan `:222`, subscription `:81`), 19 (tiles/bills/accounts), 20 (AI pill), 22 (mic), 23 (nav), 24 (default), 28 (+ FAB), 32/36/40/48/56 (empty/auth) | **Icon size drift.** One outline family (good) but nine sizes with no scale; 19dp-in-38dp-avatar and 23dp nav are one-offs. Fix: define `AppIconSize` (sm 18, md 20, lg 24) and snap tile/nav/pill icons to it; keep display sizes (empty/auth) as documented exceptions. | Now (token + snap) |
| 15 | better_ui §15, premium_fintech §4/§10 | `lib/app/app.dart:148-158` (FAB stack fade/scale 180ms), `lib/features/ai/ai_chat_screen.dart:176-185` (scroll animate 250ms); only `_AddFab` checks `disableAnimations` (`app.dart:257`) | **Reduced motion honored in one place.** FAB-stack transition and chat auto-scroll animate regardless of the system setting. Fix: gate both on `MediaQuery.disableAnimationsOf(context)` (jump instead of animate). Two small edits. | Now |
| 16 | design_critique consistency, premium_fintech §2 | Auth: duplicate titles (`auth_screens.dart:293`+`:300`, `:438`+`:443`), essential intro copy in `bodySmall` 13sp secondary (`:303-307,446-453,1133-1141`) vs `bodyMedium` on forgot/reset; stale copy: profile `:386-392` "Phase 0 build", `:525` "local-first build", activity `:150-152` comment cites old 3.97:1 secondary; export sheet has no close button (`profile_screen.dart:576-615`) unlike guarded sheets; `headlineMedium` used once (`khata_screens.dart:293`) but not defined in the text theme | **Consistency/copy drift.** Same job, different treatment: two auth screens repeat the AppBar title as a headline, others don't; instructions shrink to caption style on exactly the screens where trust matters; dev-phase language leaks to users; one sheet lacks the standard `SheetHeader`; khata balance uses an undefined text style (falls back to Material default size/color, off-system). Fix: one auth header pattern, intros at `bodyMedium`, delete stale copy/comments, `SheetHeader` on export, define `headlineMedium` in theme (28/w600/tabular) or use `headlineSmall`. | Now |
| 17 | better_layout §3/§10 (RTL), premium_fintech §10 | Physical insets: home `:106-107`, activity `:183-186` (dismiss bg), auth `:325`, ai `:902,941` (bubble alignment); divider indent is leading-relative in Flutter (OK) but dismiss background/padding is not | **RTL will mirror wrong.** Chat bubbles, swipe-delete background, "How this is calculated" and "Forgot password?" use physical left/right. Urdu users are a plausible RTL audience. Fix: `AlignmentDirectional`, `EdgeInsetsDirectional`, `DismissDirection.endToStart` already directional — background alignment/padding should be too. Mechanical replacements. | Now |
| 18 | premium_fintech §5/§6 (trust), design_critique | Home hero `home_screen.dart:82-89` ("Manual data, updated by you" always; no sync freshness); profile sync tile `:1113-1192` (error/offline icon stays secondary gray; "Apply migrations 09+10…" dev jargon); auth errors all via cloud-off dialog (`auth_screens.dart:91-112`, `widgets.dart:381-400`); forgot-password has no loading state (`auth_screens.dart:589-605`, double-tap sends twice) | **Trust signals are weaker than the data deserves.** Home never shows last-synced state (premium §8: accessible, not dominant — a one-line caption under the balance when signed in). Sync error doesn't look like an error. Wrong-password shows a "not connected" cloud-off dialog. Fix: sync caption on Home, warning/negative icon tint for sync error/offline, inline auth error banner instead of modal for credential failures, loading state on forgot-password. | Now (icon tint, loading); Later (Home sync line, inline errors) |

## Screen-by-screen notes (minor, not separate findings)

- **Home:** one dominant balance ✓; "How this is calculated" row is 48dp
  tall, pushing the available amount away from its label; report legend
  dot for expenses is 3.33:1 (pass, close to floor); `fabClearance`
  176dp leaves a large blank tail when content is short; included-accounts
  caption can wrap to 3+ lines with many accounts.
- **Activity:** filter chips are 32dp visually (tap target pads to 48 —
  acceptable, but 8dp gaps make the row feel cramped); horizontal chip
  row has no fade/peek cue that "Pending" exists off-screen; no result
  count; swipe-delete has undo ✓ but no visible affordance (detail screen
  delete covers discoverability); day label comment is stale (Finding 16).
- **Plan:** budget progress turns red only after overspend (no 90% warning
  state); "-PKR 500 left" grammar when over; budget/goal rows are tappable
  with no chevron/edit cue and dead space in the 24dp divider gap;
  cash-flow warning icon `warningColor` light 3.64:1 ✓ non-text.
- **Insights:** five stacked cards, all same weight — MoM difference has
  sign + sentence ✓ (not color alone); budget performance is text-only
  ("X of Y") with no progress bar, inconsistent with Plan; no period
  selector (this-month hard-coded, stated in headers ✓).
- **Profile:** account balance sits in subtitle (secondary, not tabular
  right-aligned) so balances don't scan as a column; notifications are
  four switches with no subtitles and delivery not connected (honest note
  ✓, stale wording ✗); Connected-methods duplicates Sign out/Delete at
  the bottom even for guests; Privacy/Help are single-card walls of
  14sp text with manual numbering.
- **AI chat:** disclaimer banner + AppBar subtitle say the same thing
  twice, permanently; send button looks enabled with empty input and
  silently does nothing; listening state is icon-only (no color/label
  change beyond tooltip); no timestamps or You/AI sender semantics;
  clear-chat has no confirm/undo; bubble radius 18/4 tail and 82% width
  are fine; assistant bubble is white-on-`#F5F6F7`-adjacent in light
  (boundary ~1.08:1, no border) — add border token.
- **Auth:** guest-first hierarchy ✓; Google button ✓ (brand exception);
  DOB field + calendar button are two targets for one action; email
  fields miss `textInputAction: next`; forms stretch full-width on
  tablet (no max-width ~480dp anywhere in the app — same for all tabs);
  verify-email icon centers while text left-aligns.
- **Shell/nav:** exactly five destinations ✓, filled+accent+weight+dot
  selected state (never color alone) ✓, AI pill 48dp ✓, + FAB 56dp with
  0.96 press scale + reduced-motion ✓. Nav label 12sp is the smallest
  UI text besides chart axes.

## What works well (keep)

- Exact palettes pass AA everywhere they carry text; dark semantic
  variants are genuinely tuned, not reversed (better_colors).
- One dominant balance, tabular numerals, sentence-case labels,
  outline icon family with filled active nav (references/README cues).
- Destructive confirm+undo where it exists (transaction, khata,
  delete-all-data, delete-account type-to-confirm).
- Guarded form sheets (dirty-check before discard), sheet safe-area
  padding, FAB clearance token, Home-only +/AI per Ahmed's rule.
- Honest not-connected/estimate/not-a-financial-adviser copy;
  available-to-spend and cash-flow show their arithmetic.
- Stable category→color mapping landed during this audit
  (`charts.dart:155-167`) — color no longer depends on rank.

## Premium categorical palette (proposal)

Context: Ahmed asked for distinct colors per category (Phase 11). A
14-color palette + stable mapping landed in `theme.dart:53-84` /
`charts.dart:155-167` during this audit. It is close; this proposal
refines four problems in it:

1. Food & Dining = brand accent `#287D69` — accent must stay
   interactive/selected only (Finding 11).
2. Four greens cluster (Food teal, Groceries olive, Travel sage,
   Salary green) and three reds cluster (Rent rose, Health red,
   Entertainment light-red) — adjacent slices are hard to tell apart.
3. Bills amber `#C98A2D` is 2.93:1 on white, under the 3:1 non-text floor.
4. Business bronze vs Other taupe are near-identical browns.

### Recommended final palette

Muted, premium, hue-spread; every light value ≥3.2:1 on white surface,
every dark value ≥6.2:1 on dark surface `#15191D` (dark = same hue,
lightness raised, chroma slightly lowered — tuned, not reversed).

| Category | Light | vs white | Dark | vs `#15191D` | Note |
| --- | --- | --- | --- | --- | --- |
| Food & Dining | `#B65C38` terracotta | 4.59:1 | `#E8A37C` | 8.38:1 | Warm, off-accent |
| Groceries | `#7A9A3D` olive | 3.22:1 | `#B5CC7A` | 10.00:1 | Keep landed value |
| Transport | `#3E6FA3` slate blue | 5.24:1 | `#8FB4D9` | 8.16:1 | Keep |
| Rent & Home | `#B85C6E` muted rose | 4.38:1 | `#E39AAB` | 7.97:1 | Keep |
| Bills & Utilities | `#A8741A` deep amber | 4.06:1 | `#E5B95F` | 9.62:1 | Darkened from `#C98A2D` |
| Shopping | `#7E5AA7` plum | 5.37:1 | `#B79BD6` | 7.30:1 | Keep |
| Health | `#C04545` restrained red | 5.03:1 | `#F28B82` | 7.40:1 | Keep |
| Education | `#2E7E8C` deep cyan | 4.69:1 | `#7FC4CF` | 9.00:1 | Keep |
| Entertainment | `#A64D79` berry | 5.30:1 | `#E39AC2` | 8.13:1 | Was light-red (red cluster) |
| Travel | `#4E89A8` sky | 3.84:1 | `#93C4D9` | 9.37:1 | Was sage (green cluster) |
| Salary | `#4E7D4A` green | 4.82:1 | `#A3CCA1` | 9.85:1 | Only true green; income-adjacent |
| Business | `#8C6D3F` bronze | 4.80:1 | `#D2B48C` | 8.96:1 | Keep |
| Transfer | `#666E77` neutral gray | 5.17:1 | `#929AA3` | 6.20:1 | Secondary tokens; transfers aren't spending |
| Other | `#7C7468` warm gray | 4.61:1 | `#C4BBA9` | 9.28:1 | Distinct from bronze |

Rules of use:

- Category colors are for *identity* (donut slice, legend dot, and
  optionally a 12%-alpha avatar tint behind the category icon in
  transaction rows). Never for text, never for state — positive/
  negative/warning keep their meanings, so e.g. Health red must not
  be read as "overspent"; the legend label + amount carry meaning,
  color is never the only cue (also protects red/green color vision:
  Groceries/Salary/Health are always labeled with icon + name).
- Salary/Business/Transfer rarely appear in a spending donut; their
  colors exist so income-side breakdowns stay consistent if added.

### Stable mapping approach

Keep what landed, with two changes:

1. **Identity, never rank.** `colorForCategory` resolves by
   `kCategories.indexOf(category)` — same category, same slot, both
   themes, across sessions and regardless of amount order. Donut
   slice order stays amount-descending; only the color is pinned.
   Prefer an explicit `Map<String, (Color light, Color dark)>` over
   parallel lists indexed by `kCategories` order, so reordering
   `kCategories` can never silently recolor everything; add a test
   asserting every `kCategories` entry has a color.
2. **Unknown/custom categories must not hash into the same 14.**
   The landed hash (`charts.dart:162-166`) can give a custom category
   the exact color of a known one in the same donut. Until custom
   categories exist, unknown → Other (`#7C7468`/`#C4BBA9`). If custom
   categories ship, persist a `colorIndex` on the category at creation
   (next free slot from an extension ramp) — assignment stored once,
   never recomputed from the name.
3. **Aggregate the tail.** Show top 6 + "Other" = sum of the rest
   (Other always uses the Other color, even if a real "Other"
   category is in the top 6 — merge them). Slices then sum to total
   spending and legend % are honest.
4. One function, every surface: donut, legend dot, transaction avatar
   tint, budget row accent bar (if added) all call
   `colorForCategory(context, name)` — no second palette anywhere.

## Implement-now (small, safe — Phase 11)

In priority order; each is a token/one-widget/copy change with no
behavior or data impact:

1. Dark destructive button + dark error token (Findings 1–2) —
   `account_deletion.dart:270`, `theme.dart:135,270`.
2. AI chat targets to 48dp + gaps; example chips fill instead of send
   (Findings 3–4).
3. `outlineStrong` token for interactive borders (Finding 5).
4. Inline errors on silent Save returns; confirm/undo on
   budget/goal/bill/account deletes (Finding 6).
5. Semantics pack: "Add X" labels, account Switch label, chart summary
   labels, `ExcludeSemantics` on Google logo, search label + clear
   button, loading-button name, heading semantics in `SectionHeader`
   (Finding 7).
6. Empty-state fixes: center Activity, fix "+" copy, Clear action,
   hide zero MoM/report rows (Finding 8, first half).
7. Donut top-6 + Other, legend %, center total (Finding 12, first half);
   palette swaps for Food/Bills/Entertainment/Travel/Other.
8. Spacing/edge snap: header padding, divider indent 72, off-scale
   2/3/5 → 4 (Finding 10); `AppIconSize` snap (Finding 14).
9. Reduced-motion gates for FAB stack + chat scroll (Finding 15);
   directional insets/alignment for RTL (Finding 17).
10. Copy/consistency: stale Phase-0/local-first text, auth header
    pattern + `bodyMedium` intros, export `SheetHeader`,
    `headlineMedium` in theme (Finding 16); avatar/trend/bubble
    accent reduction (Finding 11, first half); sync error icon tint +
    forgot-password loading (Finding 18, first half).
11. Narrow-width guards: donut/legend breakpoint, half-card stretch,
    `DetailRow`/tile value flex (Finding 9, first half).

## Deferred (needs decision, device, or bigger change)

1. Home add-affordance consolidation; tappable next-action; Plan
   section order (cash flow up); Profile regrouping + Sign out
   placement (Finding 13) — Ahmed's product call.
2. Consolidated first-run empty states per tab (Finding 8, second half).
3. On-device verification: 200% text, TalkBack pass, dark-theme
   screenshots, 320dp width (Finding 9) — still open from Phase 0 audit.
4. Progress-bar color semantics (accent vs positive vs warning at 90%)
   and budget "over" language (Findings 11/Plan notes).
5. Trend chart axes (dates, min/max, baseline honesty) and bar-chart
   value labels (Finding 12, second half).
6. Home sync-freshness caption; inline auth errors replacing modal
   dialogs (Finding 18, second half).
7. Tablet max-content-width (~480–600dp centered column) for auth and
   tab screens.
8. Custom-category color assignment (only if custom categories ship).

## Considered but rejected

| Location | Candidate | Rejected because |
| --- | --- | --- |
| Cards (`widgets.dart` SectionCard) | Replace borders with layered shadows (better_ui §3) | Borders communicate structure on near-white; premium_fintech prefers borders/tonal surfaces before shadows; already decided in Phase 0 audit |
| Theme tokens | Convert palette to OKLCH (better_colors) | Skill itself says respect the established system; Ahmed's exact hex is the token system |
| Filter/action chips (activity, AI empty) | Flag as <48dp targets | Material chip tap target pads to 48dp; only the 32dp visual is compact — a density note, not a target failure |
| Nav selected state | Remove the 4dp dot as redundant | Filled icon + weight + dot is exactly "never color alone"; dot is cheap insurance |
| Category palette | Fully saturated rainbow for max distinction | Violates premium restraint + reference mood; muted set above is distinguishable *with* labels/icons, which is the requirement |
| AI user bubble | Keep solid accent (WhatsApp-like) | Rejected as a *keep*: it is the largest accent area in the app and breaks one-meaning; elevated surface keeps the chat feel |

## Verification

- Read: all 7 skills + references README; `theme.dart`, `app.dart`,
  `shared/widgets.dart`, `shared/charts.dart`, Home, Activity, Plan,
  Khata section/person, Insights, Profile (+ connected/privacy/help/
  sync tile), AI chat, auth (welcome/login/signup/forgot/verify/reset/
  change/DOB), subscription, google logo; grep inventories for
  hard-coded colors, Semantics/tooltips, target sizes, font sizes,
  physical insets, animations, empty states.
- Contrast: computed from hex values with a WCAG 2.x luminance script
  (core pairs, alpha blends for chip/segmented, categorical palette,
  destructive/error pairs). Numbers in the tables above.
- **Not verified:** rendered appearance (no device/emulator or Flutter
  SDK in this environment — `flutter analyze`/tests were not run),
  TalkBack/VoiceOver announcement order (semantics findings are
  code-level), 200% text layout, RTL rendering. These remain the
  deferred device pass. No app code was changed by this audit.

## Verdict

**Needs changes** — six HIGH findings (all small fixes, listed first
under Implement-now), no redesign required. The design system itself
is sound; Phase 11 should spend its effort on the dark-mode pairings,
48dp targets, silent failures, and semantics, then the palette swaps.

## Phase 11 implementation status

Implemented in Phase 11: Findings 1 (dark destructive button),
2 (dark error token), 3 (AI chat 48dp targets), 4 (example chips
fill, never send), 5 (outlineStrong interactive borders),
7 partial (Add-X semantic labels, heading semantics, Google logo
ExcludeSemantics, search label + clear), 8 partial (Activity
empty centered, copy fixed, Clear action), 10 partial (section
header spacing), 12 partial (donut top-6 + Other, legend %,
center total, palette swaps, unknown → Other), 15 partial (chat
scroll reduced-motion), 16 partial (stale copy removed,
headlineMedium defined).
Deferred: Finding 6 (silent Save failures + delete confirms in
Plan/Profile sheets), 9 (narrow-width/device pass), 11 (accent
reduction beyond palette), 13 (hierarchy/product calls), 14
(icon-size token), 17 (RTL directional), 18 (sync freshness,
inline auth errors), and the Deferred list above.
