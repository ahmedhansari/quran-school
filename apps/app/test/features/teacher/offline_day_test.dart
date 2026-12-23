import 'package:flutter_test/flutter_test.dart';

import 'offline_day_scenario.dart';

void main() {
  testWidgets(
    'T230: airplane mode, 25 recitations, connection back: the server has all 25 once',
    runOfflineDay,
  );
}
