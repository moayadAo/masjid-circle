import 'package:masjid/feature/sync_center/widgets/sync_badge.dart';
import 'package:masjid_core/widgets/page_app_bar.dart';

class CircleDetailsAppBar extends PageAppBar {
  const CircleDetailsAppBar({super.key, required String circleName})
    : super(title: circleName, actions: const [SyncBadge()]);
}
