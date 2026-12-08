import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/utils/result.dart';
import '../../models/app_event.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_scaffold.dart';
import '../../widgets/common/app_search_bar.dart';
import '../../widgets/common/category_chip.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/event_card.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Attendee discovery: search + category filter + approved events
/// (FR-REG-01..04, IF-UI-01).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final eventsAsync = ref.watch(approvedEventsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(approvedEventsProvider);
          ref.invalidate(categoriesProvider);
          await ref
              .read(approvedEventsProvider.future)
              .catchError((_) => <AppEvent>[]);
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: GradientHeader(
                greeting: 'Welcome back,',
                subtitle: user?.fullName.split(' ').first ?? 'Attendee',
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSearchBar(
                      controller: _searchController,
                      onChanged: (v) =>
                          ref.read(searchQueryProvider.notifier).state = v,
                    ),
                    const VSpace(AppDimensions.lg),
                    categoriesAsync.when(
                      data: (categories) => SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            CategoryChip(
                              label: 'All',
                              selected: selectedCategory == null,
                              onTap: () => ref
                                  .read(selectedCategoryProvider.notifier)
                                  .state = null,
                            ),
                            const HSpace(AppDimensions.sm),
                            for (final c in categories) ...[
                              CategoryChip(
                                label: c.name,
                                selected: selectedCategory == c.id,
                                onTap: () => ref
                                    .read(selectedCategoryProvider.notifier)
                                    .state = c.id,
                              ),
                              const HSpace(AppDimensions.sm),
                            ],
                          ],
                        ),
                      ),
                      loading: () => const SizedBox(height: 40),
                      error: (_, __) => const SizedBox(height: 40),
                    ),
                    const VSpace(AppDimensions.lg),
                    const SectionHeader(title: 'Upcoming Events'),
                    const VSpace(AppDimensions.md),
                  ],
                ),
              ),
            ),
            eventsAsync.when(
              data: (events) {
                if (events.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: EmptyState(
                      title: 'No events found',
                      message:
                          'Try a different search or category. New events appear here after admin approval.',
                      icon: Icons.event_busy_rounded,
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.lg,
                    0,
                    AppDimensions.lg,
                    AppDimensions.xxl,
                  ),
                  sliver: SliverList.separated(
                    itemCount: events.length,
                    separatorBuilder: (_, __) =>
                        const VSpace(AppDimensions.lg),
                    itemBuilder: (context, i) {
                      final event = events[i];
                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(milliseconds: 250 + i * 60),
                        curve: Curves.easeOut,
                        builder: (context, value, child) => Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - value)),
                            child: child,
                          ),
                        ),
                        child: EventCard(
                          event: event,
                          onTap: () => context.push(
                            AppRoutes.eventDetailsPath(event.id),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(
                child: LoadingState(message: 'Loading events…'),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: ErrorState(
                  message: ErrorMessages.friendly(e),
                  onRetry: () => ref.invalidate(approvedEventsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
