import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../core/utils/validators.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Category management (FR-ADM-04, BR-17): create, rename,
/// activate/deactivate. Every change is audit-logged server-side.
class AdminCategoriesScreen extends ConsumerWidget {
  const AdminCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(allCategoriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: categoriesAsync.when(
        data: (categories) => ListView(
          padding: const EdgeInsets.all(AppDimensions.lg),
          children: [
            AppButton(
              label: 'Add category',
              icon: Icons.add_rounded,
              onPressed: () async {
                final name = await AppDialogs.input(
                  context: context,
                  title: 'New category',
                  hint: 'e.g. Workshop',
                  validator: (v) =>
                      Validators.required(v, field: 'Category name'),
                );
                if (name == null || !context.mounted) return;
                try {
                  await ref
                      .read(adminRepositoryProvider)
                      .createCategory(name);
                  ref.invalidate(allCategoriesProvider);
                  ref.invalidate(categoriesProvider);
                  if (context.mounted) {
                    context.showSuccess('Category created.');
                  }
                } catch (e) {
                  if (context.mounted) {
                    context.showError(ErrorMessages.friendly(e));
                  }
                }
              },
            ),
            const VSpace(AppDimensions.lg),
            if (categories.isEmpty)
              const EmptyState(
                title: 'No categories yet',
                message: 'Create categories so organizers can use them.',
                icon: Icons.category_outlined,
              )
            else
              for (final c in categories)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.md),
                  child: AppCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name, style: AppTextStyles.title),
                              Text(
                                c.isActive ? 'Active' : 'Deactivated',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () async {
                            final name = await AppDialogs.input(
                              context: context,
                              title: 'Rename category',
                              hint: 'Category name',
                              initialValue: c.name,
                              validator: (v) => Validators.required(
                                v,
                                field: 'Category name',
                              ),
                            );
                            if (name == null || !context.mounted) return;
                            try {
                              await ref
                                  .read(adminRepositoryProvider)
                                  .renameCategory(c.id, name);
                              ref.invalidate(allCategoriesProvider);
                              ref.invalidate(categoriesProvider);
                              if (context.mounted) {
                                context.showSuccess('Category renamed.');
                              }
                            } catch (e) {
                              if (context.mounted) {
                                context.showError(
                                  ErrorMessages.friendly(e),
                                );
                              }
                            }
                          },
                        ),
                        Switch(
                          value: c.isActive,
                          onChanged: (active) async {
                            try {
                              await ref
                                  .read(adminRepositoryProvider)
                                  .setCategoryActive(c.id, active);
                              ref.invalidate(allCategoriesProvider);
                              ref.invalidate(categoriesProvider);
                              if (context.mounted) {
                                context.showSuccess(
                                  active
                                      ? 'Category activated.'
                                      : 'Category deactivated.',
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                context.showError(
                                  ErrorMessages.friendly(e),
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: ErrorMessages.friendly(e)),
      ),
    );
  }
}
