// T230: a teacher's day without any connection, on a real device or emulator
// (`flutter test integration_test -d <device>`): 25 recitations through the halaqa screen with the
// network down, then every one reaches the server exactly once. The same scenario runs headless in
// CI as test/features/teacher/offline_day_test.dart. The server is an in-memory stand-in for
// `/sync/push`; the real one is exercised by test/e2e/server_sync_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/features/teacher/offline_day_scenario.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'airplane mode, 25 recitations, connection back: the server has all 25 once',
    runOfflineDay,
  );
}
