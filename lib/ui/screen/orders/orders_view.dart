import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/screen/orders/orders_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// Encargos de clientes: por entregar según la fecha y, al final, terminados.
class OrdersView extends StackedView<OrdersViewModel> {
  const OrdersView({super.key});

  @override
  OrdersViewModel viewModelBuilder(BuildContext context) =>
      getIt<OrdersViewModel>();

  @override
  void onViewModelReady(OrdersViewModel viewModel) => viewModel.load();

  @override
  Widget builder(
    BuildContext context,
    OrdersViewModel viewModel,
    Widget? child,
  ) {
    final l10n = context.l10n;
    final sections = [
      (l10n.ordersGroupOverdue, viewModel.pendingIn(OrderDueGroup.overdue)),
      (l10n.salesDayToday, viewModel.pendingIn(OrderDueGroup.today)),
      (l10n.orderDayTomorrow, viewModel.pendingIn(OrderDueGroup.tomorrow)),
      (l10n.ordersGroupLater, viewModel.pendingIn(OrderDueGroup.later)),
      (l10n.ordersGroupFinished, viewModel.finished),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppScreenHeader(title: l10n.ordersTitle, onBack: viewModel.goBack),
            Expanded(
              child: AppDelayedLoader(
                isLoading: viewModel.isBusy,
                hasData: viewModel.hasData,
                skeleton: const AppScreenSkeleton(rowCount: 4),
                errorTitle: viewModel.hasError
                    ? l10n.loadingLoadErrorTitle
                    : null,
                errorBody: viewModel.hasError
                    ? l10n.loadingLoadErrorBody
                    : null,
                onRetry: viewModel.load,
                child: viewModel.isEmpty
                    ? SingleChildScrollView(
                        child: AppEmptyState(
                          icon: Symbols.shopping_bag_rounded,
                          title: l10n.ordersEmptyTitle,
                          description: l10n.ordersEmptyBody,
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(AppSpacing.l16),
                        children: [
                          for (final (title, orders) in sections)
                            if (orders.isNotEmpty) ...[
                              SectionLabel(title),
                              verticalSpaceS,
                              for (final order in orders) ...[
                                _OrderCard(
                                  order: order,
                                  coverage: viewModel.coverageOf(order),
                                  onTap: () => viewModel.openOrder(order),
                                ),
                                verticalSpaceM,
                              ],
                            ],
                        ],
                      ),
              ),
            ),
            StickyBottomBar(
              child: AppButton.primary(
                label: l10n.ordersNew,
                icon: Symbols.add_rounded,
                expanded: true,
                onPressed: viewModel.openNew,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.coverage,
    required this.onTap,
  });

  final CustomerOrder order;

  /// Vacío si el encargo ya terminó.
  final List<OrderLineCoverage> coverage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final overdue = order.isOverdue(DateTime.now());

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(order.customerName, style: context.text.smallFigure),
          Text(
            switch (order.status) {
              OrderStatus.pending => orderDueLabel(context, order),
              OrderStatus.delivered => l10n.orderDelivered,
              OrderStatus.cancelled => l10n.orderCancelled,
            },
            style: context.text.body.copyWith(
              fontWeight: FontWeight.w700,
              color: overdue ? colors.error : colors.onSurfaceVariant,
            ),
          ),
          verticalSpaceXs,
          if (order.isPending)
            for (final line in coverage) OrderCoverageRow(line: line)
          else
            Text(
              [
                for (final line in order.lines)
                  l10n.orderProductUnits(
                    line.units,
                    line.productName.toLowerCase(),
                  ),
              ].join(', '),
              style: context.text.help,
            ),
        ],
      ),
    );
  }
}
