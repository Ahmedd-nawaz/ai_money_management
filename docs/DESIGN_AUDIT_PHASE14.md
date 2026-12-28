# Design Audit — Phase 14

Scope: full app, with emphasis on Ahmed's Phase 14 list (back
navigation, splash, skeleton, language/RTL, hamburger menu,
zakat chat). Method: better_interface orchestration (accessibility,
layout, writing, typography, colors, UI polish) + premium fintech
standard + design_critique. Exact palettes preserved (light
#F5F6F8/#FFFFFF/#17191C/#666E77/#287D69, dark
#0B0D0F/#15191D/#F5F6F7/#929AA3/#8BCEB8). Evidence is file:line in
the Phase 14 tree; device-only checks are marked Not verified.

## Scope and coverage

| Domain | Evidence inspected | Result |
| --- | --- | --- |
| Accessibility | back paths, touch targets, semantics, reduced motion | 2 findings fixed |
| Layout | Plan/menu IA, RTL directionality, nav heights | 3 findings fixed |
| Writing | dirty-form dialog, due confirm, zakat copy | 2 findings fixed |
| Typography | Nastaliq metrics, tabular money, nav labels | 1 finding fixed |
| Colors | tokens unchanged, contrast re-checked | Clear |
| UI polish | splash/icon, skeletons, chevrons, drawer | 3 findings fixed |

## Findings (all fixable ones implemented in this zip)

| # | Severity | Domain | Location | Before | After | Why |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | HIGH | Layout | `lib/app/app.dart` shell | Back from any tab/menu closed the app | Drawer closes, tab → Home, Home → exit; pushed routes/sheets pop first | Ahmed reported it; data-loss-adjacent navigation trap |
| 2 | HIGH | Writing | `lib/shared/widgets.dart` FormSheetGuard | Dirty form: Discard/Cancel only | Save entry / Delete kar dein / Keep editing, wired to every form sheet's own save | Ahmed asked confirm save-or-delete; saving from the dialog prevents lost entries |
| 3 | HIGH | UI | `android/.../mipmap-*`, `values-v31/styles.xml` | Default Flutter logo icon/splash | Branded teal coin icon (adaptive + legacy), Android 12 splash API, iOS launch name, Flutter loading name+loader ≥900ms | Ahmed saw only the Flutter logo |
| 4 | MEDIUM | Layout | `lib/features/plan/plan_screen.dart` | Khata/committee/zakat buried in Plan | Hamburger menu (☰) on every tab; Plan = budgets, goals, bills, cash flow | Ahmed's IA request; Plan now answers one question |
| 5 | MEDIUM | Typography | `lib/app/theme.dart`, `lib/app/strings.dart` | English-only UI | English / Roman Urdu / اردو, Nastaliq + 1.55 line-height, taller Urdu nav (80dp), zero letter-spacing | Nastaliq clips at Latin heights; spacing breaks joined forms |
| 6 | MEDIUM | UI | `lib/shared/widgets.dart` ForwardChevron | `Icons.chevron_right` everywhere | Mirrored in RTL | Right chevron points backwards in Urdu mode |
| 7 | MEDIUM | Layout | `lib/features/home/home_screen.dart` | `EdgeInsets.only(left:)` | `EdgeInsetsDirectional.only(start:)` | Physical left is wrong in RTL |
| 8 | MEDIUM | Accessibility | `lib/shared/skeleton.dart` | Spinner-only loading; empty = blank | Shimmer skeletons while loading only, static under reduced-motion, honest empty states after | Ahmed asked skeleton; forever-shimmer on empty would lie |
| 9 | MEDIUM | Writing | `lib/features/khata/commitment_due.dart` | Overdue nag, no confirm | "Asim ko PKR 1,000 de diye?" Haan / Abhi nahi (snooze) / Cancel, banner on Home + khata | Balance must change only on confirmation |
| 10 | LOW | UI | `lib/features/menu/app_menu.dart` | — | Calm grouped drawer, one accent mark, 56dp rows, subtitles in Roman Urdu | Premium, not generic drawer slop |
| 11 | LOW | Accessibility | MenuButton | Icon-only | Tooltip + semantics label in chosen language | Accessible name |

## Considered but rejected

| Location | Candidate | Rejected because |
| --- | --- | --- |
| Bottom nav | Move Home to left in Urdu | RTL convention puts first destination at start (right); fighting it harms Urdu users |
| Money | Urdu numerals (۰۱۲۳) | Pakistani fintech keeps Western digits; amounts must compare easily |
| Drawer | Gradient/glass header | Anti-slop standard; calm surface + one accent is the identity |
| Empty states | Skeleton forever on empty screens | Skeleton means loading; empty needs an action, not fake rows |
| Zakat rate | Live rate API prefill | No free authoritative Pakistan sarafa API; a wrong silent rate is worse than asking |

## Deferred (documented, not silently dropped)

- Deep form copy (some sheet labels, auth, privacy/help) remains
  English in Urdu/Roman modes; core navigation, headings, menu,
  settings and common actions are translated. String table is
  typed and extensible (`lib/app/strings.dart`).
- 200% text scaling + narrow-width (320dp) device pass, Nastaliq
  clipping check on Ahmed's phone (Not verified here: no device).
- Gemini key server proxy (proposed earlier) remains deferred by
  Ahmed's Phase 14 list; still required before public release.
- CSV/PDF import, salary-day month start, WhatsApp khata share.

## Verification

- `flutter analyze` clean; full test suite (see PHASE_14_SETUP).
- Widget tests: back per surface, dirty-form save dialog, menu
  contents, Urdu RTL + Nastaliq, skeleton reduced-motion.
- Not verified: real-device splash/icon (needs Ahmed's cold
  start, possibly uninstall/reinstall for icon cache), Nastaliq
  rendering on his phone, notification tap delivery.

## Verdict

Needs changes — only the deferred items above; no HIGH findings
remain in the shipped scope.
