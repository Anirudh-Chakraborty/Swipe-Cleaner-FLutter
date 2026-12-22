import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_cleaner/features/cleaner/clean_session.dart';
import 'package:swipe_cleaner/features/cleaner/quick_clean.dart';
import 'package:swipe_cleaner/services/gallery_service.dart';

import 'widget_test.dart' show FakeGallery;

class Photos extends FakeGallery {
  Photos() : super(PhotoAccess.full) {
    current = PhotoAccess.full;
  }
  bool fail = false, missing = false;
  final requests = <int>[];
  int pages = 0;
  @override
  Future<List<GalleryPhoto>> photos({int? beforeId}) async {
    pages++;
    if (fail) throw StateError('offline');
    final first = (beforeId ?? 20002) - 1;
    return [
      for (int i = first; i > first - 60 && i > 0; i--)
        (
          id: i,
          width: 1,
          bytes: 1024,
          height: 1,
          albumId: null,
          album: i == 1 ? 'Screenshots' : 'Camera',
        ),
    ];
  }

  @override
  Future<Uint8List?> thumbnail(int id) async {
    requests.add(id);
    return missing
        ? null
        : base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
          );
  }
}

void main() {
  test(
    '20001 photos, bounded previews, duplicate decisions and consecutive undo',
    () async {
      final photos = Photos();
      final s = CleanSession(photos, 'All Photos', 20001);
      await s.loadPage();
      await s.preview();
      expect(photos.requests, [20001, 20000, 19999]);
      for (int i = 20001; i > 0; i--) {
        await s.loadPage();
        expect(s.current, i);
        s.decide(i, Choice.delete);
        s.decide(i, Choice.keep);
      }
      expect(photos.pages, 334);
      expect(s.progress, 1);
      expect(s.kept, 0);
      s.undo();
      s.undo();
      expect(s.current, 2);
      expect(s.remaining, 2);
      s.decide(2, Choice.keep);
      expect(s.marked.length, 19999);
      expect(s.kept, 1);
      expect(s.progress, 20000 / 20001);
    },
  );
  test('sparse screenshot category crosses pages', () async {
    final s = CleanSession(Photos(), 'Screenshots', 1);
    await s.loadPage();
    expect(s.current, 1);
  });
  Future<void> open(
    WidgetTester t,
    Photos photos, {
    bool narrow = false,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = Size(narrow ? 320 : 390, 884);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: t.view.physicalSize,
            textScaler: TextScaler.linear(narrow ? 2 : 1),
          ),
          child: QuickClean(gallery: photos, source: 'All Photos', total: 2),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String label) async {
    await t.ensureVisible(find.text(label));
    await t.tap(find.text(label));
    await t.pumpAndSettle();
  }

  testWidgets(
    'vertical, short and diagonal cancel, left marks, right keeps, undo final twice',
    (t) async {
      await open(t, Photos());
      Future<void> drag(double x, double y) async {
        await t.timedDrag(
          find.byType(Image),
          Offset(x, y),
          const Duration(milliseconds: 500),
        );
        await t.pumpAndSettle();
      }

      await drag(0, 150);
      await drag(0, -150);
      await drag(60, 0);
      await drag(150, 150);
      expect(find.textContaining('0 of 2'), findsOneWidget);
      await drag(-180, 0);
      expect(find.textContaining('1 marked'), findsOneWidget);
      await drag(180, 0);
      expect(find.text('Session complete'), findsOneWidget);
      expect(find.textContaining('1 kept'), findsOneWidget);
      await tap(t, 'Undo');
      await tap(t, 'Undo');
      expect(find.textContaining('0 of 2'), findsOneWidget);
    },
  );
  testWidgets(
    'rapid taps, early finish and cancel discard on narrow large text',
    (t) async {
      await open(t, Photos(), narrow: true);
      await t.ensureVisible(find.text('Keep'));
      await t.tap(find.text('Keep'));
      await t.tap(find.text('Keep'));
      await t.pumpAndSettle();
      expect(find.textContaining('1 of 2'), findsOneWidget);
      await tap(t, 'Finish');
      await tap(t, 'Return Home');
      await tap(t, 'Cancel');
      expect(find.text('Session complete'), findsOneWidget);
    },
  );
  testWidgets('page retry, unavailable thumbnail and revoked access', (
    t,
  ) async {
    final photos = Photos()..fail = true;
    await open(t, photos);
    expect(find.text('Could not load photos'), findsOneWidget);
    photos.fail = false;
    photos.missing = true;
    await tap(t, 'Retry');
    expect(find.text('Preview unavailable'), findsOneWidget);
    photos.current = PhotoAccess.denied;
    await tap(t, 'Retry');
    expect(find.text('Photo access revoked'), findsOneWidget);
  });
}
