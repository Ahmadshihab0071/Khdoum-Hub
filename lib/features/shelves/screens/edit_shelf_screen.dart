import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_alerts.dart';
import '../../../core/utils/barcode_printer.dart';
import '../../../core/utils/shelf_barcode_data.dart';
import '../../../core/widgets/khdoum_top_bar.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/shelf_model.dart';
import '../providers/shelf_form_provider.dart';
import '../providers/shelves_provider.dart';
import '../widgets/shelf_action_flow.dart';
import '../widgets/shelf_barcode_display.dart';
import '../widgets/shelf_form_fields.dart';
import '../widgets/shelf_screen_header.dart';
import '../widgets/shelf_status_dropdown.dart';

class ShelfEditArgs {
  const ShelfEditArgs({
    required this.shelf,
    this.existingShelves = const [],
  });

  final ShelfModel shelf;
  final List<ShelfModel> existingShelves;
}

class EditShelfScreen extends StatelessWidget {
  const EditShelfScreen({
    super.key,
    required this.shelf,
    this.existingShelves = const [],
  });

  final ShelfModel shelf;
  final List<ShelfModel> existingShelves;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ShelfFormProvider.fromShelf(
        shelf,
        existingShelves: existingShelves,
      ),
      child: _EditShelfBody(shelf: shelf),
    );
  }
}

class _EditShelfBody extends StatelessWidget {
  const _EditShelfBody({required this.shelf});

  final ShelfModel shelf;

  Future<void> _save(BuildContext context) async {
    final form = context.read<ShelfFormProvider>();
    final error = form.validate();
    if (error != null) {
      await showShelfWarning(context, error);
      return;
    }

    final hubId = context.read<AuthProvider>().selectedHubApiId;
    if (hubId == null || hubId.isEmpty) {
      await showShelfWarning(context, 'No hub selected.');
      return;
    }

    final shelvesProvider = context.read<ShelvesProvider>();
    await runShelfAction(
      context: context,
      action: () => shelvesProvider.updateShelf(
        hubId,
        shelf.shelfId,
        form.buildShelf(shelfId: shelf.shelfId),
      ),
      successMessage: 'Shelf updated successfully!',
      resolveErrorMessage: () => shelvesProvider.errorMessage,
      navigateBack: () => context.pop(true),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return BrandDialog(
          title: 'Delete shelf',
          subtitle: shelf.name,
          maxWidth: 480,
          iconBackground: kSignalOrange,
          icon: (c) => BrandIcon(AppAssets.delete, color: c),
          body: Text(
            'Delete "${shelf.name}"? This cannot be undone.',
            style: AppTextStyles.body(fontSize: 19, color: kDeepNavy),
          ),
          footer: Row(
            children: [
              KButton(
                label: 'Cancel',
                tone: KButtonTone.white,
                onTap: () => Navigator.of(dialogContext).pop(false),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: KButton(
                  label: 'Delete shelf',
                  tone: KButtonTone.danger,
                  expand: true,
                  icon: (c) => BrandIcon(AppAssets.delete, color: c),
                  onTap: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final hubId = context.read<AuthProvider>().selectedHubApiId;
    if (hubId == null || hubId.isEmpty) {
      await showShelfWarning(context, 'No hub selected.');
      return;
    }

    final shelvesProvider = context.read<ShelvesProvider>();
    await runShelfAction(
      context: context,
      action: () => shelvesProvider.deleteShelf(hubId, shelf.shelfId),
      successMessage: 'Shelf deleted successfully!',
      resolveErrorMessage: () => shelvesProvider.errorMessage,
      navigateBack: () => context.pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<ShelfFormProvider>();
    final hubName = context.watch<AuthProvider>().selectedHubName;
    final hasId = shelf.shelfId.isNotEmpty;
    // Shelf barcode carries the shelf's Hub ID so the courier app can match
    // it against the shipment's hub.
    final shelfCodeData = shelfBarcodeData(
      shelf.shelfId,
      context.watch<AuthProvider>().selectedHubHubId ?? '',
    );

    return KhdoumPage(
      children: [
        const KhdoumTopBar(current: HubSection.shelves),
        ShelfScreenHeader(
          title: shelf.name,
          hubName: hubName.isEmpty
              ? 'Edit the shelf\u2019s place in this hub'
              : 'Edit the shelf\u2019s place in $hubName',
          onBack: () => context.pop(),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final left = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ShelfDetailsCard(
                  nameController: form.nameController,
                  rackNumberController: form.rackNumberController,
                  rowNumberController: form.rowNumberController,
                  levelNumberController: form.levelNumberController,
                ),
                const SizedBox(height: 22),
                ShelfDescriptionCard(controller: form.descriptionController),
              ],
            );
            final right = ShelfLabelCard(
              note: hasId ? null : 'Available after saving',
              child: hasId
                  ? ShelfBarcodeDisplay(
                      shelfId: shelfCodeData,
                      caption: shelf.name.isEmpty ? shelf.shelfId : shelf.name,
                    )
                  : null,
            );
            if (constraints.maxWidth >= KBreakpoints.tablet - 40) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 115, child: left),
                  const SizedBox(width: 24),
                  Expanded(flex: 100, child: right),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [left, const SizedBox(height: 22), right],
            );
          },
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ShelfStatusDropdown(
              value: form.status,
              onChanged: form.setStatus,
            ),
            KButton(
              label: 'Save changes',
              icon: (c) => BrandIcon(AppAssets.save, color: c),
              onTap: () => _save(context),
            ),
            if (hasId)
              KButton(
                label: 'Print barcode',
                tone: KButtonTone.navy,
                icon: (c) => Icon(Icons.print_rounded, color: c, size: 20),
                onTap: () => printBarcodeLabel(
                  context,
                  shelfCodeData,
                  shelfLabel: true,
                  label: shelf.shelfId,
                ),
              ),
            KButton(
              label: 'Delete',
              tone: KButtonTone.danger,
              icon: (c) => BrandIcon(AppAssets.delete, color: c),
              onTap: () => _confirmDelete(context),
            ),
          ],
        ),
      ],
    );
  }
}
