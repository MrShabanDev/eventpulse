import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../models/app_event.dart';
import '../../models/category.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/ep/ep.dart';
import 'widgets/premium_target_widgets.dart';
import 'widgets/target_navigation.dart';

/// Screens 06 and 07: search and its no-results state. Data still comes from
/// the existing approved-events and category providers.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.autofocus = true});

  final bool autofocus;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  Timer? _debounce;
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchQueryProvider));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _changeQuery(String value, {bool immediate = false}) {
    _debounce?.cancel();
    final query = value.trim();
    setState(() => _pending = query.isNotEmpty && !immediate);
    void commit() {
      if (!mounted) return;
      ref.read(searchQueryProvider.notifier).state = query;
      if (_pending) setState(() => _pending = false);
    }

    if (query.isEmpty || immediate) {
      commit();
    } else {
      _debounce = Timer(const Duration(milliseconds: 300), commit);
    }
  }

  void _clearSearch() {
    _controller.clear();
    _changeQuery('', immediate: true);
  }

  void _browseAll() {
    _clearSearch();
    ref.read(selectedCategoryProvider.notifier).state = null;
    targetMainNavigation(context, ref, 0);
  }

  void _chooseCategory(String? id, {bool clearQuery = false}) {
    if (clearQuery) _clearSearch();
    ref.read(selectedCategoryProvider.notifier).state = id;
  }

  Future<void> _refresh() async {
    ref.invalidate(approvedEventsProvider);
    ref.invalidate(categoriesProvider);
    try {
      await Future.wait([
        ref.read(approvedEventsProvider.future),
        ref.read(categoriesProvider.future),
      ]);
    } catch (_) {
      // The provider error state supplies a retry action.
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(approvedEventsProvider);
    final categories = ref.watch(categoriesProvider);
    final selected = ref.watch(selectedCategoryProvider);
    final query = _controller.text.trim();
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.mist,
      resizeToAvoidBottomInset: true,
      body: TargetBackground(
        child: SafeArea(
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
                    TargetReveal(
                      child: TargetHeader(
                        title: 'Search',
                        onBack: () => targetBack(context, AppRoutes.home),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TargetReveal(
                      index: 1,
                      child: EPSearchField(
                        controller: _controller,
                        autofocus: widget.autofocus,
                        onChanged: _changeQuery,
                        onSubmitted: (value) =>
                            _changeQuery(value, immediate: true),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_pending)
                      const EPLoadingState(message: 'Searching events…')
                    else
                      events.when(
                        loading: () =>
                            const EPLoadingState(message: 'Searching events…'),
                        error: (error, _) => EPErrorState(
                          message: ErrorMessages.friendly(error),
                          onRetry: () => ref.invalidate(approvedEventsProvider),
                        ),
                        data: (values) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TargetReveal(
                              index: 2,
                              child: Text(
                                _countLabel(values.length, query),
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.deepTeal,
                                ),
                              ),
                            ),
                            if (values.isEmpty)
                              _NoSearchResults(
                                categories: categories.valueOrNull ?? const [],
                                onCategory: (id) =>
                                    _chooseCategory(id, clearQuery: true),
                                onBrowse: _browseAll,
                                onClear: _clearSearch,
                              )
                            else ...[
                              const SizedBox(height: 14),
                              categories.when(
                                loading: () => const SizedBox(height: 48),
                                error: (_, __) => TextButton.icon(
                                  onPressed: () =>
                                      ref.invalidate(categoriesProvider),
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Retry categories'),
                                ),
                                data: (items) => TargetReveal(
                                  index: 3,
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        EPChip(
                                          label: 'All',
                                          selected: selected == null,
                                          onTap: () => _chooseCategory(null),
                                        ),
                                        for (final item in items) ...[
                                          const SizedBox(width: 8),
                                          EPChip(
                                            label: item.name,
                                            selected: selected == item.id,
                                            onTap: () =>
                                                _chooseCategory(item.id),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              for (var i = 0; i < values.length; i++) ...[
                                _resultCard(context, values[i], query, i),
                                const SizedBox(height: 10),
                              ],
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: keyboardOpen
          ? null
          : EPBottomNav(
              items: epMainNavItems,
              currentIndex: 0,
              onTap: (index) => targetMainNavigation(context, ref, index),
            ),
    );
  }

  Widget _resultCard(
    BuildContext context,
    AppEvent event,
    String query,
    int index,
  ) {
    final card = _SearchEventCard(
      event: event,
      query: query,
      onTap: () => context.push(AppRoutes.eventDetailsPath(event.id)),
    );
    // Only the initially visible results need entrance controllers. The
    // repository may return up to 100 cards; off-screen rows stay still.
    if (index >= 6) return card;
    return TargetReveal(
      key: ValueKey('search-event-${event.id}'),
      index: index + 3,
      fromRight: true,
      child: card,
    );
  }

  String _countLabel(int count, String query) {
    final noun = count == 1 ? 'event' : 'events';
    final verb = count >= 100 ? 'shown' : 'found';
    return query.isEmpty
        ? '$count upcoming $noun'
        : '$count $noun $verb for “$query”';
  }
}

class _SearchEventCard extends StatelessWidget {
  const _SearchEventCard({
    required this.event,
    required this.query,
    required this.onTap,
  });

  final AppEvent event;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = event.categoryName;
    return EPCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 58,
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${event.date.day}',
                  style: AppTextStyles.h2.copyWith(
                    color: AppColors.white,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  Formatters.monthShort(event.date).toUpperCase(),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.mint,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  _highlight(event.title, query),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${event.venue} · ${Formatters.time(event.startTime)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
                if (category != null && category.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.teal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, color: AppColors.teal),
        ],
      ),
    );
  }

  TextSpan _highlight(String title, String query) {
    final match = query.isEmpty
        ? null
        : RegExp(
            RegExp.escape(query),
            caseSensitive: false,
            unicode: true,
          ).firstMatch(title);
    if (match == null) {
      return TextSpan(text: title, style: AppTextStyles.title);
    }
    return TextSpan(
      style: AppTextStyles.title,
      children: [
        TextSpan(text: title.substring(0, match.start)),
        TextSpan(
          text: title.substring(match.start, match.end),
          style: const TextStyle(
            color: AppColors.teal,
            fontWeight: FontWeight.w800,
          ),
        ),
        TextSpan(text: title.substring(match.end)),
      ],
    );
  }
}

class _NoSearchResults extends StatelessWidget {
  const _NoSearchResults({
    required this.categories,
    required this.onCategory,
    required this.onBrowse,
    required this.onClear,
  });

  final List<Category> categories;
  final ValueChanged<String> onCategory;
  final VoidCallback onBrowse;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        const TargetReveal(
          index: 2,
          child: Center(child: TargetOrbit(icon: Icons.search_off_rounded)),
        ),
        const SizedBox(height: 8),
        TargetReveal(
          index: 3,
          child: Column(
            children: [
              Text('No events match', style: AppTextStyles.h2),
              const SizedBox(height: 5),
              Text(
                'Try another keyword, or clear the filters to see every upcoming event.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium,
              ),
            ],
          ),
        ),
        if (categories.isNotEmpty) ...[
          const SizedBox(height: 14),
          TargetReveal(
            index: 4,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in categories.take(3))
                  EPChip(
                    label: category.name,
                    onTap: () => onCategory(category.id),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        TargetReveal(
          index: 5,
          child: EPPrimaryButton(
            label: 'Browse all events',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: onBrowse,
          ),
        ),
        const SizedBox(height: 10),
        TargetReveal(
          index: 6,
          child: EPOutlineButton(label: 'Clear search', onPressed: onClear),
        ),
      ],
    );
  }
}
