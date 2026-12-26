import 'package:flutter/material.dart';

import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_tabs.dart';
import 'package:masjid/feature/circles/presentation/pages/circle_details/circle_details_view.dart';

class CircleDetailsPage extends StatelessWidget {
  final int circleId;
  final String circleName;

  /// The first one the user may see, when null or not theirs to see.
  final CircleTab? initialTab;

  const CircleDetailsPage({
    super.key,
    required this.circleId,
    required this.circleName,
    this.initialTab,
  });

  @override
  Widget build(BuildContext context) {
    return CircleDetailsView(
      circleId: circleId,
      circleName: circleName,
      initialTab: initialTab,
    );
  }
}
