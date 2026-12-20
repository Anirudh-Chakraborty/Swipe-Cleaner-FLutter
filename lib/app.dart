import 'package:material_ui/material_ui.dart';

import 'services/gallery_service.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/welcome_screen.dart';

class SwipeCleanerApp extends StatelessWidget {
  const SwipeCleanerApp({super.key, this.gallery = const AndroidGallery()});
  final GalleryService gallery;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Swipe Cleaner',
    debugShowCheckedModeBanner: false,
    theme: appTheme(false),
    darkTheme: appTheme(true),
    home: WelcomeScreen(gallery: gallery),
  );
}
