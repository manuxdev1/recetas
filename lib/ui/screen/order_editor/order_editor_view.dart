import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/di/di.dart';
import 'package:recetas/domain/model/commerce/models.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/screen/order_editor/order_editor_viewmodel.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// Anotar o cambiar un encargo: qué, cuántos, quién y cuándo; lo demás aparte.
class OrderEditorView extends StackedView<OrderEditorViewModel> {
  const OrderEditorView({super.key, this.orderId});

  final String? orderId;

  @override
  OrderEditorViewModel viewModelBuilder(BuildContext context) =>
      getIt<OrderEditorViewModel>();

  @override
  void onViewModelReady(OrderEditorViewModel viewModel) =>
      viewModel.init(orderId: orderId);

  @override
  Widget builder(
    BuildContext context,
    OrderEditorViewModel viewModel,
    Widget? child,
  ) {
    final l10n = context.l10n;

    Future<void> close() async {
      if (viewModel.isSaving) return;
      if (viewModel.hasChanges &&
          !await showAppConfirmSheet(
            context,
            title: l10n.orderDiscardTitle,
            message: l10n.orderDiscardBody,
            confirmLabel: l10n.orderDiscardCta,
            cancelLabel: l10n.orderDiscardKeep,
          )) {
        return;
      }
      viewModel.goBack();
    }

    return PopScope(
      canPop: !viewModel.hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) close();
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppScreenHeader(
                title: viewModel.isEditing
                    ? l10n.orderEditTitle
                    : l10n.ordersNew,
                backIcon: Symbols.close_rounded,
                backTooltip: l10n.actionClose,
                onBack: close,
              ),
              Expanded(
                child: AppDelayedLoader(
                  isLoading: viewModel.isBusy,
                  hasData: viewModel.hasLoaded,
                  skeleton: const AppScreenSkeleton(rowCount: 4),
                  errorTitle: viewModel.hasError
                      ? l10n.loadingLoadErrorTitle
                      : null,
                  errorBody: viewModel.hasError
                      ? l10n.loadingLoadErrorBody
                      : null,
                  onRetry: viewModel.load,
                  child: viewModel.products.isEmpty
                      ? SingleChildScrollView(
                          child: AppEmptyState(
                            icon: Symbols.menu_book_rounded,
                            title: l10n.orderNoProductsTitle,
                            description: l10n.orderNoProductsBody,
                            actionLabel: l10n.orderNoProductsCta,
                            onAction: viewModel.createProduct,
                          ),
                        )
                      : _OrderForm(viewModel: viewModel),
                ),
              ),
              if (viewModel.products.isNotEmpty) _SaveBar(viewModel: viewModel),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderForm extends HookWidget {
  const _OrderForm({required this.viewModel});

  final OrderEditorViewModel viewModel;

  Future<void> _pickDay(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = viewModel.dueDay;
    final initial = due == null
        ? today
        : DateTime(due.year, due.month, due.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      // Un encargo atrasado conserva su fecha mientras no la cambie.
      firstDate: initial.isBefore(today) ? initial : today,
      lastDate: DateTime(now.year + 2, now.month, now.day),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (picked != null) viewModel.setDueDay(picked);
  }

  Future<void> _pickTime(BuildContext context) async {
    final minutes = viewModel.dueMinutes ?? 15 * 60;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      initialEntryMode: TimePickerEntryMode.dialOnly,
    );
    if (picked != null) {
      viewModel.setDueMinutes(picked.hour * 60 + picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = useTextEditingController(text: viewModel.name);
    final contact = useTextEditingController(text: viewModel.contact);
    final note = useTextEditingController(text: viewModel.note);
    final showExtras = useState(viewModel.hasExtras);

    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final tomorrow = DateTime.utc(now.year, now.month, now.day + 1);
    final due = viewModel.dueDay;
    final isOtherDay = due != null && due != today && due != tomorrow;
    final minutes = viewModel.dueMinutes;
    final suggestions = viewModel.suggestions;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.l16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.orderWhatLabel, style: context.text.heading),
          verticalSpaceS,
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final product in viewModel.products)
                AppChip(
                  label: product.name,
                  showCheckWhenSelected: true,
                  selected: viewModel.lines.any(
                    (l) => l.productId == product.id,
                  ),
                  onTap: () => viewModel.toggleProduct(product),
                ),
            ],
          ),
          for (final line in viewModel.lines) ...[
            verticalSpaceM,
            _LineCard(
              key: ValueKey(line.productId),
              line: line,
              onUnits: (units) => viewModel.setUnits(line, units),
              onPrice: (price) => viewModel.setUnitPrice(line, price),
            ),
          ],
          verticalSpaceXl,
          AppTextField(
            label: l10n.orderWhoLabel,
            hint: l10n.orderWhoHint,
            controller: name,
            maxLength: 60,
            textCapitalization: TextCapitalization.words,
            onChanged: viewModel.setName,
          ),
          if (suggestions.isNotEmpty) ...[
            verticalSpaceS,
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                for (final customer in suggestions)
                  AppChip(
                    label: customer.name,
                    selected: false,
                    onTap: () {
                      name.text = customer.name;
                      viewModel.setName(customer.name);
                      final known = customer.contact;
                      if (known != null && contact.text.isEmpty) {
                        contact.text = known;
                        viewModel.setContact(known);
                      }
                    },
                  ),
              ],
            ),
          ],
          verticalSpaceXl,
          Text(l10n.orderWhenLabel, style: context.text.heading),
          verticalSpaceS,
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              AppChip(
                label: l10n.salesDayToday,
                selected: due == today,
                onTap: () => viewModel.setDueDay(today),
              ),
              AppChip(
                label: l10n.orderDayTomorrow,
                selected: due == tomorrow,
                onTap: () => viewModel.setDueDay(tomorrow),
              ),
              AppChip(
                label: isOtherDay
                    ? orderDayLabel(context, due)
                    : l10n.orderOtherDay,
                icon: Symbols.calendar_month_rounded,
                selected: isOtherDay,
                onTap: () => _pickDay(context),
              ),
              AppChip(
                label: minutes == null
                    ? l10n.orderAddTime
                    : QuantityFormat.clock(minutes),
                icon: Symbols.schedule_rounded,
                selected: minutes != null,
                onTap: () => _pickTime(context),
              ),
            ],
          ),
          if (minutes != null)
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton.text(
                label: l10n.orderRemoveTime,
                compact: true,
                onPressed: () => viewModel.setDueMinutes(null),
              ),
            ),
          verticalSpaceXl,
          if (!showExtras.value)
            AppDashedButton(
              label: l10n.orderMoreCta,
              onTap: () => showExtras.value = true,
            )
          else ...[
            AppAmountField(
              label: l10n.orderAdvance,
              value: viewModel.advanceCup,
              onChanged: viewModel.setAdvance,
              helperText: viewModel.hasSavedAdvance
                  ? l10n.orderAdvanceEditHelp
                  : l10n.orderAdvanceHelp,
            ),
            if (viewModel.advanceTooHigh) ...[
              verticalSpaceXs,
              Text(
                l10n.orderAdvanceTooHigh(
                  MoneyFormat.groupInt(
                    viewModel.totalCup,
                    locale: context.localeCode,
                  ),
                ),
                style: context.text.help.copyWith(
                  color: context.colors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (viewModel.advanceCup > 0) ...[
              verticalSpaceS,
              PaymentMethodChips(
                selected: viewModel.advanceMethod,
                onChanged: viewModel.setAdvanceMethod,
              ),
            ],
            verticalSpaceL,
            AppTextField(
              label: l10n.orderContactLabel,
              controller: contact,
              maxLength: 120,
              onChanged: viewModel.setContact,
            ),
            verticalSpaceL,
            AppTextField(
              label: l10n.orderNoteLabel,
              hint: l10n.orderNoteHint,
              controller: note,
              minLines: 2,
              maxLines: 5,
              maxLength: 300,
              onChanged: viewModel.setNote,
            ),
          ],
        ],
      ),
    );
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard({
    super.key,
    required this.line,
    required this.onUnits,
    required this.onPrice,
  });

  final OrderLine line;
  final ValueChanged<int> onUnits;
  final ValueChanged<int> onPrice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(line.productName, style: context.text.heading),
          verticalSpaceS,
          // Con letra grande y miles de unidades se achica en vez de salirse.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AppStepper(
              value: line.units,
              min: 1,
              keypadTitle: line.productName,
              keypadSuffix: l10n.unitShort,
              onChanged: onUnits,
            ),
          ),
          verticalSpaceS,
          AppButton.secondary(
            label: line.unitPriceCup > 0
                ? l10n.orderUnitPrice(
                    MoneyFormat.groupInt(
                      line.unitPriceCup,
                      locale: context.localeCode,
                    ),
                  )
                : l10n.orderSetPrice,
            icon: Symbols.edit_rounded,
            onPressed: () async {
              final price = await showNumericKeypadSheet(
                context,
                initialValue: line.unitPriceCup,
                title: l10n.orderUnitPriceKeypad,
                suffix: 'CUP',
              );
              if (price != null) onPrice(price);
            },
          ),
        ],
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.viewModel});

  final OrderEditorViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.localeCode;
    final missing = viewModel.missingField;

    return StickyBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l10n.orderTotal, style: context.text.heading),
              Text(
                MoneyFormat.cup(viewModel.totalCup, locale: locale),
                style: context.text.smallFigure,
              ),
            ],
          ),
          Text(switch (missing) {
            OrderMissingField.product => l10n.orderNeedProduct,
            OrderMissingField.price => l10n.orderNeedPrice,
            OrderMissingField.name => l10n.orderNeedName,
            OrderMissingField.day => l10n.orderNeedDay,
            OrderMissingField.advance => l10n.orderNeedAdvance,
            null => l10n.orderToCollect(
              MoneyFormat.groupInt(
                viewModel.totalCup - viewModel.advanceCup,
                locale: locale,
              ),
            ),
          }, style: context.text.help),
          verticalSpaceS,
          AppButton.primary(
            label: l10n.orderSaveCta,
            icon: Symbols.check_rounded,
            expanded: true,
            onPressed: missing != null || viewModel.isSaving
                ? null
                : () => _save(context),
          ),
        ],
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final l10n = context.l10n;
    // El mensaje se ve en la pantalla a la que vuelve.
    final messenger = ScaffoldMessenger.of(context);
    final saved = await viewModel.save();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(saved ? l10n.orderSaved : l10n.orderSaveError)),
      );
  }
}
