import 'package:material_ui/material_ui.dart';

import 'services/gallery_service.dart';
import 'services/local_state.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/welcome_screen.dart';

class SwipeCleanerApp extends StatefulWidget {
  const SwipeCleanerApp({
    super.key,
    this.gallery = const AndroidGallery(),
    this.state,
  });
  final GalleryService gallery;
  final LocalState? state;
  @override
  State<SwipeCleanerApp> createState() => _AppState();
}

class _AppState extends State<SwipeCleanerApp> {
  late final local = widget.state ?? LocalState();
  late final Widget initial = local.onboarded
      ? HomeScreen(gallery: widget.gallery, requestAccess: false)
      : WelcomeScreen(gallery: widget.gallery);
  @override
  Widget build(BuildContext context) => LocalScope(
    notifier: local,
    child: ListenableBuilder(
      listenable: local,
      builder: (_, child) => MaterialApp(
        title: 'Swipe Cleaner',
        debugShowCheckedModeBanner: false,
        themeMode: local.mode,
        theme: appTheme(false),
        darkTheme: appTheme(true),
        home: initial,
      ),
    ),
  );
}
