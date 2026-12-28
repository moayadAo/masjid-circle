import 'package:flutter/foundation.dart';

enum HomeTab {
  children('أبنائي'),
  news('المستجدات'),
  settings('الإعدادات');

  const HomeTab(this.label);
  final String label;
}

/// Which part of the home screen is open. Kept outside of it, because a
/// pressed notification opens the news from anywhere.
class HomeTabs extends ValueNotifier<HomeTab> {
  HomeTabs() : super(HomeTab.children);
}
