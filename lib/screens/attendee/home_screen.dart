import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/result.dart';
import '../../models/category.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/ep/ep.dart';

/// Batch 1 discover screen, backed by approved events and categories.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final TextEditingController _searchController;
  final _listKey = GlobalKey();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(searchQueryProvider),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _search(String value) {
    _debounce?.cancel();
    if (value.isEmpty) {
      ref.read(searchQueryProvider.notifier).state = '';
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) ref.read(searchQueryProvider.notifier).state = value.trim();
    });
  }

  void _chooseCategory(String? id) {
    ref.read(selectedCategoryProvider.notifier).state = id;
  }

  void _showFilters(List<Category> categories) {
    EPBottomSheet.show<void>(
      context,
      title: 'Filter by category',
      subtitle: 'Choose which events to show.',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          EPChip(
            label: 'All',
            selected: ref.read(selectedCategoryProvider) == null,
            onTap: () {
              _chooseCategory(null);
              Navigator.pop(context);
            },
          ),
          for (final category in categories)
            EPChip(
              label: category.name,
              selected: ref.read(selectedCategoryProvider) == category.id,
              onTap: () {
                _chooseCategory(category.id);
                Navigator.pop(context);
              },
            ),
        ],
      ),
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(approvedEventsProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(myTicketsProvider);
    try {
      await ref.read(approvedEventsProvider.future);
    } catch (_) {
      // The provider displays the failure and retry action below.
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(searchQueryProvider, (previous, next) {
      if (_searchController.text != next) {
        _searchController.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    });
    final user = ref.watch(currentUserProvider);
    final events = ref.watch(approvedEventsProvider);
    final categories = ref.watch(categoriesProvider);
    final selected = ref.watch(selectedCategoryProvider);
    final tickets = ref.watch(myTicketsProvider);
    final unread = ref.watch(unreadCountProvider).valueOrNull ?? 0;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Row(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(50),
                        onTap: () =>
                            ref.read(bottomNavIndexProvider.notifier).state = 3,
                        child: AvatarWidget(
                          name: user?.fullName ?? '',
                          imageUrl: user?.avatarUrl,
                          radius: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(greeting, style: AppTextStyles.bodyMedium),
                            Text(
                              user?.fullName.isNotEmpty == true
                                  ? user!.fullName
                                  : 'Welcome',
                              style: AppTextStyles.title,
                            ),
                          ],
                        ),
                      ),
                      EPActionButton(
                        icon: Icons.notifications_none_rounded,
                        label: 'Notifications',
                        hasDot: unread > 0,
                        onTap: () =>
                            ref.read(bottomNavIndexProvider.notifier).state = 2,
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text.rich(
                    TextSpan(
                      style: AppTextStyles.display,
                      children: [
                        const TextSpan(text: 'Discover events\n'),
                        TextSpan(
                          text: 'near you ',
                          style: AppTextStyles.display.copyWith(
                            color: AppColors.teal,
                          ),
                        ),
                        const WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: ExcludeSemantics(
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 24,
                              color: AppColors.emerald,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: EPSearchField(
                          controller: _searchController,
                          onChanged: _search,
                          readOnly: true,
                          onTap: () => context.push(AppRoutes.search),
                        ),
                      ),
                      const SizedBox(width: 10),
                      categories.when(
                        data: (values) => EPActionButton(
                          icon: Icons.tune_rounded,
                          label: 'Filter categories',
                          dark: true,
                          onTap: () => _showFilters(values),
                        ),
                        loading: () => const SizedBox(
                          width: 48,
                          height: 48,
                          child: EPSpinner(),
                        ),
                        error: (_, __) => EPActionButton(
                          icon: Icons.refresh_rounded,
                          label: 'Retry loading categories',
                          onTap: () => ref.invalidate(categoriesProvider),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  categories.when(
                    data: (values) => SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          EPChip(
                            label: 'All',
                            selected: selected == null,
                            onTap: () => _chooseCategory(null),
                          ),
                          for (final category in values) ...[
                            const SizedBox(width: 8),
                            EPChip(
                              label: category.name,
                              selected: selected == category.id,
                              onTap: () => _chooseCategory(category.id),
                            ),
                          ],
                        ],
                      ),
                    ),
                    loading: () => const SizedBox(height: 48),
                    error: (_, __) => TextButton.icon(
                      onPressed: () => ref.invalidate(categoriesProvider),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text(
                        'Could not load categories. Try again.',
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  events.when(
                    loading: () =>
                        const EPLoadingState(message: 'Loading events…'),
                    error: (error, _) => EPErrorState(
                      message: ErrorMessages.friendly(error),
                      onRetry: () => ref.invalidate(approvedEventsProvider),
                    ),
                    data: (values) {
                      if (values.isEmpty) {
                        return EPEmptyState(
                          title: 'No events found',
                          message:
                              'Try a different search or category. New events appear after approval.',
                          icon: Icons.search_off_rounded,
                          actionLabel: 'Clear filters',
                          onAction: () {
                            _searchController.clear();
                            _search('');
                            _chooseCategory(null);
                          },
                        );
                      }
                      final now = DateTime.now();
                      final inWeek = values
                          .where(
                            (event) =>
                                !event.date.isBefore(
                                  DateTime(now.year, now.month, now.day),
                                ) &&
                                event.date.isBefore(
                                  DateTime(now.year, now.month, now.day + 7),
                                ),
                          )
                          .length;
                      final ticketCount = tickets.when(
                        data: (items) => items
                            .where(
                              (t) =>
                                  t.isValid &&
                                  (t.eventDate == null ||
                                      !t.eventDate!.isBefore(
                                        DateTime(now.year, now.month, now.day),
                                      )),
                            )
                            .length
                            .toString(),
                        error: (_, __) => '—',
                        loading: () => '—',
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Hero(
                            tag: 'event-hero-${values.first.id}',
                            child: EPFeaturedCard(
                              event: values.first,
                              onTap: () => context.push(
                                AppRoutes.eventDetailsPath(values.first.id),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: EPMetricTile(
                                  value: '$inWeek',
                                  label: 'events this week',
                                  icon: Icons.bar_chart_rounded,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: EPMetricTile(
                                  value: ticketCount,
                                  label: 'upcoming tickets',
                                  icon: Icons.confirmation_number_outlined,
                                  dark: true,
                                  onTap: () =>
                                      ref
                                              .read(
                                                bottomNavIndexProvider.notifier,
                                              )
                                              .state =
                                          1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Row(
                            key: _listKey,
                            children: [
                              Expanded(
                                child: Text(
                                  'Happening soon',
                                  style: AppTextStyles.h2,
                                ),
                              ),
                              Text(
                                '${values.length} ${values.length == 1 ? 'event' : 'events'}',
                                style: AppTextStyles.label.copyWith(
                                  color: AppColors.teal,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          for (final event in values.skip(1)) ...[
                            EPEventCard(
                              event: event,
                              onTap: () => context.push(
                                AppRoutes.eventDetailsPath(event.id),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (values.length == 1)
                            Text(
                              'You’re all caught up with upcoming events.',
                              style: AppTextStyles.bodyMedium,
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
