import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masjid_core/constant/export_theme_files.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';
import 'package:masjid_parents/core/di.dart';
import 'package:masjid_parents/feature/children/widgets/children_tab.dart';
import 'package:masjid_parents/feature/feed/data/feed_repository.dart';
import 'package:masjid_parents/feature/feed/presentation/feed_cubit.dart';
import 'package:masjid_parents/feature/feed/widgets/feed_tab.dart';
import 'package:masjid_parents/feature/settings/presentation/settings_tab.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _titles = ['أبنائي', 'المستجدات', 'الإعدادات'];
  static const _feedTab = 1;

  final _feed = FeedCubit(getIt());
  int _tab = 0;

  void _choose(int tab) {
    if (tab == _feedTab) {
      unawaited(_feed.state.items == null ? _feed.load() : _feed.refresh());
    }
    setState(() => _tab = tab);
  }

  @override
  void dispose() {
    unawaited(_feed.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _feed,
    child: PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (left, _) {
        if (!left) _choose(0);
      },
      child: Scaffold(
        appBar: PageAppBar(title: _titles[_tab]),
        body: IndexedStack(
          index: _tab,
          children: const [ChildrenTab(), FeedTab(), SettingsTab()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _choose,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.people_outline_rounded),
              selectedIcon: const Icon(Icons.people_rounded),
              label: _titles[0],
            ),
            NavigationDestination(
              icon: const _UnreadBadge(Icons.notifications_outlined),
              selectedIcon: const _UnreadBadge(Icons.notifications_rounded),
              label: _titles[1],
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: _titles[2],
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
