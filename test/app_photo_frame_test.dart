import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';

void main() {
  testWidgets(
    'AppPhotoFrame monta con FileImage sin romper hooks y cae al respaldo',
    (tester) async {
      final missing = File('${Directory.systemTemp.path}/no_existe_foto.jpg');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Row(
              children: [
                AppPhotoFrame(
                  width: 112,
                  height: 112,
                  image: FileImage(missing),
                  fallbackLabel: 'Polvorones',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AppPhotoFrame), findsOneWidget);
    },
  );

  testWidgets('el borde se ve entero también en las esquinas', (tester) async {
    const key = ValueKey('marco');
    // Una foto blanca: lo que no sea blanco es el borde.
    final photo = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(Colors.white, BlendMode.src);
      final image = await recorder.endRecording().toImage(20, 20);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    }))!;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: AppPhotoFrame(
              width: 100,
              height: 100,
              showBorder: true,
              image: MemoryImage(photo),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    final radius = AppRadius.cardBorder.topLeft.x;
    final outline = AppTheme.light().colorScheme.outline;
    final pixels = (await tester.runAsync(() async {
      final image = await tester
          .renderObject<RenderRepaintBoundary>(find.byKey(key))
          .toImage();
      return (await image.toByteData())!;
    }))!;
    // A 45° de la esquina, un punto adentro del arco.
    final corner = (radius - (radius - 1) * math.sqrt1_2).floor();
    for (final (x, y) in [
      (corner, corner),
      (99 - corner, corner),
      (corner, 99 - corner),
      (99 - corner, 99 - corner),
      (50, 0),
    ]) {
      final at = (y * 100 + x) * 4;
      final red = pixels.getUint8(at);
      expect(red, lessThan(160), reason: 'sin borde en ($x, $y)');
    }
    expect(pixels.getUint8((50 * 100 + 50) * 4), 255);
    expect((outline.r * 255).round(), lessThan(100));
  });
}
