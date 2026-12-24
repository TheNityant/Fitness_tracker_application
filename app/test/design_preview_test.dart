import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:rep_together/api.dart';
import 'package:rep_together/model.dart';
import 'package:rep_together/store.dart';
import 'package:rep_together/ui.dart';

void main() {
  testWidgets('render actual Flutter screens with bundled fonts', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tz.initializeTimeZones();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      final loader = FontLoader('Manrope');
      for (final weight in [400, 500, 600, 700, 800]) {
        loader.addFont(rootBundle.load('assets/fonts/Manrope-$weight.ttf'));
      }
      await loader.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    });
    final s = AppStore(
      await SharedPreferences.getInstance(),
      FitnessApi(base: ''),
    );
    await s.start(const Profile(name: 'Preview guest'));
    for (var i = 0; i < 3; i++) {
      await s.log(
        Activity(
          id: 'preview$i',
          clientId: 'preview$i',
          kind: 'Walk',
          minutes: 10 + i * 5,
          date: dayKey(s.now.subtract(Duration(days: i))),
        ),
      );
    }
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: RepTogetherApp(store: s),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> capture(String name) async {
      // Force a complete raster, including unchanged retained header layers.
      void dirty(RenderObject object) {
        object.markNeedsPaint();
        object.visitChildren(dirty);
      }

      dirty(key.currentContext!.findRenderObject()!);
      await tester.pump();
      await tester.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.png,
        ))!.buffer.asUint8List();
        final file = File('build/design/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes);
        // ignore: avoid_print
        print('DESIGN_CAPTURE_$name=${base64Encode(bytes)}');
        image.dispose();
      });
    }

    for (final name in ['Today', 'Progress', 'Crew']) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(tester.takeException(), null);
      await capture(name);
    }
    await tester.ensureVisible(find.byTooltip('Settings and privacy'));
    await tester.tap(find.byTooltip('Settings and privacy'));
    await tester.pumpAndSettle();
    await capture('Settings');
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
