import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/l10n/gen/app_localizations.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';

void main() {
  group('NumericKeypadController', () {
    int typed(int initial, List<String> keys, {int maxDigits = 7}) {
      final controller = NumericKeypadController(
        initialValue: initial,
        maxDigits: maxDigits,
      );
      keys.forEach(controller.pressKey);
      return controller.intValue;
    }

    test('el primer dígito reemplaza lo que había y los demás se agregan', () {
      expect(typed(1, ['2', '0']), 20);
      expect(typed(250, ['3', '00']), 300);
      expect(typed(0, ['2', '0']), 20);
      // Aunque el valor ya ocupe todo el espacio.
      expect(typed(98765, ['1', '2'], maxDigits: 5), 12);
    });

    test('un cero primero también reemplaza', () {
      expect(typed(15, ['0']), 0);
      expect(typed(15, ['00', '7']), 7);
    });

    test('borrar primero corrige lo que había y después se agrega', () {
      expect(typed(125, ['del']), 12);
      expect(typed(125, ['del', '9']), 129);
      expect(typed(5, ['del', '3', '4']), 34);
    });

    test('sin escribir no cambia nada', () => expect(typed(125, []), 125));

    test('avisa que ya no reemplaza aunque quede el mismo número', () {
      final controller = NumericKeypadController(initialValue: 1);
      final seen = <bool>[];
      controller.addListener(() => seen.add(controller.replacesOnType));
      expect(controller.replacesOnType, isTrue);
      controller.pressKey('1');
      expect(controller.value, '1');
      expect(seen.last, isFalse);
      expect(NumericKeypadController().replacesOnType, isFalse);
    });
  });

  group('DecimalKeypadController', () {
    double typed(double initial, List<String> keys, {int maxChars = 6}) {
      final controller = DecimalKeypadController(
        initialValue: initial,
        maxChars: maxChars,
      );
      keys.forEach(controller.pressKey);
      return controller.doubleValue;
    }

    test('el primer dígito reemplaza lo que había y los demás se agregan', () {
      expect(typed(1, ['2', '0']), 20);
      expect(typed(1.25, ['3', ',', '5']), 3.5);
      expect(typed(1234.5, ['7'], maxChars: 6), 7);
    });

    test('la coma primero empieza en 0,', () {
      final controller = DecimalKeypadController(initialValue: 12.5)
        ..pressKey(',');
      expect(controller.formatted('es'), '0,');
      controller.pressKey('5');
      expect(controller.doubleValue, 0.5);
    });

    test('borrar primero corrige lo que había y después se agrega', () {
      expect(typed(1.5, ['del', '2', '5']), 1.25);
    });

    test('sin escribir no cambia nada', () => expect(typed(2.75, []), 2.75));
  });

  testWidgets('la hoja marca lo que se va a reemplazar', (tester) async {
    int? submitted;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => AppButton.primary(
              label: 'Abrir',
              onPressed: () async => submitted = await showNumericKeypadSheet(
                context,
                initialValue: 125,
              ),
            ),
          ),
        ),
      ),
    );
    Color markOf(String text) =>
        (tester
                    .widget<DecoratedBox>(
                      find
                          .ancestor(
                            of: find.text(text),
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration)
            .color!;

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    final marked = markOf('125');
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    expect(submitted, 125);

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.pump();
    await tester.tap(find.text('0'));
    await tester.pumpAndSettle();
    expect(markOf('20'), isNot(marked));
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    expect(submitted, 20);
  });
}
