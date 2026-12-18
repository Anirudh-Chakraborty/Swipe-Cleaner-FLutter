import 'package:material_ui/material_ui.dart';

class SwipeCleanerApp extends StatelessWidget {
  const SwipeCleanerApp({super.key});

  @override
  Widget build(BuildContext context) {
    const name = 'Swipe Cleaner';
    return const MaterialApp(
      title: name,
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: Center(child: Text(name))),
    );
  }
}
