import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/lists/list_state.dart';
import 'package:masjid_core/remote/remote_cubit.dart';
import 'package:masjid_core/widgets/app_button.dart';
import 'package:masjid_core/widgets/list_state_view.dart';
import 'package:masjid_core/widgets/states/loading_indicator.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/children/data/child.dart';
import 'package:masjid_parents/feature/children/presentation/children_cubit.dart';
import 'package:masjid_parents/feature/children/widgets/child_card.dart';
import 'package:masjid_parents/routing/routes.dart';

/// The first screen: every child with the figures of today.
class ChildrenTab extends StatelessWidget {
  const ChildrenTab({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = getIt<ChildrenCubit>();
    return BlocBuilder<ChildrenCubit, RemoteState<List<Child>>>(
      bloc: cubit,
      builder: (context, state) {
        final add = AppButton.secondary(
          label: 'إضافة ابن',
          icon: Icons.person_add_alt_rounded,
          onPressed: () => context.push(Routes.link),
        );
        final hasChildren = state.data?.isNotEmpty ?? false;
        return Column(
          children: [
            Expanded(
              child: ListStateView(
                state: ListState(items: state.data, failure: state.failure),
                onRefresh: cubit.load,
                loading: const LoadingIndicator(),
                emptyIcon: Icons.people_outline_rounded,
                emptyText:
                    'لا أبناء مرتبطين بحسابك. اطلب بطاقة ربط من إدارة '
                    'المسجد ثم أضف ابنك.',
                emptyAction: add,
                itemBuilder: (context, child) => ChildCard(
                  child: child,
                  onTap: () => context.push(Routes.child(child.id)),
                ),
              ),
            ),
            if (hasChildren)
              Padding(padding: const EdgeInsets.all(AppSpacing.md), child: add),
          ],
        );
      },
    );
  }
}
