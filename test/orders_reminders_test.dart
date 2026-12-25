import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:recetas/app/app_viewmodel.dart';
import 'package:recetas/data/datasource/device/datasources.dart';
import 'package:recetas/data/repository/device/repositories.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/domain/model/device/models.dart';
import 'package:recetas/domain/model/settings/models.dart';
import 'package:recetas/domain/repository/batch/repositories.dart';
import 'package:recetas/domain/repository/commerce/repositories.dart';
import 'package:recetas/domain/repository/onboarding/repositories.dart';
import 'package:recetas/domain/repository/settings/repositories.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Guarda lo que quedaría programado en el teléfono.
class _FakeNotificationsDt extends Fake implements NotificationsDt {
  final Map<int, ({DateTime fireAt, String title, String body, String payload})>
  pending = {};

  @override
  Stream<NotificationTapEvent> get onTap => const Stream.empty();

  @override
  Future<bool> areNotificationsEnabled() async => true;

  @override
  Future<void> schedule({
    required int id,
    required String channelId,
    required String channelName,
    required String channelDescription,
    required String title,
    required String body,
    required DateTime fireAt,
    required NotificationTapEvent payload,
    required bool highPriorityAlarm,
    String? soundName,
  }) async => pending[id] = (
    fireAt: fireAt,
    title: title,
    body: body,
    payload: payload.encode(),
  );

  @override
  Future<void> cancel(int id) async => pending.remove(id);

  @override
  Future<void> cancelAll() async => pending.clear();
}

void main() {
  late _FakeNotificationsDt phone;
  late OrderRepository orders;
  late SettingsRepository settings;
  AppViewModel? app;

  setUpAll(sqfliteFfiInit);

  AppViewModel openApp() => AppViewModel(
    settings,
    getIt<OnboardingRepository>(),
    NotificationsRepositoryImpl(phone),
    getIt<BatchRepository>(),
    orders,
  );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 60));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetDI();
    await initializeDI(
      dbFactory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    await getIt<OnboardingRepository>().startWithSampleData();
    phone = _FakeNotificationsDt();
    orders = getIt<OrderRepository>();
    settings = getIt<SettingsRepository>();
    await settings.setNotificationPermission(
      AppNotificationPermissionState.granted,
    );
  });

  tearDown(() async {
    app?.dispose();
    app = null;
    await resetDI();
  });

  final today = DateTime.now();
  DateTime day(int offset) =>
      DateTime.utc(today.year, today.month, today.day + offset);

  CustomerOrderDraft draft({String? id, int dueIn = 5}) => CustomerOrderDraft(
    id: id,
    customerName: 'María',
    dueDay: day(dueIn),
    dueMinutes: 15 * 60,
    lines: const [
      OrderLine(productId: 'prod_polvorones', units: 2, unitPriceCup: 100),
    ],
  );

  test('programa, cambia y quita un solo recordatorio por encargo', () async {
    app = openApp();
    final id = await orders.saveOrder(draft());
    await settle();
    final reminder = phone.pending.values.single;
    expect(
      reminder.fireAt,
      DateTime(today.year, today.month, today.day + 4, 18),
    );
    expect(reminder.title, 'El encargo de María es mañana');
    expect(reminder.body, '2 polvorones · a las 15:00');
    expect(reminder.payload, 'openOrder|$id');

    await orders.saveOrder(draft(id: id, dueIn: 9));
    await settle();
    expect(phone.pending.values.single.fireAt.day, day(8).day);

    await orders.deliverOrder(id);
    await settle();
    expect(phone.pending, isEmpty);

    await orders.reopenOrder(id);
    await settle();
    expect(phone.pending, hasLength(1));

    await orders.cancelOrder(id, keepAdvance: false);
    await settle();
    expect(phone.pending, isEmpty);
  });

  test('un encargo ya atrasado no suena al abrir la app', () async {
    await orders.saveOrder(draft(dueIn: -1));
    app = openApp();
    await settle();
    expect(phone.pending, isEmpty);
  });

  test('sin permiso se guarda igual y se programa al darlo', () async {
    await settings.setNotificationPermission(
      AppNotificationPermissionState.unasked,
    );
    app = openApp();
    await orders.saveOrder(draft());
    await settle();
    expect(await orders.getPendingOrders(), hasLength(1));
    expect(phone.pending, isEmpty);

    await settings.setNotificationPermission(
      AppNotificationPermissionState.granted,
    );
    await settle();
    expect(phone.pending, hasLength(1));
  });

  test('al reiniciar tras recuperar una copia vuelven a programarse', () async {
    await orders.saveOrder(draft());
    await phone.cancelAll();
    app = openApp();
    await settle();
    expect(phone.pending, hasLength(1));
  });
}
