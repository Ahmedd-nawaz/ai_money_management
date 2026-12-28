// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/strings.dart';

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../features/sync/sync_coordinator.dart';
import 'widgets.dart';

/// Phase 14 skeleton loading (Ahmed asked for skeleton on empty
/// screens). Skeletons mean "loading", so they show only while
/// data is actually loading (cold start restore, sync pull,
/// chat history load); a truly empty screen then shows its honest
/// empty state with an action — never a forever-shimmering fake
/// list. Shimmer respects reduced-motion (static blocks then).
class SkeletonBlock extends StatefulWidget {
  const SkeletonBlock({
    super.key,
    this.height = 16,
    this.width,
    this.radius = 8,
  });

  final double height;
  final double? width;
  final double radius;

  @override
  State<SkeletonBlock> createState() => _SkeletonBlockState();
}

class _SkeletonBlockState extends State<SkeletonBlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = context.scheme.surfaceContainerHighest;
    return Semantics(
      label: tr('Loading'),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = MediaQuery.disableAnimationsOf(context)
              ? 0.5
              : _controller.value;
          return Container(
            height: widget.height,
            width: widget.width,
            decoration: BoxDecoration(
              color: Color.lerp(base, context.borderColor, 0.35 + 0.4 * t),
              borderRadius: BorderRadius.circular(widget.radius),
            ),
          );
        },
      ),
    );
  }
}

/// Card-shaped skeleton matching the app's SectionCard rhythm:
/// a title line, a big number line, two row lines.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.rows = 2});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBlock(height: 13, width: 120),
          const SizedBox(height: AppSpacing.md),
          const SkeletonBlock(height: 30, width: 180, radius: 10),
          for (var i = 0; i < rows; i++) ...[
            const SizedBox(height: AppSpacing.md),
            SkeletonBlock(height: 14, width: i.isEven ? 240 : 170),
          ],
        ],
      ),
    );
  }
}

/// Whole-tab skeleton used while the first data load / sync pull
/// is in flight.
class TabSkeleton extends StatelessWidget {
  const TabSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: const [
        SkeletonCard(),
        SizedBox(height: AppSpacing.lg),
        SkeletonCard(rows: 3),
        SizedBox(height: AppSpacing.lg),
        SkeletonCard(rows: 1),
      ],
    );
  }
}

/// Shows [TabSkeleton] only during a real first sync pull when the
/// surface has no local data yet. Local-first data renders
/// instantly; after sync, a truly empty surface shows its honest
/// empty state instead of shimmering forever.
class FirstSyncSkeletonGate extends ConsumerWidget {
  const FirstSyncSkeletonGate({
    super.key,
    required this.isEmpty,
    required this.child,
  });

  final bool Function(AppData data) isEmpty;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncing = ref.watch(syncStatusProvider).state == SyncState.syncing;
    if (syncing && isEmpty(ref.watch(appDataProvider))) {
      return const TabSkeleton();
    }
    return child;
  }
}

/// True when no user financial/planning records are loaded yet
/// (the default Cash account alone does not count as data).
bool appDataIsEmpty(AppData d) =>
    d.transactions.isEmpty &&
    d.budgets.isEmpty &&
    d.goals.isEmpty &&
    d.bills.isEmpty &&
    d.khataPeople.isEmpty &&
    d.committees.isEmpty &&
    d.zakatRecords.isEmpty;
