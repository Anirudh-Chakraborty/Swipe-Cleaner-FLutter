import 'package:flutter/widgets.dart';

import 'app.dart';
import 'services/local_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = LocalState();
  await state.load();
  runApp(SwipeCleanerApp(state: state));
}
