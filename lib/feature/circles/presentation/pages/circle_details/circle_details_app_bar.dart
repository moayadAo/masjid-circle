import 'package:masjid/core/widgets/page_app_bar.dart';
import 'package:masjid/feature/sync_center/widgets/sync_badge.dart';

class CircleDetailsAppBar extends PageAppBar {
  const CircleDetailsAppBar({super.key, required String circleName})
    : super(title: circleName, actions: const [SyncBadge()]);
}
