import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/children/widgets/children_tab.dart';
import 'package:masjid_parents/feature/feed/data/feed_repository.dart';
import 'package:masjid_parents/feature/feed/presentation/feed_cubit.dart';
import 'package:masjid_parents/feature/feed/widgets/feed_tab.dart';
import 'package:masjid_parents/feature/home/home_tab.dart';
import 'package:masjid_parents/feature/settings/presentation/settings_tab.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final HomeTabs _tabs = getIt();
  final _feed = FeedCubit(getIt());

  @override
  void initState() {
    super.initState();
    _tabs.addListener(_onTab);
    if (_tabs.value == HomeTab.news) _onTab();
  }

  void _onTab() {
    if (_tabs.value == HomeTab.news) {
      unawaited(_feed.state.items == null ? _feed.load() : _feed.refresh());
    }
    setState(() {});
  }

  @override
  void dispose() {
    _tabs.removeListener(_onTab);
    unawaited(_feed.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _feed,
    child: PopScope(
      canPop: _tabs.value == HomeTab.children,
      onPopInvokedWithResult: (left, _) {
        if (!left) _tabs.value = HomeTab.children;
      },
      child: Scaffold(
        appBar: PageAppBar(title: _tabs.value.label),
        body: IndexedStack(
          index: _tabs.value.index,
          children: const [ChildrenTab(), FeedTab(), SettingsTab()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tabs.value.index,
          onDestinationSelected: (i) => _tabs.value = HomeTab.values[i],
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.people_outline_rounded),
              selectedIcon: const Icon(Icons.people_rounded),
              label: HomeTab.children.label,
            ),
            NavigationDestination(
              icon: const _UnreadBadge(Icons.notifications_outlined),
              selectedIcon: const _UnreadBadge(Icons.notifications_rounded),
              label: HomeTab.news.label,
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: HomeTab.settings.label,
            ),
          ],
        ),
      ),
    ),
  );
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: getIt<FeedRepository>().unread,
    builder: (context, unread, _) => Badge(
      isLabelVisible: unread > 0,
      backgroundColor: context.colors.danger,
      textColor: context.colors.onDanger,
      label: Text(
        unread > 99 ? '99+' : '$unread',
        semanticsLabel: '$unread غير مقروءة',
      ),
      child: Icon(icon),
    ),
  );
}
