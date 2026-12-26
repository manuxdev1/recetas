# CONTEXT.md — Contexto del proyecto Recetas

> Documentación viva de la arquitectura actual y estado de implementación.
> Reglas obligatorias detalladas: **`RULES.md`**.

---

## Propósito del producto
Aplicación móvil Android e iOS (Flutter) para un panadero artesanal que vende unidades sueltas (polvorones, panqué, pan) en casa y en puntos de venta. Permite conocer costo por tanda, costo unitario, calidad, ganancia real vs. dinero en bolsillo, cobros pendientes y frescura en puntos de venta. Todo el detalle funcional está en `PRODUCT.md` y el mapa de pantallas en `handoff/Pantallas.md` (`S01–S65`, `N1–N3`).

---

## Stack y arquitectura
- **Framework:** Flutter `3.38.10` / Dart `3.10.9` (fijado en `.fvmrc`).
- **Arquitectura:** Clean Architecture + MVVM modularizada por capas (`domain`, `data`, `di`, `ui`).
- **State management:** Stacked (`BaseViewModel`, `IndexTrackingViewModel`, `StackedView`, `StackedRouter`).
- **DI:** GetIt (`lib/di/`, instancia global `getIt`) con registros separados por capa (`appLocator`, `dataLocator`, `domainLocator`, `viewLocator`).
- **Persistencia local:** `sqflite` (`LocalDatabaseDt` / `LocalDatabaseImplDt`, base `recetas.db` versión 11 con 25 tablas) + `shared_preferences` (`LocalPreferencesDt`).
- **UI reactiva local:** `flutter_hooks` (`HookWidget`) para widgets puramente visuales.
- **Localización:** `flutter_localizations` + `gen-l10n` (`es` plantilla + `en`).
- **Dirección visual:** `1b Papel de panadería` + barra inferior `2c Etiqueta colgante` (`handoff/CLAUDE.md`).

### Flujo obligatorio de capas
```text
View → ViewModel → Repository → DataSource → (LocalDatabaseDt | LocalPreferencesDt | internet (solo recetas) | futuro API REST / Sync)
```

---

## Esquema SQLite (`recetas.db`, versión 11)
Tablas creadas en `LocalDatabaseImplDt._onCreate` / `_onUpgrade`:
- **Configuración de catálogo, insumos y almacén:** `exchange_rates`, `supplies` (con `stock_quantity` y `min_stock`), `supply_purchases` (con `purchase_place`), `supply_conversions`, `supply_movements`, `products`, `recipe_versions` (con `preparation_notes`, `source_url` y `work_minutes`), `recipe_ingredients`, `recipe_stages`.
- **Producción y calidad:** `batches` (con `work_minutes`), `batch_ingredients`, `batch_extra_costs`, `batch_stages`, `batch_events`, `quality_checks` (con `photo_path` y `voice_note_path`), `bake_plan_items`.
- **Ventas, lugares y avisos:** `selling_points`, `selling_point_prices`, `deliveries`, `settlements`, `sales` (con `sale_group_id`), `losses`, `dismissed_alerts`, `orders`, `order_lines`.

---

## DI actual (`lib/di/`)

- **`app.locator.dart`:** `NavigationService`, `BottomSheetService`, `SnackbarService` (`registerLazySingleton`).
- **`data.locator.dart`:**
  - `LocalPreferencesDt` → `LocalPreferencesImplDt(SharedPreferences)` (`registerSingleton`).
  - `LocalDatabaseDt` → `LocalDatabaseImplDt` (`registerSingleton`, inicializado en bootstrap con `init()`).
  - `SettingsDt` / `SettingsRepository` (`registerLazySingleton`, inicializado en bootstrap).
  - `OnboardingDt` / `OnboardingRepository` (`registerLazySingleton`, inicializado en bootstrap).
  - `CatalogDt` / `CatalogRepository` (`registerLazySingleton`).
  - `RecipeShareRepository` (`RecipeFileImplDt`), `RecipeSourceRepository` (`RecipeWebImplDt`) y `RecipeSearchRepository` (`RecipeSearchImplDt`; guarda lo ya buscado en memoria mientras la app está abierta) (`registerLazySingleton`): traen recetas de un archivo, de un enlace o texto y de la búsqueda.
  - `BackupDt` (`registerSingleton`) / `BackupRepository` (`registerLazySingleton`).
  - `BatchDt` / `BatchRepository` (`registerLazySingleton`).
  - `CommerceDt` / `CommerceRepository` (`registerLazySingleton`).
  - `OrderDt` / `OrderRepository` (`registerLazySingleton`; escribe la venta de cada entrega con `CommerceDt.insertMixedSaleRows`).
  - `BakePlanDt` / `BakePlanRepository` (`registerLazySingleton`; junta `CatalogRepository`, `OrderRepository` y `BatchRepository`, y su `watchChanges` avisa también cuando cambian ellos).
  - `DashboardDt` / `DashboardRepository` (`registerLazySingleton`).
  - `NotificationsDt` / `NotificationsRepository` (`registerLazySingleton`, inicializado en bootstrap; `flutter_local_notifications` + `timezone` con degradación segura en tests).
  - `MediaDt` / `MediaRepository` (`registerLazySingleton`; `image_picker`, `record`, `audioplayers` y `path_provider` con degradación segura en tests).
- **`domain.locator.dart`:** reservado para contextos y casos de uso compartidos de dominio; cálculos de conversión de insumos, costo por tanda y precios redondeados centralizados en `lib/domain/model/catalog/cost_calculator.dart` (`SupplyCostMath`, `BatchCostMath`, `PriceMath`).
- **`view.locator.dart`:** `GuideShellBridge` + `GuideCoordinator` (`registerLazySingleton`, Showcase scope `recetas`); resto de ViewModels como `registerFactory` (`AppViewModel`, `WelcomeViewModel`, `GuideHubViewModel`, `ShellViewModel`, `HomeViewModel`, …).

---

## Rutas actuales (`lib/app/app.dart`)

```dart
@StackedApp(
  routes: [
    MaterialRoute(page: WelcomeView, initial: true),
    MaterialRoute(page: ShellView),
    MaterialRoute(page: BakeAdviceView),
    MaterialRoute(page: BakePlanView),
    MaterialRoute(page: BakeSelectView),
    MaterialRoute(page: BakeIngredientsView),
    MaterialRoute(page: BakeOvenView),
    MaterialRoute(page: RecordBatchView),
    CustomRoute(page: OvenTimerView, ...), // sube desde abajo
    MaterialRoute(page: QualityCheckView),
    MaterialRoute(page: QuickSaleView),
    MaterialRoute(page: DeliverView),
    MaterialRoute(page: SettlementView),
    MaterialRoute(page: QuickPurchaseView),
    MaterialRoute(page: SettingsView),
    MaterialRoute(page: GuideHubView),
    MaterialRoute(page: NotificationPermissionView),
    MaterialRoute(page: AlertsAdviceView),
    MaterialRoute(page: ReportsView),
    MaterialRoute(page: PriceCalculatorView),
    MaterialRoute(page: ProductDetailView),
    MaterialRoute(page: VersionDetailView),
    MaterialRoute(page: VersionEditorView),
    MaterialRoute(page: CompareVersionsView),
    MaterialRoute(page: ProductEditorView),
    MaterialRoute(page: RecipeReadyView),
    MaterialRoute(page: RecipeImportView),
    MaterialRoute(page: RecipePasteView),
    MaterialRoute(page: RecipeSearchView),
    MaterialRoute(page: SupplyDetailView),
    MaterialRoute(page: SupplyEditorView),
    MaterialRoute(page: ShoppingListView),
    MaterialRoute(page: OfferCompareView),
    MaterialRoute(page: StockCountView),
    MaterialRoute(page: PlacesView),
    MaterialRoute(page: PlaceEditorView),
    MaterialRoute(page: PlaceDetailView),
    MaterialRoute(page: PlaceReturnView),
    MaterialRoute(page: BatchDetailView),
    MaterialRoute(page: BatchEventsView),
    MaterialRoute(page: MixedSaleView),
    MaterialRoute(page: SaleDetailView),
    MaterialRoute(page: LossView),
    MaterialRoute(page: OrdersView),
    MaterialRoute(page: OrderDetailView),
    MaterialRoute(page: OrderEditorView),
    MaterialRoute(page: ComponentGalleryView),
  ],
)
```

Las 5 pestañas (`HomeView`, `BatchesView`, `SalesView`, `RecipesView`, `SuppliesView`) viven dentro de `ShellView` con la barra inferior `HangingTagNavBar` (2c) y badge reactivo en `Tandas`. En `RecetasApp`, la ruta inicial se resuelve dinámicamente según `OnboardingRepository.current.hasCompletedWelcome`.

---

## Estado actual de implementación

- [x] Base modular Clean Architecture + MVVM + DI por capas (`di/`) + Stacked Router.
- [x] Tema global claro y oscuro (`1b Papel de panadería`), `AppAnimations` y localización `es` / `en`.
- [x] Librería de widgets compartidos en `HookWidget` (`C01–C15` y helpers `motion/`).
- [x] Persistencia SQLite completa (`recetas.db`) y `SampleDataSeeder`.
- [x] **S01 Bienvenida** (`WelcomeView`): etiquetas animadas, CTA limpio y CTA **Ver cómo funciona la app** (sample + tour). El stack raíz evita empujar `/` debajo de `/shell-view`.
- [x] **Guía showcase (fases 1–5):** `showcaseview` + `lib/ui/guide/`. Tours multi-pantalla por segmentos (`GuideScript`): Inicio; Hornear S20→S21→S22→S23; Ventas→S31→S63; Recetas→S41; Insumos→S53; Lugares S60→S62→S63. Onboarding «Ver cómo funciona»: sample → S04 → Shell → cadena de 6 flujos → **S01 Welcome** reutilizada (`afterGuide`: textos de cierre, sin CTA del demo). Hub Guía: **si ya hay datos reales no carga sample**; al terminar/saltar un flujo del hub con sample activo se limpia el ejemplo (`.pre_sample` si hubo backup).
- [x] **S10 Inicio** (`HomeView`): `Ganancia real`, `Bolsillo` con nota dinámica, `En la calle`, `Por cobrar`, píldora viva del horno, avisos descartables, estado primera vez y targets de guía.
- [x] **S20 Tandas** (`BatchesView`): filtros por producto, secciones `En el horno`, `Falta revisar`, `Terminadas` y botón flotante `Hornear`.
- [x] **S21–S25 Flujo Hornear**: selección de producto/versión con aviso `"La última vez faltó"`, escala e ingredientes con precios congelados, etapas de horno y gastos extra, temporizador con anillo cónico y pantalla `"¡Listo!"`, y control de calidad con nota de voz (`C12`), foto (`C13`) y clonado a nueva versión.
- [x] **Fase 2B (cierre del uso diario):** **S31 Vender** (venta rápida FIFO con Deshacer), **S63 Llevar a un lugar**, **S64 Cuadre**, **S53 Compré** (con cálculo de impacto en recetas y Deshacer), más las pestañas en vivo **S30 Ventas** y **S50 Insumos**.
- [x] **Fase 3A (cargas, ajustes, avisos e inteligencia):** sistema global de cargas y espera **L1–L7** (`lib/ui/widgets/loading/`), **S02–S04** (`SettingsView`, hoja **Tasa del dólar**, `NotificationPermissionView` conectado a **S23**), actualización de **S10 Inicio** (campana y ajustes + `Ganancia real >` con selector de período en tarjeta héroe), **S11 Avisos y consejos** (`AlertsAdviceView`), **S12 Reportes** (`ReportsView`) y **S13 Calculadora de precio** (`PriceCalculatorView`).
- [x] **Fase 3B (módulo completo de Recetas `S40–S46`):** teclado decimal reutilizable (`showDecimalKeypadSheet`) y `QuantityFormat.decimal`, pestaña viva **S40 Recetas** con costo/margen por unidad, **S41 Producto**, **S42 Detalle de versión** (costo hoy + historial), **S43 Editor de versión** (clonado automático **S26** si ya tiene tandas), **S44 Comparar versiones**, **S45 Nuevo/editar producto** y **S46 Receta lista · costo y precio**.
- [x] **Soporte nativo iOS (junto a Android):** proyecto `ios/` configurado (`Info.plist` en `es`/`en` con descripciones de privacidad y orientación vertical, `LaunchScreen.storyboard` con fondo `#FFF4D6`), transición swipe-back (`AppIosPageTransitionsBuilder`), contraste global de barra de estado (`SystemUiOverlayStyle`), cierre de teclado al tocar fuera (`AppTextField`), ajuste de `SafeArea` para Home Indicator y `S02` adaptado a permisos de iOS.
- [x] **Fase 3C (Insumos `S51–S52` y Lugares `S60–S62`, `S65`):** migración SQLite v2 (`supply_conversions` y `selling_point_prices`), **S51 Detalle de insumo** (gráfica interactiva, recetas que lo usan, equivalencias e historial), **S52 Nuevo/editar insumo** (unidad de compra, equivalencias y caja de ejemplo en vivo), **S60 Lugares**, **S61 Nuevo/editar lugar** (precios por producto), **S62 Detalle de lugar** (frescura, sugerencia e historial de cuadres) y **S65 Traer de vuelta** (devolución a casa y pérdidas).
- [x] **Fase 3D (Tandas y ventas avanzadas `S27`, `S29`, `S32–S34` + integraciones nativas SO `N1–N3`, `C12`, `C13`):** migración SQLite v3–v4 (`batch_events`, `sales.sale_group_id`, `quality_checks.voice_note_path`), **S27 Detalle de tanda** (foto, ganancia, barra de distribución, nota de voz y movimientos), **S29 Cambios y percances** (5 tarjetas con impacto al costo en vivo y sincronización automática con `+5 min` del horno), **S32 Venta mixta** (reparto proporcional con candados, FIFO y Deshacer), **S33 Detalle de venta** (edición in-place y borrado seguro con respaldo), **S34 Pérdida** (en casa o en un lugar sin doble conteo y Deshacer), notificaciones locales Android/iOS (**N1** horno, **N2** cobro, **N3** frescura con enrutamiento al tocar) y plugins nativos de cámara/galería (`image_picker`) y micrófono/audio (`record` + `audioplayers`) detrás de `NotificationsRepository` y `MediaRepository`.
- [x] **Fase 4 (Almacén `S50–S55`, `S22`, `N4` + precisión contable + arranque L1 nativo):** motor unificado `SupplyCostMath`/`BatchCostMath`/`PriceMath`, SQLite v5 (`supplies.stock_quantity`, `supplies.min_stock`, `supply_movements`), descuento automático en `buy_unit` al hornear y ajuste en `S29`, **S50 Insumos** con switch `Almacén`/`Precios`, **S51 Detalle** con frasco animado, mínimo y capacidad en tandas, **S53 Compré** decimal y modo en serie, **S54 Para comprar** con lista copiable, **S55 Contar lo que hay** (con merma `count_loss` reflejada en `Ganancia real`), **S22** `"Sale del almacén"` y faltantes, notificación agrupada **N4**, íconos y splash **L1** nativos Android/iOS y captura segura de cámara/audio.
- [x] **Vibración al tocar (`AppHaptics`):** feedback háptico leve en controles táctiles (`Pressable`, botones, chips, teclado, nav) con preferencia global en **S02 Ajustes** (`hapticsEnabled`, persistida en `LocalPreferencesDt`, activa por defecto).
- [x] **Precio por envase y comparador de ofertas:** `PackageOffer` / `OfferComparison` (dominio puro) y hoja compartida `showPackagePriceSheet` en **S52**, **S53** y el alta rápida: con cuántos envases son, cuánto trae cada uno y el total, saca el precio por unidad. Los insumos nuevos se guardan por `L`, `kg`, `lb` o `u` (nunca `ml`, `g` ni `oz`, porque el precio es un entero en CUP); los existentes conservan su unidad y se avisa si el redondeo supera 1 %. `OfferCompareView` (desde **S50**) compara dos ofertas por la misma unidad; no guarda la comparación, pero «Anotar esta compra» lleva la ganadora a **S53** para el insumo que elija, con la cantidad ya en su unidad de compra (si no se sabe pasar, la pregunta).
- [x] **Copia de seguridad (sin backend):** **S02** arma un `.zip` con la base SQLite completa, las fotos, las notas de voz y los ajustes, y abre la hoja del sistema para sacarlo del teléfono. **S02** y **S01** la recuperan con `component/restore_backup/`: se revisa entera antes de tocar nada, reemplaza todo y reinicia la app. Una copia de un esquema más viejo pasa por `_onUpgrade`; una más nueva se rechaza.
- [x] **Compartir y abrir recetas (sin backend):** **S42** «Compartir receta» crea un `.zip` (`receta.json` + `foto.png`, sin precios, costos, ventas ni ids) y abre la hoja del sistema; **S40** «Traer receta» → «De un archivo» lo valida y abre `RecipeImportView`, que compara cada ingrediente con los insumos guardados (`SupplyMatcher`, `RecipeImportReview`) y deja cambiarlo, agregarlo, anotarlo para comprar o quitarlo. Todo se guarda en una sola transacción. Cualquier otra fuente (como un buscador) solo tiene que armar un `ImportedRecipe` y abrir esa pantalla. `UnitConverter.toBuyUnitFactor` devuelve 1.0 si no conoce el par de unidades: antes de confiar en él, usar `SupplyCostMath.isConvertible`.
- [x] **Traer una receta de un enlace o de un texto:** **S40** «Traer receta» → «De una página o un texto» abre `RecipePasteView`: un solo campo y `RecipeSourceRepository.read` decide si es enlace (`WebLink`) o texto (`RecipeTextParser`). `RecipeWebDt` baja la página (solo https, 15 s, 5 MB, 5 redirecciones) y `RecipePageDto` busca la receta en JSON-LD, microdatos y por último en lo que se ve; `IngredientLineParser` lee cada renglón y deja en `null` lo que no está claro. La foto de la página no se baja. «Cómo se hace» y el enlace se guardan en la versión (S42, S43) y viajan al clonarla y en el archivo compartido.
- [x] **Buscar recetas en internet:** **S40** «Traer receta» → «Buscar en internet» abre `RecipeSearchView`, que busca en el recetario de Wikilibros (`es.wikibooks.org/w/api.php`, sin clave). Con el enlace pegado son los dos únicos usos de internet, y los dos opcionales. **Una sola consulta** por tramo de 10 (`generator=search` + `prop=revisions`) trae los resultados con el texto de cada receta: tocar una ya no gasta datos. El filtro `hastemplate:"Artes culinarias/Datos de receta"` deja fuera índices y artículos. `WikiRecipeDto` lee esa plantilla y usa `IngredientLineParser` y `RecipeTextParser.build`; su «tiempo» es el total, así que **no** se pasa como tiempo de horno. «Tienes X de Y» sale de `RecipeImportReview.enoughCount`, lo mismo que dice la revisión. Las que no dicen cantidades (`FoundRecipe.isReadable`) no se importan: se ofrece abrirlas en `RecipePasteView` con su texto y su enlace. El programa se presenta como `RecipeBookApp/<versión>`, sin datos de nadie; por no dar un contacto, Wikimedia admite unas 10 consultas por minuto y dirección: un 429 se explica y no se vuelve a preguntar hasta que pase `Retry-After`. `RecipeNotesCard` pone «Wikilibros, licencia CC BY-SA» según el enlace (`WebLink.isWikibooks`), así que la licencia viaja con el enlace al clonar y al compartir.
- [x] **Encargos de clientes:** desde **S30** «Encargos» (`OrdersView` → `OrderEditorView` / `OrderDetailView`), con aviso en Inicio y recordatorio **N5** (lo programa `AppViewModel` al abrir la app y con cada cambio, así vuelve tras recuperar una copia). **Dinero:** no hay libro aparte. Entregar crea ventas normales por el precio completo (grupo `sg_order_<id>`) y `queryOrderMoneyMoves` saca de las columnas del encargo lo que falta para cuadrar: +adelanto el día que entró, −adelanto al entregar o devolver, y ganancia al quedárselo. Todo cálculo nuevo de `Bolsillo` o `Ganancia real` debe sumar esos movimientos. Borrar la venta reabre el encargo; esas ventas no se editan ni se restauran sueltas. `OrderNeeds.calculate` (dominio puro) reparte lo de casa del encargo más próximo al más lejano y da lo que falta hornear.
- [x] **Voy a hornear (plan y compra exacta):** `BakePlanView`, desde **S20**, **S54** y el detalle del encargo. Un solo plan; cada fila de `bake_plan_items` es una horneada en uno de los tamaños de `BakeScale.options` (lo que pasa de ×2 son varias filas). Lo que falta comprar no se guarda: `BakePlanShopping.calculate` (dominio puro) suma por insumo, convierte con `SupplyCostMath`, descuenta el almacén una vez y redondea hacia arriba; si no sabe pasar una medida lo manda a revisar en vez de calcular. Las sugerencias salen de `OrderRepository.getNeeds(alsoCovered:)` con lo del plan; lo que está en el horno o por revisar ya lo cuenta `getNeeds`. La horneada sale del plan en la misma transacción que crea la tanda (`NewBatchDraft.planItemId`). **S54** elige entre «Por el mínimo» y «Para hornear», y **S53** recibe las cantidades del plan.
- [x] **¿Qué horneo hoy?:** `BakeAdviceView`, desde la tarjeta de **S20** (se recalcula al volver a la app). `BakeAdvice.calculate` (dominio puro, recibe `now`) da hasta 3 consejos con razones como datos: encargos que hecho hoy llegarían frescos, luego lo que se acaba hoy o mañana según las ventas de 14 días (sin encargos, solo contando los días con algo que vender), luego si alcanzan los insumos y al final la ganancia por tanda (`null` si falta un precio o una medida). No aconseja más de lo que sigue sin vender y está en su último día. No guarda nada. Si no hay consejos pero sí algo en el plan (`plannedCount`), dice que ya está en el plan y lleva a él. **Cobertura de encargos:** `OrderNeeds` separa lo que hay en casa (`missingAtHome`), lo que cubre una tanda en curso (`inProgress`) y lo que falta hornear (`toBake`); entregar siempre exige unidades en casa.
- [x] **El valor de su tiempo (opcional):** `AppSettings.hourlyValueCup` (**S02**, `null` = apagado) enciende todo: sin él ninguna pantalla cambia, aunque haya minutos guardados. Es una lectura aparte: **nunca** entra en costos, `Ganancia real`, `Bolsillo` ni reportes de siempre. `recipe_versions.work_minutes` son los minutos con las manos ocupadas en una tanda, sin horno y **sin escalar** por tamaño; se editan en **S43** o en **S42** en el sitio (no crea versión). Cada tanda copia los suyos al crearse y ya no depende de la receta; se corrigen en **S27**. `WorkTimeMath` hace las cuentas y `WorkTimeCard` las enseña en **S42**, **S27**, **S12**, **S43** y **S13** (precio mínimo que paga la hora, sin tocar el sugerido); **S44** agrega una fila que no cuenta para el veredicto. Reportes toma las tandas *hechas* en el período con tiempo, costo completo y alguna venta o pérdida, enteras y con lo ganado hasta hoy. Los minutos viajan en la receta compartida; el valor de la hora, solo en la copia de seguridad.
- [x] **Dónde compró más barato:** `supply_purchases.purchase_place` (opcional, texto libre en **S53**) es dónde o a quién se lo compró; no tiene que ver con los puntos de venta («Lugares»). `purchasePlaceName` junta el mismo sitio escrito distinto y se guarda como la primera vez. `PlaceComparison.of` (dominio puro, recibe `now`) compara el último precio de cada sitio, pasado a la unidad de compra de hoy: solo compiten los de los últimos 30 días; los más viejos se ven con su fecha, sin ganar ni contar para la diferencia. Lo usan **S51** «Dónde te salió mejor» y la pista de **S54** (`CatalogRepository.getCheapestPlaces`). En **S53**, tras guardar, el botón pasa a «Listo» hasta que cambie insumo, cantidad o total; `savePurchase` es el único camino para guardar y no admite un segundo toque.

### Sonido iOS — causa raíz (2026-12-10)

**Síntoma:** UI sounds mudos (y a veces rutas de mic/foto que usan temp) con log:
`Couldn't resolve native function 'DOBJC_initializeApi' … Failed to load … objective_c.framework … incompatible platform (have 'iOS', need 'iOS-simulator')` (o al revés en device).

**Cadena:** `playSound` → `audioplayers` `AssetSource` → `AudioCache` → `path_provider` (temp) → `path_provider_foundation` **2.6** (FFI) → carga `objective_c.framework` (Flutter native assets).

**Causa:** ese `.framework` se embebe con **plataforma incorrecta** (binario de device en simulador o de simulador en el IPA AltStore). No es AVAudioSession ni el WAV; el player ni llega a reproducir.

**Mitigación:** `dependency_overrides: path_provider_foundation: 2.5.1` (plugin Pigeon, sin FFI; el propio changelog de 2.5.1 revierte el FFI «while FFI issues are investigated»). Tras cambiar el override: `flutter clean` y rebuild del IPA/simulador.
