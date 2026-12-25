import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/screen/order_detail/order_detail_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// Detalle de un encargo: qué falta, cuánto se cobra y qué hacer con él.
class OrderDetailView extends StackedView<OrderDetailViewModel> {
  const OrderDetailView({super.key, required this.orderId});

  final String orderId;

  @override
  OrderDetailViewModel viewModelBuilder(BuildContext context) =>
      getIt<OrderDetailViewModel>();

  @override
  void onViewModelReady(OrderDetailViewModel viewModel) =>
      viewModel.init(orderId);

  @override
  Widget builder(
    BuildContext context,
    OrderDetailViewModel viewModel,
    Widget? child,
  ) {
    final l10n = context.l10n;
    final order = viewModel.order;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppScreenHeader(
              title: order == null
                  ? l10n.ordersTitle
                  : l10n.orderDetailTitle(order.customerName),
              subtitle: order == null ? null : orderDueLabel(context, order),
              onBack: viewModel.goBack,
            ),
            Expanded(
              child: AppDelayedLoader(
                isLoading: viewModel.isBusy,
                hasData: viewModel.hasLoaded,
                skeleton: const AppScreenSkeleton(
                  showHeroCard: true,
                  rowCount: 3,
                ),
                errorTitle: viewModel.hasError
                    ? l10n.loadingLoadErrorTitle
                    : null,
                errorBody: viewModel.hasError
                    ? l10n.loadingLoadErrorBody
                    : null,
                onRetry: viewModel.load,
                child: order == null
                    ? SingleChildScrollView(
                        child: AppEmptyState(
                          icon: Symbols.shopping_bag_rounded,
                          title: l10n.orderNotFoundTitle,
                          description: l10n.orderNotFoundBody,
                          actionLabel: l10n.actionBack,
                          onAction: viewModel.goBack,
                        ),
                      )
                    : _OrderBody(viewModel: viewModel, order: order),
              ),
            ),
            if (order != null && order.isPending)
              StickyBottomBar(
                child: AppButton.primary(
                  label: l10n.orderDeliverCta,
                  icon: Symbols.check_rounded,
                  expanded: true,
                  onPressed: viewModel.isWorking
                      ? null
                      : () => _deliver(context, viewModel, order),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _deliver(
    BuildContext context,
    OrderDetailViewModel viewModel,
    CustomerOrder order,
  ) async {
    final l10n = context.l10n;
    if (viewModel.shortages.isNotEmpty) {
      await _showSheet<void>(
        context,
        (_) => _ShortageSheet(viewModel: viewModel),
      );
      return;
    }
    final method = await _showSheet<PaymentMethod>(
      context,
      (_) => _DeliverSheet(
        order: order,
        usesPromisedUnits: viewModel.usesPromisedUnits,
      ),
    );
    if (method == null) return;
    final delivered = await viewModel.deliver(method);
    if (!context.mounted) return;
    if (!delivered) return _showMessage(context, l10n.orderActionError);
    showUndoSnack(
      context,
      message: l10n.orderDeliveredSnack(
        MoneyFormat.groupInt(order.remainingCup, locale: context.localeCode),
      ),
      showSuccessBadge: true,
      onUndo: viewModel.reopen,
    );
  }
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Hoja inferior con el mismo marco que [showAppConfirmSheet].
Future<T?> _showSheet<T>(BuildContext context, WidgetBuilder builder) {
  final animations = context.animations;
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.tokens.scrim,
    sheetAnimationStyle: AnimationStyle(
      duration: animations.sheetIn,
      reverseDuration: animations.sheetOut,
    ),
    builder: (sheetContext) => Container(
      decoration: BoxDecoration(
        color: sheetContext.colors.surface,
        borderRadius: AppRadius.sheetBorder,
        border: Border.all(
          color: sheetContext.colors.outline,
          width: sheetContext.tokens.borderWidth,
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.l16,
        AppSpacing.xl20,
        AppSpacing.l16,
        MediaQuery.paddingOf(sheetContext).bottom + AppSpacing.l16,
      ),
      child: SingleChildScrollView(child: builder(sheetContext)),
    ),
  );
}

class _OrderBody extends StatelessWidget {
  const _OrderBody({required this.viewModel, required this.order});

  final OrderDetailViewModel viewModel;
  final CustomerOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeCode;
    final contact = order.contact;
    final note = order.note;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.l16),
      children: [
        if (!order.isPending) ...[_ClosedNotice(order: order), verticalSpaceM],
        if (order.isPending) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final line in viewModel.coverage)
                  OrderCoverageRow(line: line),
              ],
            ),
          ),
          verticalSpaceM,
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in order.lines)
                _MoneyRow(
                  label:
                      '${l10n.orderProductUnits(line.units, line.productName.toLowerCase())}'
                      ' × ${MoneyFormat.groupInt(line.unitPriceCup, locale: locale)}',
                  amountCup: line.amountCup,
                ),
              _MoneyRow(
                label: l10n.orderTotal,
                amountCup: order.totalCup,
                strong: true,
              ),
              if (order.advanceCup > 0)
                _MoneyRow(
                  label: l10n.orderPaidBefore,
                  amountCup: order.advanceCup,
                ),
              if (order.status != OrderStatus.cancelled)
                _MoneyRow(
                  label: order.isPending
                      ? l10n.orderRemaining
                      : l10n.orderCollected,
                  amountCup: order.remainingCup,
                  strong: true,
                ),
            ],
          ),
        ),
        if (contact != null) ...[
          verticalSpaceM,
          AppCard(
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: contact));
              if (context.mounted) {
                _showMessage(context, l10n.orderContactCopied);
              }
            },
            child: Row(
              children: [
                Expanded(child: Text(contact, style: context.text.body)),
                horizontalSpaceS,
                const AppIcon(Symbols.content_copy_rounded, size: 20),
              ],
            ),
          ),
        ],
        if (note != null) ...[
          verticalSpaceM,
          AppCard(child: Text(note, style: context.text.body)),
        ],
        verticalSpaceL,
        if (order.isPending) ...[
          AppButton.secondary(
            label: l10n.orderEditCta,
            icon: Symbols.edit_rounded,
            expanded: true,
            onPressed: viewModel.isWorking ? null : viewModel.edit,
          ),
          verticalSpaceS,
          AppButton.text(
            label: l10n.orderCancelCta,
            expanded: true,
            onPressed: viewModel.isWorking ? null : () => _cancel(context),
          ),
        ] else
          AppButton.secondary(
            label: order.status == OrderStatus.delivered
                ? l10n.orderUndoDelivery
                : l10n.orderReopen,
            icon: Symbols.undo_rounded,
            expanded: true,
            onPressed: viewModel.isWorking ? null : () => _reopen(context),
          ),
      ],
    );
  }

  Future<void> _cancel(BuildContext context) async {
    final l10n = context.l10n;
    final bool? keepAdvance;
    if (order.advanceCup == 0) {
      final confirmed = await showAppConfirmSheet(
        context,
        title: l10n.orderCancelTitle,
        message: l10n.orderCancelBody,
        confirmLabel: l10n.orderCancelCta,
        cancelLabel: l10n.orderCancelKeep,
      );
      keepAdvance = confirmed ? false : null;
    } else {
      keepAdvance = await _showSheet<bool>(
        context,
        (_) => _CancelAdvanceSheet(advanceCup: order.advanceCup),
      );
    }
    if (keepAdvance == null) return;
    final done = await viewModel.cancel(keepAdvance: keepAdvance);
    if (!done && context.mounted) _showMessage(context, l10n.orderActionError);
  }

  Future<void> _reopen(BuildContext context) async {
    final l10n = context.l10n;
    final delivered = order.status == OrderStatus.delivered;
    final confirmed = await showAppConfirmSheet(
      context,
      title: delivered ? l10n.orderUndoDelivery : l10n.orderReopen,
      message: delivered ? l10n.orderUndoDeliveryBody : l10n.orderReopenBody,
      confirmLabel: delivered ? l10n.actionUndo : l10n.orderReopenCta,
      cancelLabel: l10n.actionCancel,
      destructive: delivered,
    );
    if (!confirmed) return;
    final done = await viewModel.reopen();
    if (!done && context.mounted) _showMessage(context, l10n.orderActionError);
  }
}

/// Cómo terminó el encargo y qué pasó con el adelanto.
class _ClosedNotice extends StatelessWidget {
  const _ClosedNotice({required this.order});

  final CustomerOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final tokens = context.tokens;
    final delivered = order.status == OrderStatus.delivered;
    final amount = MoneyFormat.groupInt(
      order.advanceCup,
      locale: context.localeCode,
    );
    final fg = delivered
        ? tokens.onSuccessContainer
        : colors.onSecondaryContainer;

    return AppCard(
      backgroundColor: delivered
          ? tokens.successContainer
          : colors.secondaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            delivered ? l10n.orderDelivered : l10n.orderCancelled,
            style: context.text.heading.copyWith(color: fg),
          ),
          if (!delivered && order.advanceCup > 0)
            Text(
              order.advanceKept
                  ? l10n.orderWasKept(amount)
                  : l10n.orderWasReturned(amount),
              style: context.text.body.copyWith(color: fg),
            ),
        ],
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    required this.amountCup,
    this.strong = false,
  });

  final String label;
  final int amountCup;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final style = strong ? context.text.heading : context.text.body;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs4),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpacing.s8,
        children: [
          Text(label, style: style),
          Text(
            MoneyFormat.cup(amountCup, locale: context.localeCode),
            style: style,
          ),
        ],
      ),
    );
  }
}

/// Confirma la entrega y cómo paga lo que falta; devuelve el medio de pago.
class _DeliverSheet extends HookWidget {
  const _DeliverSheet({required this.order, required this.usesPromisedUnits});

  final CustomerOrder order;
  final bool usesPromisedUnits;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final method = useState(PaymentMethod.cash);
    final remaining = order.remainingCup;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.orderDeliverTitle(order.customerName),
          style: context.text.title,
        ),
        verticalSpaceS,
        Text(l10n.orderDeliverBody, style: context.text.body),
        if (usesPromisedUnits) ...[
          verticalSpaceS,
          Text(
            l10n.orderDeliverUsesOthers,
            style: context.text.body.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
        verticalSpaceM,
        _MoneyRow(label: l10n.orderTotal, amountCup: order.totalCup),
        if (order.advanceCup > 0)
          _MoneyRow(label: l10n.orderPaidBefore, amountCup: order.advanceCup),
        _MoneyRow(
          label: l10n.orderRemaining,
          amountCup: remaining,
          strong: true,
        ),
        if (remaining > 0) ...[
          verticalSpaceM,
          Text(l10n.saleHowPaid, style: context.text.heading),
          verticalSpaceS,
          PaymentMethodChips(
            selected: method.value,
            onChanged: (next) => method.value = next,
          ),
        ],
        verticalSpaceL,
        AppButton.primary(
          label: remaining > 0
              ? l10n.orderDeliverConfirm(
                  MoneyFormat.groupInt(remaining, locale: context.localeCode),
                )
              : l10n.orderDeliverConfirmPaid,
          expanded: true,
          onPressed: () => Navigator.of(context).pop(method.value),
        ),
        verticalSpaceS,
        AppButton.text(
          label: l10n.actionCancel,
          expanded: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// No alcanza lo que hay en casa: cuánto falta y cómo conseguirlo.
class _ShortageSheet extends StatelessWidget {
  const _ShortageSheet({required this.viewModel});

  final OrderDetailViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    void go(void Function() open) {
      Navigator.of(context).pop();
      open();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.orderShortTitle, style: context.text.title),
        verticalSpaceS,
        Text(l10n.orderShortBody, style: context.text.body),
        for (final shortage in viewModel.shortages) ...[
          verticalSpaceL,
          Text(
            l10n.orderShortLine(
              shortage.missing,
              shortage.productName.toLowerCase(),
            ),
            style: context.text.heading,
          ),
          verticalSpaceS,
          AppButton.primary(
            label: l10n.actionBake,
            icon: Symbols.local_fire_department_rounded,
            expanded: true,
            onPressed: () => go(() => viewModel.bake(shortage.productId)),
          ),
          verticalSpaceS,
          AppButton.secondary(
            label: l10n.recordBatchCta,
            icon: Symbols.check_rounded,
            expanded: true,
            onPressed: () =>
                go(() => viewModel.recordBatch(shortage.productId)),
          ),
        ],
      ],
    );
  }
}

/// Qué pasó con el adelanto al cancelar: `true` si se lo quedó.
class _CancelAdvanceSheet extends StatelessWidget {
  const _CancelAdvanceSheet({required this.advanceCup});

  final int advanceCup;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final amount = MoneyFormat.groupInt(advanceCup, locale: context.localeCode);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.orderCancelAdvanceTitle(amount), style: context.text.title),
        verticalSpaceL,
        AppButton.secondary(
          label: l10n.orderCancelReturned,
          expanded: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        verticalSpaceXs,
        Text(
          l10n.orderCancelReturnedHelp(amount),
          style: context.text.help,
          textAlign: TextAlign.center,
        ),
        verticalSpaceL,
        AppButton.secondary(
          label: l10n.orderCancelKept,
          expanded: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        verticalSpaceXs,
        Text(
          l10n.orderCancelKeptHelp,
          style: context.text.help,
          textAlign: TextAlign.center,
        ),
        verticalSpaceL,
        AppButton.text(
          label: l10n.orderCancelKeep,
          expanded: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
