// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// StackedNavigatorGenerator
// **************************************************************************

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:flutter/material.dart' as _i49;
import 'package:flutter/material.dart';
import 'package:recetas/domain/model/batch/models.dart' as _i51;
import 'package:recetas/domain/model/catalog/models.dart' as _i52;
import 'package:recetas/domain/model/commerce/models.dart' as _i53;
import 'package:recetas/ui/screen/alerts_advice/screens.dart' as _i19;
import 'package:recetas/ui/screen/bake_advice/screens.dart' as _i4;
import 'package:recetas/ui/screen/bake_ingredients/screens.dart' as _i7;
import 'package:recetas/ui/screen/bake_oven/screens.dart' as _i8;
import 'package:recetas/ui/screen/bake_plan/screens.dart' as _i5;
import 'package:recetas/ui/screen/bake_select/screens.dart' as _i6;
import 'package:recetas/ui/screen/batch_detail/screens.dart' as _i40;
import 'package:recetas/ui/screen/batch_events/screens.dart' as _i41;
import 'package:recetas/ui/screen/compare_versions/screens.dart' as _i25;
import 'package:recetas/ui/screen/component_gallery/screens.dart' as _i48;
import 'package:recetas/ui/screen/deliver/screens.dart' as _i13;
import 'package:recetas/ui/screen/guide_hub/screens.dart' as _i17;
import 'package:recetas/ui/screen/loss/screens.dart' as _i44;
import 'package:recetas/ui/screen/mixed_sale/screens.dart' as _i42;
import 'package:recetas/ui/screen/notification_permission/screens.dart' as _i18;
import 'package:recetas/ui/screen/offer_compare/screens.dart' as _i34;
import 'package:recetas/ui/screen/order_detail/screens.dart' as _i46;
import 'package:recetas/ui/screen/order_editor/screens.dart' as _i47;
import 'package:recetas/ui/screen/orders/screens.dart' as _i45;
import 'package:recetas/ui/screen/oven_timer/screens.dart' as _i10;
import 'package:recetas/ui/screen/place_detail/screens.dart' as _i38;
import 'package:recetas/ui/screen/place_editor/screens.dart' as _i37;
import 'package:recetas/ui/screen/place_return/screens.dart' as _i39;
import 'package:recetas/ui/screen/places/screens.dart' as _i36;
import 'package:recetas/ui/screen/price_calculator/screens.dart' as _i21;
import 'package:recetas/ui/screen/product_detail/screens.dart' as _i22;
import 'package:recetas/ui/screen/product_editor/screens.dart' as _i26;
import 'package:recetas/ui/screen/quality_check/screens.dart' as _i11;
import 'package:recetas/ui/screen/quick_purchase/screens.dart' as _i15;
import 'package:recetas/ui/screen/quick_sale/screens.dart' as _i12;
import 'package:recetas/ui/screen/recipe_import/screens.dart' as _i28;
import 'package:recetas/ui/screen/recipe_paste/screens.dart' as _i29;
import 'package:recetas/ui/screen/recipe_ready/screens.dart' as _i27;
import 'package:recetas/ui/screen/recipe_search/screens.dart' as _i30;
import 'package:recetas/ui/screen/record_batch/screens.dart' as _i9;
import 'package:recetas/ui/screen/reports/screens.dart' as _i20;
import 'package:recetas/ui/screen/sale_detail/screens.dart' as _i43;
import 'package:recetas/ui/screen/settings/screens.dart' as _i16;
import 'package:recetas/ui/screen/settlement/screens.dart' as _i14;
import 'package:recetas/ui/screen/shell/screens.dart' as _i3;
import 'package:recetas/ui/screen/shopping_list/screens.dart' as _i33;
import 'package:recetas/ui/screen/stock_count/screens.dart' as _i35;
import 'package:recetas/ui/screen/supply_detail/screens.dart' as _i31;
import 'package:recetas/ui/screen/supply_editor/screens.dart' as _i32;
import 'package:recetas/ui/screen/version_detail/screens.dart' as _i23;
import 'package:recetas/ui/screen/version_editor/screens.dart' as _i24;
import 'package:recetas/ui/screen/welcome/screens.dart' as _i2;
import 'package:recetas/ui/theme/theme.dart' as _i50;
import 'package:stacked/stacked.dart' as _i1;
import 'package:stacked_services/stacked_services.dart' as _i54;

class Routes {
  static const welcomeView = '/';

  static const shellView = '/shell-view';

  static const bakeAdviceView = '/bake-advice-view';

  static const bakePlanView = '/bake-plan-view';

  static const bakeSelectView = '/bake-select-view';

  static const bakeIngredientsView = '/bake-ingredients-view';

  static const bakeOvenView = '/bake-oven-view';

  static const recordBatchView = '/record-batch-view';

  static const ovenTimerView = '/oven-timer-view';

  static const qualityCheckView = '/quality-check-view';

  static const quickSaleView = '/quick-sale-view';

  static const deliverView = '/deliver-view';

  static const settlementView = '/settlement-view';

  static const quickPurchaseView = '/quick-purchase-view';

  static const settingsView = '/settings-view';

  static const guideHubView = '/guide-hub-view';

  static const notificationPermissionView = '/notification-permission-view';

  static const alertsAdviceView = '/alerts-advice-view';

  static const reportsView = '/reports-view';

  static const priceCalculatorView = '/price-calculator-view';

  static const productDetailView = '/product-detail-view';

  static const versionDetailView = '/version-detail-view';

  static const versionEditorView = '/version-editor-view';

  static const compareVersionsView = '/compare-versions-view';

  static const productEditorView = '/product-editor-view';

  static const recipeReadyView = '/recipe-ready-view';

  static const recipeImportView = '/recipe-import-view';

  static const recipePasteView = '/recipe-paste-view';

  static const recipeSearchView = '/recipe-search-view';

  static const supplyDetailView = '/supply-detail-view';

  static const supplyEditorView = '/supply-editor-view';

  static const shoppingListView = '/shopping-list-view';

  static const offerCompareView = '/offer-compare-view';

  static const stockCountView = '/stock-count-view';

  static const placesView = '/places-view';

  static const placeEditorView = '/place-editor-view';

  static const placeDetailView = '/place-detail-view';

  static const placeReturnView = '/place-return-view';

  static const batchDetailView = '/batch-detail-view';

  static const batchEventsView = '/batch-events-view';

  static const mixedSaleView = '/mixed-sale-view';

  static const saleDetailView = '/sale-detail-view';

  static const lossView = '/loss-view';

  static const ordersView = '/orders-view';

  static const orderDetailView = '/order-detail-view';

  static const orderEditorView = '/order-editor-view';

  static const componentGalleryView = '/component-gallery-view';

  static const all = <String>{
    welcomeView,
    shellView,
    bakeAdviceView,
    bakePlanView,
    bakeSelectView,
    bakeIngredientsView,
    bakeOvenView,
    recordBatchView,
    ovenTimerView,
    qualityCheckView,
    quickSaleView,
    deliverView,
    settlementView,
    quickPurchaseView,
    settingsView,
    guideHubView,
    notificationPermissionView,
    alertsAdviceView,
    reportsView,
    priceCalculatorView,
    productDetailView,
    versionDetailView,
    versionEditorView,
    compareVersionsView,
    productEditorView,
    recipeReadyView,
    recipeImportView,
    recipePasteView,
    recipeSearchView,
    supplyDetailView,
    supplyEditorView,
    shoppingListView,
    offerCompareView,
    stockCountView,
    placesView,
    placeEditorView,
    placeDetailView,
    placeReturnView,
    batchDetailView,
    batchEventsView,
    mixedSaleView,
    saleDetailView,
    lossView,
    ordersView,
    orderDetailView,
    orderEditorView,
    componentGalleryView,
  };
}

class StackedRouter extends _i1.RouterBase {
  final _routes = <_i1.RouteDef>[
    _i1.RouteDef(Routes.welcomeView, page: _i2.WelcomeView),
    _i1.RouteDef(Routes.shellView, page: _i3.ShellView),
    _i1.RouteDef(Routes.bakeAdviceView, page: _i4.BakeAdviceView),
    _i1.RouteDef(Routes.bakePlanView, page: _i5.BakePlanView),
    _i1.RouteDef(Routes.bakeSelectView, page: _i6.BakeSelectView),
    _i1.RouteDef(Routes.bakeIngredientsView, page: _i7.BakeIngredientsView),
    _i1.RouteDef(Routes.bakeOvenView, page: _i8.BakeOvenView),
    _i1.RouteDef(Routes.recordBatchView, page: _i9.RecordBatchView),
    _i1.RouteDef(Routes.ovenTimerView, page: _i10.OvenTimerView),
    _i1.RouteDef(Routes.qualityCheckView, page: _i11.QualityCheckView),
    _i1.RouteDef(Routes.quickSaleView, page: _i12.QuickSaleView),
    _i1.RouteDef(Routes.deliverView, page: _i13.DeliverView),
    _i1.RouteDef(Routes.settlementView, page: _i14.SettlementView),
    _i1.RouteDef(Routes.quickPurchaseView, page: _i15.QuickPurchaseView),
    _i1.RouteDef(Routes.settingsView, page: _i16.SettingsView),
    _i1.RouteDef(Routes.guideHubView, page: _i17.GuideHubView),
    _i1.RouteDef(
      Routes.notificationPermissionView,
      page: _i18.NotificationPermissionView,
    ),
    _i1.RouteDef(Routes.alertsAdviceView, page: _i19.AlertsAdviceView),
    _i1.RouteDef(Routes.reportsView, page: _i20.ReportsView),
    _i1.RouteDef(Routes.priceCalculatorView, page: _i21.PriceCalculatorView),
    _i1.RouteDef(Routes.productDetailView, page: _i22.ProductDetailView),
    _i1.RouteDef(Routes.versionDetailView, page: _i23.VersionDetailView),
    _i1.RouteDef(Routes.versionEditorView, page: _i24.VersionEditorView),
    _i1.RouteDef(Routes.compareVersionsView, page: _i25.CompareVersionsView),
    _i1.RouteDef(Routes.productEditorView, page: _i26.ProductEditorView),
    _i1.RouteDef(Routes.recipeReadyView, page: _i27.RecipeReadyView),
    _i1.RouteDef(Routes.recipeImportView, page: _i28.RecipeImportView),
    _i1.RouteDef(Routes.recipePasteView, page: _i29.RecipePasteView),
    _i1.RouteDef(Routes.recipeSearchView, page: _i30.RecipeSearchView),
    _i1.RouteDef(Routes.supplyDetailView, page: _i31.SupplyDetailView),
    _i1.RouteDef(Routes.supplyEditorView, page: _i32.SupplyEditorView),
    _i1.RouteDef(Routes.shoppingListView, page: _i33.ShoppingListView),
    _i1.RouteDef(Routes.offerCompareView, page: _i34.OfferCompareView),
    _i1.RouteDef(Routes.stockCountView, page: _i35.StockCountView),
    _i1.RouteDef(Routes.placesView, page: _i36.PlacesView),
    _i1.RouteDef(Routes.placeEditorView, page: _i37.PlaceEditorView),
    _i1.RouteDef(Routes.placeDetailView, page: _i38.PlaceDetailView),
    _i1.RouteDef(Routes.placeReturnView, page: _i39.PlaceReturnView),
    _i1.RouteDef(Routes.batchDetailView, page: _i40.BatchDetailView),
    _i1.RouteDef(Routes.batchEventsView, page: _i41.BatchEventsView),
    _i1.RouteDef(Routes.mixedSaleView, page: _i42.MixedSaleView),
    _i1.RouteDef(Routes.saleDetailView, page: _i43.SaleDetailView),
    _i1.RouteDef(Routes.lossView, page: _i44.LossView),
    _i1.RouteDef(Routes.ordersView, page: _i45.OrdersView),
    _i1.RouteDef(Routes.orderDetailView, page: _i46.OrderDetailView),
    _i1.RouteDef(Routes.orderEditorView, page: _i47.OrderEditorView),
    _i1.RouteDef(Routes.componentGalleryView, page: _i48.ComponentGalleryView),
  ];

  final _pagesMap = <Type, _i1.StackedRouteFactory>{
    _i2.WelcomeView: (data) {
      final args = data.getArgs<WelcomeViewArguments>(
        orElse: () => const WelcomeViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i2.WelcomeView(key: args.key, afterGuide: args.afterGuide),
        settings: data,
      );
    },
    _i3.ShellView: (data) {
      final args = data.getArgs<ShellViewArguments>(
        orElse: () => const ShellViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i3.ShellView(key: args.key),
        settings: data,
      );
    },
    _i4.BakeAdviceView: (data) {
      final args = data.getArgs<BakeAdviceViewArguments>(
        orElse: () => const BakeAdviceViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i4.BakeAdviceView(key: args.key),
        settings: data,
      );
    },
    _i5.BakePlanView: (data) {
      final args = data.getArgs<BakePlanViewArguments>(
        orElse: () => const BakePlanViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i5.BakePlanView(key: args.key),
        settings: data,
      );
    },
    _i6.BakeSelectView: (data) {
      final args = data.getArgs<BakeSelectViewArguments>(
        orElse: () => const BakeSelectViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i6.BakeSelectView(
          key: args.key,
          initialProductId: args.initialProductId,
        ),
        settings: data,
      );
    },
    _i7.BakeIngredientsView: (data) {
      final args = data.getArgs<BakeIngredientsViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i7.BakeIngredientsView(
          key: args.key,
          draft: args.draft,
          previousBatchNumber: args.previousBatchNumber,
          inheritedStages: args.inheritedStages,
        ),
        settings: data,
      );
    },
    _i8.BakeOvenView: (data) {
      final args = data.getArgs<BakeOvenViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i8.BakeOvenView(
          key: args.key,
          draft: args.draft,
          previousBatchNumber: args.previousBatchNumber,
          inheritedStages: args.inheritedStages,
        ),
        settings: data,
      );
    },
    _i9.RecordBatchView: (data) {
      final args = data.getArgs<RecordBatchViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i9.RecordBatchView(key: args.key, draft: args.draft),
        settings: data,
      );
    },
    _i10.OvenTimerView: (data) {
      final args = data.getArgs<OvenTimerViewArguments>(nullOk: false);
      return _i49.PageRouteBuilder<dynamic>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            _i10.OvenTimerView(key: args.key, batchId: args.batchId),
        settings: data,
        transitionsBuilder: data.transition ?? _i50.AppRouteTransitions.slideUp,
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 280),
      );
    },
    _i11.QualityCheckView: (data) {
      final args = data.getArgs<QualityCheckViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i11.QualityCheckView(key: args.key, batchId: args.batchId),
        settings: data,
      );
    },
    _i12.QuickSaleView: (data) {
      final args = data.getArgs<QuickSaleViewArguments>(
        orElse: () => const QuickSaleViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i12.QuickSaleView(
          key: args.key,
          initialProductId: args.initialProductId,
        ),
        settings: data,
      );
    },
    _i13.DeliverView: (data) {
      final args = data.getArgs<DeliverViewArguments>(
        orElse: () => const DeliverViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i13.DeliverView(
          key: args.key,
          initialSellingPointId: args.initialSellingPointId,
          prefillProductId: args.prefillProductId,
          prefillUnits: args.prefillUnits,
        ),
        settings: data,
      );
    },
    _i14.SettlementView: (data) {
      final args = data.getArgs<SettlementViewArguments>(
        orElse: () => const SettlementViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i14.SettlementView(
          key: args.key,
          initialSellingPointId: args.initialSellingPointId,
        ),
        settings: data,
      );
    },
    _i15.QuickPurchaseView: (data) {
      final args = data.getArgs<QuickPurchaseViewArguments>(
        orElse: () => const QuickPurchaseViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i15.QuickPurchaseView(
          key: args.key,
          initialSupplyId: args.initialSupplyId,
          queuedSupplyIds: args.queuedSupplyIds,
          plannedQuantities: args.plannedQuantities,
          initialQuantity: args.initialQuantity,
          initialTotalCup: args.initialTotalCup,
        ),
        settings: data,
      );
    },
    _i16.SettingsView: (data) {
      final args = data.getArgs<SettingsViewArguments>(
        orElse: () => const SettingsViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i16.SettingsView(key: args.key),
        settings: data,
      );
    },
    _i17.GuideHubView: (data) {
      final args = data.getArgs<GuideHubViewArguments>(
        orElse: () => const GuideHubViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i17.GuideHubView(key: args.key),
        settings: data,
      );
    },
    _i18.NotificationPermissionView: (data) {
      final args = data.getArgs<NotificationPermissionViewArguments>(
        orElse: () => const NotificationPermissionViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i18.NotificationPermissionView(
          key: args.key,
          fromBakeFlow: args.fromBakeFlow,
          fromOrder: args.fromOrder,
          autoContinue: args.autoContinue,
        ),
        settings: data,
      );
    },
    _i19.AlertsAdviceView: (data) {
      final args = data.getArgs<AlertsAdviceViewArguments>(
        orElse: () => const AlertsAdviceViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i19.AlertsAdviceView(key: args.key),
        settings: data,
      );
    },
    _i20.ReportsView: (data) {
      final args = data.getArgs<ReportsViewArguments>(
        orElse: () => const ReportsViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i20.ReportsView(key: args.key),
        settings: data,
      );
    },
    _i21.PriceCalculatorView: (data) {
      final args = data.getArgs<PriceCalculatorViewArguments>(
        orElse: () => const PriceCalculatorViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i21.PriceCalculatorView(
          key: args.key,
          initialProductId: args.initialProductId,
          initialVersionId: args.initialVersionId,
        ),
        settings: data,
      );
    },
    _i22.ProductDetailView: (data) {
      final args = data.getArgs<ProductDetailViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i22.ProductDetailView(key: args.key, productId: args.productId),
        settings: data,
      );
    },
    _i23.VersionDetailView: (data) {
      final args = data.getArgs<VersionDetailViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i23.VersionDetailView(key: args.key, versionId: args.versionId),
        settings: data,
      );
    },
    _i24.VersionEditorView: (data) {
      final args = data.getArgs<VersionEditorViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i24.VersionEditorView(
          key: args.key,
          productId: args.productId,
          baseVersionId: args.baseVersionId,
          isInitialVersion: args.isInitialVersion,
        ),
        settings: data,
      );
    },
    _i25.CompareVersionsView: (data) {
      final args = data.getArgs<CompareVersionsViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i25.CompareVersionsView(
          key: args.key,
          productId: args.productId,
          initialVersionIds: args.initialVersionIds,
        ),
        settings: data,
      );
    },
    _i26.ProductEditorView: (data) {
      final args = data.getArgs<ProductEditorViewArguments>(
        orElse: () => const ProductEditorViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i26.ProductEditorView(key: args.key, productId: args.productId),
        settings: data,
      );
    },
    _i27.RecipeReadyView: (data) {
      final args = data.getArgs<RecipeReadyViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i27.RecipeReadyView(key: args.key, versionId: args.versionId),
        settings: data,
      );
    },
    _i28.RecipeImportView: (data) {
      final args = data.getArgs<RecipeImportViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i28.RecipeImportView(key: args.key, recipe: args.recipe),
        settings: data,
      );
    },
    _i29.RecipePasteView: (data) {
      final args = data.getArgs<RecipePasteViewArguments>(
        orElse: () => const RecipePasteViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i29.RecipePasteView(key: args.key, initialText: args.initialText),
        settings: data,
      );
    },
    _i30.RecipeSearchView: (data) {
      final args = data.getArgs<RecipeSearchViewArguments>(
        orElse: () => const RecipeSearchViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i30.RecipeSearchView(key: args.key),
        settings: data,
      );
    },
    _i31.SupplyDetailView: (data) {
      final args = data.getArgs<SupplyDetailViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i31.SupplyDetailView(key: args.key, supplyId: args.supplyId),
        settings: data,
      );
    },
    _i32.SupplyEditorView: (data) {
      final args = data.getArgs<SupplyEditorViewArguments>(
        orElse: () => const SupplyEditorViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i32.SupplyEditorView(key: args.key, supplyId: args.supplyId),
        settings: data,
      );
    },
    _i33.ShoppingListView: (data) {
      final args = data.getArgs<ShoppingListViewArguments>(
        orElse: () => const ShoppingListViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i33.ShoppingListView(key: args.key, forPlan: args.forPlan),
        settings: data,
      );
    },
    _i34.OfferCompareView: (data) {
      final args = data.getArgs<OfferCompareViewArguments>(
        orElse: () => const OfferCompareViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i34.OfferCompareView(key: args.key),
        settings: data,
      );
    },
    _i35.StockCountView: (data) {
      final args = data.getArgs<StockCountViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i35.StockCountView(key: args.key, supplyId: args.supplyId),
        settings: data,
      );
    },
    _i36.PlacesView: (data) {
      final args = data.getArgs<PlacesViewArguments>(
        orElse: () => const PlacesViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i36.PlacesView(key: args.key),
        settings: data,
      );
    },
    _i37.PlaceEditorView: (data) {
      final args = data.getArgs<PlaceEditorViewArguments>(
        orElse: () => const PlaceEditorViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i37.PlaceEditorView(
          key: args.key,
          sellingPointId: args.sellingPointId,
        ),
        settings: data,
      );
    },
    _i38.PlaceDetailView: (data) {
      final args = data.getArgs<PlaceDetailViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i38.PlaceDetailView(
          key: args.key,
          sellingPointId: args.sellingPointId,
        ),
        settings: data,
      );
    },
    _i39.PlaceReturnView: (data) {
      final args = data.getArgs<PlaceReturnViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i39.PlaceReturnView(
          key: args.key,
          sellingPointId: args.sellingPointId,
        ),
        settings: data,
      );
    },
    _i40.BatchDetailView: (data) {
      final args = data.getArgs<BatchDetailViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i40.BatchDetailView(key: args.key, batchId: args.batchId),
        settings: data,
      );
    },
    _i41.BatchEventsView: (data) {
      final args = data.getArgs<BatchEventsViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i41.BatchEventsView(key: args.key, batchId: args.batchId),
        settings: data,
      );
    },
    _i42.MixedSaleView: (data) {
      final args = data.getArgs<MixedSaleViewArguments>(
        orElse: () => const MixedSaleViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i42.MixedSaleView(key: args.key),
        settings: data,
      );
    },
    _i43.SaleDetailView: (data) {
      final args = data.getArgs<SaleDetailViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i43.SaleDetailView(
          key: args.key,
          saleOrGroupId: args.saleOrGroupId,
        ),
        settings: data,
      );
    },
    _i44.LossView: (data) {
      final args = data.getArgs<LossViewArguments>(
        orElse: () => const LossViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i44.LossView(
          key: args.key,
          initialSellingPointId: args.initialSellingPointId,
          initialProductId: args.initialProductId,
          initialReason: args.initialReason,
        ),
        settings: data,
      );
    },
    _i45.OrdersView: (data) {
      final args = data.getArgs<OrdersViewArguments>(
        orElse: () => const OrdersViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i45.OrdersView(key: args.key),
        settings: data,
      );
    },
    _i46.OrderDetailView: (data) {
      final args = data.getArgs<OrderDetailViewArguments>(nullOk: false);
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i46.OrderDetailView(key: args.key, orderId: args.orderId),
        settings: data,
      );
    },
    _i47.OrderEditorView: (data) {
      final args = data.getArgs<OrderEditorViewArguments>(
        orElse: () => const OrderEditorViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) =>
            _i47.OrderEditorView(key: args.key, orderId: args.orderId),
        settings: data,
      );
    },
    _i48.ComponentGalleryView: (data) {
      final args = data.getArgs<ComponentGalleryViewArguments>(
        orElse: () => const ComponentGalleryViewArguments(),
      );
      return _i49.MaterialPageRoute<dynamic>(
        builder: (context) => _i48.ComponentGalleryView(key: args.key),
        settings: data,
      );
    },
  };

  @override
  List<_i1.RouteDef> get routes => _routes;

  @override
  Map<Type, _i1.StackedRouteFactory> get pagesMap => _pagesMap;
}

class WelcomeViewArguments {
  const WelcomeViewArguments({this.key, this.afterGuide = false});

  final _i49.Key? key;

  final bool afterGuide;

  @override
  String toString() {
    return '{"key": "$key", "afterGuide": "$afterGuide"}';
  }

  @override
  bool operator ==(covariant WelcomeViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.afterGuide == afterGuide;
  }

  @override
  int get hashCode {
    return key.hashCode ^ afterGuide.hashCode;
  }
}

class ShellViewArguments {
  const ShellViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant ShellViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class BakeAdviceViewArguments {
  const BakeAdviceViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant BakeAdviceViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class BakePlanViewArguments {
  const BakePlanViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant BakePlanViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class BakeSelectViewArguments {
  const BakeSelectViewArguments({this.key, this.initialProductId});

  final _i49.Key? key;

  final String? initialProductId;

  @override
  String toString() {
    return '{"key": "$key", "initialProductId": "$initialProductId"}';
  }

  @override
  bool operator ==(covariant BakeSelectViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.initialProductId == initialProductId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ initialProductId.hashCode;
  }
}

class BakeIngredientsViewArguments {
  const BakeIngredientsViewArguments({
    this.key,
    required this.draft,
    this.previousBatchNumber,
    this.inheritedStages = false,
  });

  final _i49.Key? key;

  final _i51.NewBatchDraft draft;

  final int? previousBatchNumber;

  final bool inheritedStages;

  @override
  String toString() {
    return '{"key": "$key", "draft": "$draft", "previousBatchNumber": "$previousBatchNumber", "inheritedStages": "$inheritedStages"}';
  }

  @override
  bool operator ==(covariant BakeIngredientsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.draft == draft &&
        other.previousBatchNumber == previousBatchNumber &&
        other.inheritedStages == inheritedStages;
  }

  @override
  int get hashCode {
    return key.hashCode ^
        draft.hashCode ^
        previousBatchNumber.hashCode ^
        inheritedStages.hashCode;
  }
}

class BakeOvenViewArguments {
  const BakeOvenViewArguments({
    this.key,
    required this.draft,
    this.previousBatchNumber,
    this.inheritedStages = false,
  });

  final _i49.Key? key;

  final _i51.NewBatchDraft draft;

  final int? previousBatchNumber;

  final bool inheritedStages;

  @override
  String toString() {
    return '{"key": "$key", "draft": "$draft", "previousBatchNumber": "$previousBatchNumber", "inheritedStages": "$inheritedStages"}';
  }

  @override
  bool operator ==(covariant BakeOvenViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.draft == draft &&
        other.previousBatchNumber == previousBatchNumber &&
        other.inheritedStages == inheritedStages;
  }

  @override
  int get hashCode {
    return key.hashCode ^
        draft.hashCode ^
        previousBatchNumber.hashCode ^
        inheritedStages.hashCode;
  }
}

class RecordBatchViewArguments {
  const RecordBatchViewArguments({this.key, required this.draft});

  final _i49.Key? key;

  final _i51.NewBatchDraft draft;

  @override
  String toString() {
    return '{"key": "$key", "draft": "$draft"}';
  }

  @override
  bool operator ==(covariant RecordBatchViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.draft == draft;
  }

  @override
  int get hashCode {
    return key.hashCode ^ draft.hashCode;
  }
}

class OvenTimerViewArguments {
  const OvenTimerViewArguments({this.key, required this.batchId});

  final _i49.Key? key;

  final String batchId;

  @override
  String toString() {
    return '{"key": "$key", "batchId": "$batchId"}';
  }

  @override
  bool operator ==(covariant OvenTimerViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.batchId == batchId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ batchId.hashCode;
  }
}

class QualityCheckViewArguments {
  const QualityCheckViewArguments({this.key, required this.batchId});

  final _i49.Key? key;

  final String batchId;

  @override
  String toString() {
    return '{"key": "$key", "batchId": "$batchId"}';
  }

  @override
  bool operator ==(covariant QualityCheckViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.batchId == batchId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ batchId.hashCode;
  }
}

class QuickSaleViewArguments {
  const QuickSaleViewArguments({this.key, this.initialProductId});

  final _i49.Key? key;

  final String? initialProductId;

  @override
  String toString() {
    return '{"key": "$key", "initialProductId": "$initialProductId"}';
  }

  @override
  bool operator ==(covariant QuickSaleViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.initialProductId == initialProductId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ initialProductId.hashCode;
  }
}

class DeliverViewArguments {
  const DeliverViewArguments({
    this.key,
    this.initialSellingPointId,
    this.prefillProductId,
    this.prefillUnits,
  });

  final _i49.Key? key;

  final String? initialSellingPointId;

  final String? prefillProductId;

  final int? prefillUnits;

  @override
  String toString() {
    return '{"key": "$key", "initialSellingPointId": "$initialSellingPointId", "prefillProductId": "$prefillProductId", "prefillUnits": "$prefillUnits"}';
  }

  @override
  bool operator ==(covariant DeliverViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.initialSellingPointId == initialSellingPointId &&
        other.prefillProductId == prefillProductId &&
        other.prefillUnits == prefillUnits;
  }

  @override
  int get hashCode {
    return key.hashCode ^
        initialSellingPointId.hashCode ^
        prefillProductId.hashCode ^
        prefillUnits.hashCode;
  }
}

class SettlementViewArguments {
  const SettlementViewArguments({this.key, this.initialSellingPointId});

  final _i49.Key? key;

  final String? initialSellingPointId;

  @override
  String toString() {
    return '{"key": "$key", "initialSellingPointId": "$initialSellingPointId"}';
  }

  @override
  bool operator ==(covariant SettlementViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.initialSellingPointId == initialSellingPointId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ initialSellingPointId.hashCode;
  }
}

class QuickPurchaseViewArguments {
  const QuickPurchaseViewArguments({
    this.key,
    this.initialSupplyId,
    this.queuedSupplyIds,
    this.plannedQuantities,
    this.initialQuantity,
    this.initialTotalCup,
  });

  final _i49.Key? key;

  final String? initialSupplyId;

  final List<String>? queuedSupplyIds;

  final Map<String, double>? plannedQuantities;

  final double? initialQuantity;

  final int? initialTotalCup;

  @override
  String toString() {
    return '{"key": "$key", "initialSupplyId": "$initialSupplyId", "queuedSupplyIds": "$queuedSupplyIds", "plannedQuantities": "$plannedQuantities", "initialQuantity": "$initialQuantity", "initialTotalCup": "$initialTotalCup"}';
  }

  @override
  bool operator ==(covariant QuickPurchaseViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.initialSupplyId == initialSupplyId &&
        other.queuedSupplyIds == queuedSupplyIds &&
        other.plannedQuantities == plannedQuantities &&
        other.initialQuantity == initialQuantity &&
        other.initialTotalCup == initialTotalCup;
  }

  @override
  int get hashCode {
    return key.hashCode ^
        initialSupplyId.hashCode ^
        queuedSupplyIds.hashCode ^
        plannedQuantities.hashCode ^
        initialQuantity.hashCode ^
        initialTotalCup.hashCode;
  }
}

class SettingsViewArguments {
  const SettingsViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant SettingsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class GuideHubViewArguments {
  const GuideHubViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant GuideHubViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class NotificationPermissionViewArguments {
  const NotificationPermissionViewArguments({
    this.key,
    this.fromBakeFlow = false,
    this.fromOrder = false,
    this.autoContinue = false,
  });

  final _i49.Key? key;

  final bool fromBakeFlow;

  final bool fromOrder;

  final bool autoContinue;

  @override
  String toString() {
    return '{"key": "$key", "fromBakeFlow": "$fromBakeFlow", "fromOrder": "$fromOrder", "autoContinue": "$autoContinue"}';
  }

  @override
  bool operator ==(covariant NotificationPermissionViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.fromBakeFlow == fromBakeFlow &&
        other.fromOrder == fromOrder &&
        other.autoContinue == autoContinue;
  }

  @override
  int get hashCode {
    return key.hashCode ^
        fromBakeFlow.hashCode ^
        fromOrder.hashCode ^
        autoContinue.hashCode;
  }
}

class AlertsAdviceViewArguments {
  const AlertsAdviceViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant AlertsAdviceViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class ReportsViewArguments {
  const ReportsViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant ReportsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class PriceCalculatorViewArguments {
  const PriceCalculatorViewArguments({
    this.key,
    this.initialProductId,
    this.initialVersionId,
  });

  final _i49.Key? key;

  final String? initialProductId;

  final String? initialVersionId;

  @override
  String toString() {
    return '{"key": "$key", "initialProductId": "$initialProductId", "initialVersionId": "$initialVersionId"}';
  }

  @override
  bool operator ==(covariant PriceCalculatorViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.initialProductId == initialProductId &&
        other.initialVersionId == initialVersionId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ initialProductId.hashCode ^ initialVersionId.hashCode;
  }
}

class ProductDetailViewArguments {
  const ProductDetailViewArguments({this.key, required this.productId});

  final _i49.Key? key;

  final String productId;

  @override
  String toString() {
    return '{"key": "$key", "productId": "$productId"}';
  }

  @override
  bool operator ==(covariant ProductDetailViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.productId == productId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ productId.hashCode;
  }
}

class VersionDetailViewArguments {
  const VersionDetailViewArguments({this.key, required this.versionId});

  final _i49.Key? key;

  final String versionId;

  @override
  String toString() {
    return '{"key": "$key", "versionId": "$versionId"}';
  }

  @override
  bool operator ==(covariant VersionDetailViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.versionId == versionId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ versionId.hashCode;
  }
}

class VersionEditorViewArguments {
  const VersionEditorViewArguments({
    this.key,
    required this.productId,
    this.baseVersionId,
    this.isInitialVersion = false,
  });

  final _i49.Key? key;

  final String productId;

  final String? baseVersionId;

  final bool isInitialVersion;

  @override
  String toString() {
    return '{"key": "$key", "productId": "$productId", "baseVersionId": "$baseVersionId", "isInitialVersion": "$isInitialVersion"}';
  }

  @override
  bool operator ==(covariant VersionEditorViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.productId == productId &&
        other.baseVersionId == baseVersionId &&
        other.isInitialVersion == isInitialVersion;
  }

  @override
  int get hashCode {
    return key.hashCode ^
        productId.hashCode ^
        baseVersionId.hashCode ^
        isInitialVersion.hashCode;
  }
}

class CompareVersionsViewArguments {
  const CompareVersionsViewArguments({
    this.key,
    required this.productId,
    this.initialVersionIds = const [],
  });

  final _i49.Key? key;

  final String productId;

  final List<String> initialVersionIds;

  @override
  String toString() {
    return '{"key": "$key", "productId": "$productId", "initialVersionIds": "$initialVersionIds"}';
  }

  @override
  bool operator ==(covariant CompareVersionsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.productId == productId &&
        other.initialVersionIds == initialVersionIds;
  }

  @override
  int get hashCode {
    return key.hashCode ^ productId.hashCode ^ initialVersionIds.hashCode;
  }
}

class ProductEditorViewArguments {
  const ProductEditorViewArguments({this.key, this.productId});

  final _i49.Key? key;

  final String? productId;

  @override
  String toString() {
    return '{"key": "$key", "productId": "$productId"}';
  }

  @override
  bool operator ==(covariant ProductEditorViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.productId == productId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ productId.hashCode;
  }
}

class RecipeReadyViewArguments {
  const RecipeReadyViewArguments({this.key, required this.versionId});

  final _i49.Key? key;

  final String versionId;

  @override
  String toString() {
    return '{"key": "$key", "versionId": "$versionId"}';
  }

  @override
  bool operator ==(covariant RecipeReadyViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.versionId == versionId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ versionId.hashCode;
  }
}

class RecipeImportViewArguments {
  const RecipeImportViewArguments({this.key, required this.recipe});

  final _i49.Key? key;

  final _i52.ImportedRecipe recipe;

  @override
  String toString() {
    return '{"key": "$key", "recipe": "$recipe"}';
  }

  @override
  bool operator ==(covariant RecipeImportViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.recipe == recipe;
  }

  @override
  int get hashCode {
    return key.hashCode ^ recipe.hashCode;
  }
}

class RecipePasteViewArguments {
  const RecipePasteViewArguments({this.key, this.initialText});

  final _i49.Key? key;

  final String? initialText;

  @override
  String toString() {
    return '{"key": "$key", "initialText": "$initialText"}';
  }

  @override
  bool operator ==(covariant RecipePasteViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.initialText == initialText;
  }

  @override
  int get hashCode {
    return key.hashCode ^ initialText.hashCode;
  }
}

class RecipeSearchViewArguments {
  const RecipeSearchViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant RecipeSearchViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class SupplyDetailViewArguments {
  const SupplyDetailViewArguments({this.key, required this.supplyId});

  final _i49.Key? key;

  final String supplyId;

  @override
  String toString() {
    return '{"key": "$key", "supplyId": "$supplyId"}';
  }

  @override
  bool operator ==(covariant SupplyDetailViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.supplyId == supplyId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ supplyId.hashCode;
  }
}

class SupplyEditorViewArguments {
  const SupplyEditorViewArguments({this.key, this.supplyId});

  final _i49.Key? key;

  final String? supplyId;

  @override
  String toString() {
    return '{"key": "$key", "supplyId": "$supplyId"}';
  }

  @override
  bool operator ==(covariant SupplyEditorViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.supplyId == supplyId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ supplyId.hashCode;
  }
}

class ShoppingListViewArguments {
  const ShoppingListViewArguments({this.key, this.forPlan = false});

  final _i49.Key? key;

  final bool forPlan;

  @override
  String toString() {
    return '{"key": "$key", "forPlan": "$forPlan"}';
  }

  @override
  bool operator ==(covariant ShoppingListViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.forPlan == forPlan;
  }

  @override
  int get hashCode {
    return key.hashCode ^ forPlan.hashCode;
  }
}

class OfferCompareViewArguments {
  const OfferCompareViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant OfferCompareViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class StockCountViewArguments {
  const StockCountViewArguments({this.key, required this.supplyId});

  final _i49.Key? key;

  final String supplyId;

  @override
  String toString() {
    return '{"key": "$key", "supplyId": "$supplyId"}';
  }

  @override
  bool operator ==(covariant StockCountViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.supplyId == supplyId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ supplyId.hashCode;
  }
}

class PlacesViewArguments {
  const PlacesViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant PlacesViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class PlaceEditorViewArguments {
  const PlaceEditorViewArguments({this.key, this.sellingPointId});

  final _i49.Key? key;

  final String? sellingPointId;

  @override
  String toString() {
    return '{"key": "$key", "sellingPointId": "$sellingPointId"}';
  }

  @override
  bool operator ==(covariant PlaceEditorViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.sellingPointId == sellingPointId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ sellingPointId.hashCode;
  }
}

class PlaceDetailViewArguments {
  const PlaceDetailViewArguments({this.key, required this.sellingPointId});

  final _i49.Key? key;

  final String sellingPointId;

  @override
  String toString() {
    return '{"key": "$key", "sellingPointId": "$sellingPointId"}';
  }

  @override
  bool operator ==(covariant PlaceDetailViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.sellingPointId == sellingPointId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ sellingPointId.hashCode;
  }
}

class PlaceReturnViewArguments {
  const PlaceReturnViewArguments({this.key, required this.sellingPointId});

  final _i49.Key? key;

  final String sellingPointId;

  @override
  String toString() {
    return '{"key": "$key", "sellingPointId": "$sellingPointId"}';
  }

  @override
  bool operator ==(covariant PlaceReturnViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.sellingPointId == sellingPointId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ sellingPointId.hashCode;
  }
}

class BatchDetailViewArguments {
  const BatchDetailViewArguments({this.key, required this.batchId});

  final _i49.Key? key;

  final String batchId;

  @override
  String toString() {
    return '{"key": "$key", "batchId": "$batchId"}';
  }

  @override
  bool operator ==(covariant BatchDetailViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.batchId == batchId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ batchId.hashCode;
  }
}

class BatchEventsViewArguments {
  const BatchEventsViewArguments({this.key, required this.batchId});

  final _i49.Key? key;

  final String batchId;

  @override
  String toString() {
    return '{"key": "$key", "batchId": "$batchId"}';
  }

  @override
  bool operator ==(covariant BatchEventsViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.batchId == batchId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ batchId.hashCode;
  }
}

class MixedSaleViewArguments {
  const MixedSaleViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant MixedSaleViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class SaleDetailViewArguments {
  const SaleDetailViewArguments({this.key, required this.saleOrGroupId});

  final _i49.Key? key;

  final String saleOrGroupId;

  @override
  String toString() {
    return '{"key": "$key", "saleOrGroupId": "$saleOrGroupId"}';
  }

  @override
  bool operator ==(covariant SaleDetailViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.saleOrGroupId == saleOrGroupId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ saleOrGroupId.hashCode;
  }
}

class LossViewArguments {
  const LossViewArguments({
    this.key,
    this.initialSellingPointId,
    this.initialProductId,
    this.initialReason,
  });

  final _i49.Key? key;

  final String? initialSellingPointId;

  final String? initialProductId;

  final _i53.LossReason? initialReason;

  @override
  String toString() {
    return '{"key": "$key", "initialSellingPointId": "$initialSellingPointId", "initialProductId": "$initialProductId", "initialReason": "$initialReason"}';
  }

  @override
  bool operator ==(covariant LossViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key &&
        other.initialSellingPointId == initialSellingPointId &&
        other.initialProductId == initialProductId &&
        other.initialReason == initialReason;
  }

  @override
  int get hashCode {
    return key.hashCode ^
        initialSellingPointId.hashCode ^
        initialProductId.hashCode ^
        initialReason.hashCode;
  }
}

class OrdersViewArguments {
  const OrdersViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant OrdersViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

class OrderDetailViewArguments {
  const OrderDetailViewArguments({this.key, required this.orderId});

  final _i49.Key? key;

  final String orderId;

  @override
  String toString() {
    return '{"key": "$key", "orderId": "$orderId"}';
  }

  @override
  bool operator ==(covariant OrderDetailViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.orderId == orderId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ orderId.hashCode;
  }
}

class OrderEditorViewArguments {
  const OrderEditorViewArguments({this.key, this.orderId});

  final _i49.Key? key;

  final String? orderId;

  @override
  String toString() {
    return '{"key": "$key", "orderId": "$orderId"}';
  }

  @override
  bool operator ==(covariant OrderEditorViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key && other.orderId == orderId;
  }

  @override
  int get hashCode {
    return key.hashCode ^ orderId.hashCode;
  }
}

class ComponentGalleryViewArguments {
  const ComponentGalleryViewArguments({this.key});

  final _i49.Key? key;

  @override
  String toString() {
    return '{"key": "$key"}';
  }

  @override
  bool operator ==(covariant ComponentGalleryViewArguments other) {
    if (identical(this, other)) return true;
    return other.key == key;
  }

  @override
  int get hashCode {
    return key.hashCode;
  }
}

extension NavigatorStateExtension on _i54.NavigationService {
  Future<dynamic> navigateToWelcomeView({
    _i49.Key? key,
    bool afterGuide = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.welcomeView,
      arguments: WelcomeViewArguments(key: key, afterGuide: afterGuide),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToShellView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.shellView,
      arguments: ShellViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToBakeAdviceView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.bakeAdviceView,
      arguments: BakeAdviceViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToBakePlanView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.bakePlanView,
      arguments: BakePlanViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToBakeSelectView({
    _i49.Key? key,
    String? initialProductId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.bakeSelectView,
      arguments: BakeSelectViewArguments(
        key: key,
        initialProductId: initialProductId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToBakeIngredientsView({
    _i49.Key? key,
    required _i51.NewBatchDraft draft,
    int? previousBatchNumber,
    bool inheritedStages = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.bakeIngredientsView,
      arguments: BakeIngredientsViewArguments(
        key: key,
        draft: draft,
        previousBatchNumber: previousBatchNumber,
        inheritedStages: inheritedStages,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToBakeOvenView({
    _i49.Key? key,
    required _i51.NewBatchDraft draft,
    int? previousBatchNumber,
    bool inheritedStages = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.bakeOvenView,
      arguments: BakeOvenViewArguments(
        key: key,
        draft: draft,
        previousBatchNumber: previousBatchNumber,
        inheritedStages: inheritedStages,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToRecordBatchView({
    _i49.Key? key,
    required _i51.NewBatchDraft draft,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.recordBatchView,
      arguments: RecordBatchViewArguments(key: key, draft: draft),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToOvenTimerView({
    _i49.Key? key,
    required String batchId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.ovenTimerView,
      arguments: OvenTimerViewArguments(key: key, batchId: batchId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToQualityCheckView({
    _i49.Key? key,
    required String batchId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.qualityCheckView,
      arguments: QualityCheckViewArguments(key: key, batchId: batchId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToQuickSaleView({
    _i49.Key? key,
    String? initialProductId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.quickSaleView,
      arguments: QuickSaleViewArguments(
        key: key,
        initialProductId: initialProductId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToDeliverView({
    _i49.Key? key,
    String? initialSellingPointId,
    String? prefillProductId,
    int? prefillUnits,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.deliverView,
      arguments: DeliverViewArguments(
        key: key,
        initialSellingPointId: initialSellingPointId,
        prefillProductId: prefillProductId,
        prefillUnits: prefillUnits,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToSettlementView({
    _i49.Key? key,
    String? initialSellingPointId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.settlementView,
      arguments: SettlementViewArguments(
        key: key,
        initialSellingPointId: initialSellingPointId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToQuickPurchaseView({
    _i49.Key? key,
    String? initialSupplyId,
    List<String>? queuedSupplyIds,
    Map<String, double>? plannedQuantities,
    double? initialQuantity,
    int? initialTotalCup,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.quickPurchaseView,
      arguments: QuickPurchaseViewArguments(
        key: key,
        initialSupplyId: initialSupplyId,
        queuedSupplyIds: queuedSupplyIds,
        plannedQuantities: plannedQuantities,
        initialQuantity: initialQuantity,
        initialTotalCup: initialTotalCup,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToSettingsView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.settingsView,
      arguments: SettingsViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToGuideHubView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.guideHubView,
      arguments: GuideHubViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToNotificationPermissionView({
    _i49.Key? key,
    bool fromBakeFlow = false,
    bool fromOrder = false,
    bool autoContinue = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.notificationPermissionView,
      arguments: NotificationPermissionViewArguments(
        key: key,
        fromBakeFlow: fromBakeFlow,
        fromOrder: fromOrder,
        autoContinue: autoContinue,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToAlertsAdviceView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.alertsAdviceView,
      arguments: AlertsAdviceViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToReportsView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.reportsView,
      arguments: ReportsViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToPriceCalculatorView({
    _i49.Key? key,
    String? initialProductId,
    String? initialVersionId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.priceCalculatorView,
      arguments: PriceCalculatorViewArguments(
        key: key,
        initialProductId: initialProductId,
        initialVersionId: initialVersionId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToProductDetailView({
    _i49.Key? key,
    required String productId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.productDetailView,
      arguments: ProductDetailViewArguments(key: key, productId: productId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToVersionDetailView({
    _i49.Key? key,
    required String versionId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.versionDetailView,
      arguments: VersionDetailViewArguments(key: key, versionId: versionId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToVersionEditorView({
    _i49.Key? key,
    required String productId,
    String? baseVersionId,
    bool isInitialVersion = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.versionEditorView,
      arguments: VersionEditorViewArguments(
        key: key,
        productId: productId,
        baseVersionId: baseVersionId,
        isInitialVersion: isInitialVersion,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToCompareVersionsView({
    _i49.Key? key,
    required String productId,
    List<String> initialVersionIds = const [],
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.compareVersionsView,
      arguments: CompareVersionsViewArguments(
        key: key,
        productId: productId,
        initialVersionIds: initialVersionIds,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToProductEditorView({
    _i49.Key? key,
    String? productId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.productEditorView,
      arguments: ProductEditorViewArguments(key: key, productId: productId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToRecipeReadyView({
    _i49.Key? key,
    required String versionId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.recipeReadyView,
      arguments: RecipeReadyViewArguments(key: key, versionId: versionId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToRecipeImportView({
    _i49.Key? key,
    required _i52.ImportedRecipe recipe,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.recipeImportView,
      arguments: RecipeImportViewArguments(key: key, recipe: recipe),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToRecipePasteView({
    _i49.Key? key,
    String? initialText,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.recipePasteView,
      arguments: RecipePasteViewArguments(key: key, initialText: initialText),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToRecipeSearchView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.recipeSearchView,
      arguments: RecipeSearchViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToSupplyDetailView({
    _i49.Key? key,
    required String supplyId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.supplyDetailView,
      arguments: SupplyDetailViewArguments(key: key, supplyId: supplyId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToSupplyEditorView({
    _i49.Key? key,
    String? supplyId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.supplyEditorView,
      arguments: SupplyEditorViewArguments(key: key, supplyId: supplyId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToShoppingListView({
    _i49.Key? key,
    bool forPlan = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.shoppingListView,
      arguments: ShoppingListViewArguments(key: key, forPlan: forPlan),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToOfferCompareView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.offerCompareView,
      arguments: OfferCompareViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToStockCountView({
    _i49.Key? key,
    required String supplyId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.stockCountView,
      arguments: StockCountViewArguments(key: key, supplyId: supplyId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToPlacesView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.placesView,
      arguments: PlacesViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToPlaceEditorView({
    _i49.Key? key,
    String? sellingPointId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.placeEditorView,
      arguments: PlaceEditorViewArguments(
        key: key,
        sellingPointId: sellingPointId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToPlaceDetailView({
    _i49.Key? key,
    required String sellingPointId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.placeDetailView,
      arguments: PlaceDetailViewArguments(
        key: key,
        sellingPointId: sellingPointId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToPlaceReturnView({
    _i49.Key? key,
    required String sellingPointId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.placeReturnView,
      arguments: PlaceReturnViewArguments(
        key: key,
        sellingPointId: sellingPointId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToBatchDetailView({
    _i49.Key? key,
    required String batchId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.batchDetailView,
      arguments: BatchDetailViewArguments(key: key, batchId: batchId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToBatchEventsView({
    _i49.Key? key,
    required String batchId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.batchEventsView,
      arguments: BatchEventsViewArguments(key: key, batchId: batchId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToMixedSaleView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.mixedSaleView,
      arguments: MixedSaleViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToSaleDetailView({
    _i49.Key? key,
    required String saleOrGroupId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.saleDetailView,
      arguments: SaleDetailViewArguments(
        key: key,
        saleOrGroupId: saleOrGroupId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToLossView({
    _i49.Key? key,
    String? initialSellingPointId,
    String? initialProductId,
    _i53.LossReason? initialReason,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.lossView,
      arguments: LossViewArguments(
        key: key,
        initialSellingPointId: initialSellingPointId,
        initialProductId: initialProductId,
        initialReason: initialReason,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToOrdersView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.ordersView,
      arguments: OrdersViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToOrderDetailView({
    _i49.Key? key,
    required String orderId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.orderDetailView,
      arguments: OrderDetailViewArguments(key: key, orderId: orderId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToOrderEditorView({
    _i49.Key? key,
    String? orderId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.orderEditorView,
      arguments: OrderEditorViewArguments(key: key, orderId: orderId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> navigateToComponentGalleryView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return navigateTo<dynamic>(
      Routes.componentGalleryView,
      arguments: ComponentGalleryViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithWelcomeView({
    _i49.Key? key,
    bool afterGuide = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.welcomeView,
      arguments: WelcomeViewArguments(key: key, afterGuide: afterGuide),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithShellView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.shellView,
      arguments: ShellViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithBakeAdviceView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.bakeAdviceView,
      arguments: BakeAdviceViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithBakePlanView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.bakePlanView,
      arguments: BakePlanViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithBakeSelectView({
    _i49.Key? key,
    String? initialProductId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.bakeSelectView,
      arguments: BakeSelectViewArguments(
        key: key,
        initialProductId: initialProductId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithBakeIngredientsView({
    _i49.Key? key,
    required _i51.NewBatchDraft draft,
    int? previousBatchNumber,
    bool inheritedStages = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.bakeIngredientsView,
      arguments: BakeIngredientsViewArguments(
        key: key,
        draft: draft,
        previousBatchNumber: previousBatchNumber,
        inheritedStages: inheritedStages,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithBakeOvenView({
    _i49.Key? key,
    required _i51.NewBatchDraft draft,
    int? previousBatchNumber,
    bool inheritedStages = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.bakeOvenView,
      arguments: BakeOvenViewArguments(
        key: key,
        draft: draft,
        previousBatchNumber: previousBatchNumber,
        inheritedStages: inheritedStages,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithRecordBatchView({
    _i49.Key? key,
    required _i51.NewBatchDraft draft,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.recordBatchView,
      arguments: RecordBatchViewArguments(key: key, draft: draft),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithOvenTimerView({
    _i49.Key? key,
    required String batchId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.ovenTimerView,
      arguments: OvenTimerViewArguments(key: key, batchId: batchId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithQualityCheckView({
    _i49.Key? key,
    required String batchId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.qualityCheckView,
      arguments: QualityCheckViewArguments(key: key, batchId: batchId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithQuickSaleView({
    _i49.Key? key,
    String? initialProductId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.quickSaleView,
      arguments: QuickSaleViewArguments(
        key: key,
        initialProductId: initialProductId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithDeliverView({
    _i49.Key? key,
    String? initialSellingPointId,
    String? prefillProductId,
    int? prefillUnits,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.deliverView,
      arguments: DeliverViewArguments(
        key: key,
        initialSellingPointId: initialSellingPointId,
        prefillProductId: prefillProductId,
        prefillUnits: prefillUnits,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithSettlementView({
    _i49.Key? key,
    String? initialSellingPointId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.settlementView,
      arguments: SettlementViewArguments(
        key: key,
        initialSellingPointId: initialSellingPointId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithQuickPurchaseView({
    _i49.Key? key,
    String? initialSupplyId,
    List<String>? queuedSupplyIds,
    Map<String, double>? plannedQuantities,
    double? initialQuantity,
    int? initialTotalCup,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.quickPurchaseView,
      arguments: QuickPurchaseViewArguments(
        key: key,
        initialSupplyId: initialSupplyId,
        queuedSupplyIds: queuedSupplyIds,
        plannedQuantities: plannedQuantities,
        initialQuantity: initialQuantity,
        initialTotalCup: initialTotalCup,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithSettingsView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.settingsView,
      arguments: SettingsViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithGuideHubView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.guideHubView,
      arguments: GuideHubViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithNotificationPermissionView({
    _i49.Key? key,
    bool fromBakeFlow = false,
    bool fromOrder = false,
    bool autoContinue = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.notificationPermissionView,
      arguments: NotificationPermissionViewArguments(
        key: key,
        fromBakeFlow: fromBakeFlow,
        fromOrder: fromOrder,
        autoContinue: autoContinue,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithAlertsAdviceView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.alertsAdviceView,
      arguments: AlertsAdviceViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithReportsView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.reportsView,
      arguments: ReportsViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithPriceCalculatorView({
    _i49.Key? key,
    String? initialProductId,
    String? initialVersionId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.priceCalculatorView,
      arguments: PriceCalculatorViewArguments(
        key: key,
        initialProductId: initialProductId,
        initialVersionId: initialVersionId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithProductDetailView({
    _i49.Key? key,
    required String productId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.productDetailView,
      arguments: ProductDetailViewArguments(key: key, productId: productId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithVersionDetailView({
    _i49.Key? key,
    required String versionId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.versionDetailView,
      arguments: VersionDetailViewArguments(key: key, versionId: versionId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithVersionEditorView({
    _i49.Key? key,
    required String productId,
    String? baseVersionId,
    bool isInitialVersion = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.versionEditorView,
      arguments: VersionEditorViewArguments(
        key: key,
        productId: productId,
        baseVersionId: baseVersionId,
        isInitialVersion: isInitialVersion,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithCompareVersionsView({
    _i49.Key? key,
    required String productId,
    List<String> initialVersionIds = const [],
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.compareVersionsView,
      arguments: CompareVersionsViewArguments(
        key: key,
        productId: productId,
        initialVersionIds: initialVersionIds,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithProductEditorView({
    _i49.Key? key,
    String? productId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.productEditorView,
      arguments: ProductEditorViewArguments(key: key, productId: productId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithRecipeReadyView({
    _i49.Key? key,
    required String versionId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.recipeReadyView,
      arguments: RecipeReadyViewArguments(key: key, versionId: versionId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithRecipeImportView({
    _i49.Key? key,
    required _i52.ImportedRecipe recipe,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.recipeImportView,
      arguments: RecipeImportViewArguments(key: key, recipe: recipe),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithRecipePasteView({
    _i49.Key? key,
    String? initialText,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.recipePasteView,
      arguments: RecipePasteViewArguments(key: key, initialText: initialText),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithRecipeSearchView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.recipeSearchView,
      arguments: RecipeSearchViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithSupplyDetailView({
    _i49.Key? key,
    required String supplyId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.supplyDetailView,
      arguments: SupplyDetailViewArguments(key: key, supplyId: supplyId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithSupplyEditorView({
    _i49.Key? key,
    String? supplyId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.supplyEditorView,
      arguments: SupplyEditorViewArguments(key: key, supplyId: supplyId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithShoppingListView({
    _i49.Key? key,
    bool forPlan = false,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.shoppingListView,
      arguments: ShoppingListViewArguments(key: key, forPlan: forPlan),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithOfferCompareView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.offerCompareView,
      arguments: OfferCompareViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithStockCountView({
    _i49.Key? key,
    required String supplyId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.stockCountView,
      arguments: StockCountViewArguments(key: key, supplyId: supplyId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithPlacesView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.placesView,
      arguments: PlacesViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithPlaceEditorView({
    _i49.Key? key,
    String? sellingPointId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.placeEditorView,
      arguments: PlaceEditorViewArguments(
        key: key,
        sellingPointId: sellingPointId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithPlaceDetailView({
    _i49.Key? key,
    required String sellingPointId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.placeDetailView,
      arguments: PlaceDetailViewArguments(
        key: key,
        sellingPointId: sellingPointId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithPlaceReturnView({
    _i49.Key? key,
    required String sellingPointId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.placeReturnView,
      arguments: PlaceReturnViewArguments(
        key: key,
        sellingPointId: sellingPointId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithBatchDetailView({
    _i49.Key? key,
    required String batchId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.batchDetailView,
      arguments: BatchDetailViewArguments(key: key, batchId: batchId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithBatchEventsView({
    _i49.Key? key,
    required String batchId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.batchEventsView,
      arguments: BatchEventsViewArguments(key: key, batchId: batchId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithMixedSaleView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.mixedSaleView,
      arguments: MixedSaleViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithSaleDetailView({
    _i49.Key? key,
    required String saleOrGroupId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.saleDetailView,
      arguments: SaleDetailViewArguments(
        key: key,
        saleOrGroupId: saleOrGroupId,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithLossView({
    _i49.Key? key,
    String? initialSellingPointId,
    String? initialProductId,
    _i53.LossReason? initialReason,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.lossView,
      arguments: LossViewArguments(
        key: key,
        initialSellingPointId: initialSellingPointId,
        initialProductId: initialProductId,
        initialReason: initialReason,
      ),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithOrdersView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.ordersView,
      arguments: OrdersViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithOrderDetailView({
    _i49.Key? key,
    required String orderId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.orderDetailView,
      arguments: OrderDetailViewArguments(key: key, orderId: orderId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithOrderEditorView({
    _i49.Key? key,
    String? orderId,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.orderEditorView,
      arguments: OrderEditorViewArguments(key: key, orderId: orderId),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }

  Future<dynamic> replaceWithComponentGalleryView({
    _i49.Key? key,
    int? routerId,
    bool preventDuplicates = true,
    Map<String, String>? parameters,
    Widget Function(BuildContext, Animation<double>, Animation<double>, Widget)?
    transition,
  }) async {
    return replaceWith<dynamic>(
      Routes.componentGalleryView,
      arguments: ComponentGalleryViewArguments(key: key),
      id: routerId,
      preventDuplicates: preventDuplicates,
      parameters: parameters,
      transition: transition,
    );
  }
}
