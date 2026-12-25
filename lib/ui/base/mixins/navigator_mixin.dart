import 'package:recetas/app/app.router.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_services/stacked_services.dart';

/// Provee acceso estándar al servicio de navegación de Stacked en ViewModels.
mixin NavigatorMixin on BaseViewModel {
  NavigationService get navigationService => getIt<NavigationService>();

  /// Abre una venta; si salió de un encargo, abre el encargo, que es donde se
  /// ve el adelanto y se deshace la entrega.
  void openSale(String saleOrGroupId) {
    final orderId = CustomerOrder.idFromSaleGroup(saleOrGroupId);
    if (orderId != null) {
      navigationService.navigateToOrderDetailView(orderId: orderId);
    } else {
      navigationService.navigateToSaleDetailView(saleOrGroupId: saleOrGroupId);
    }
  }
}
