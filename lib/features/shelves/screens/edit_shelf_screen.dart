import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_text.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/shelf_model.dart';
import '../providers/shelf_form_provider.dart';
import '../providers/shelves_provider.dart';
import '../widgets/shelf_action_flow.dart';
import '../widgets/shelf_barcode_display.dart';
import '../widgets/shelf_form_fields.dart';
import '../widgets/shelf_pill_button.dart';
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          content: const CustomText(
            text: 'Do you want to delete this shelf?',
            fontSize: 16,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const CustomText(text: 'No', fontSize: 15),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const CustomText(
                text: 'Yes',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: kRed,
              ),
            ),
          ],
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
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    final form = context.watch<ShelfFormProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShelfScreenHeader(
                title: shelf.name,
                hubName: shelf.shelfId,
                onBack: () => context.pop(),
              ),
              const SizedBox(height: 40),
              ShelfFormFields(
                nameController: form.nameController,
                rackNumberController: form.rackNumberController,
                rowNumberController: form.rowNumberController,
                levelNumberController: form.levelNumberController,
                descriptionController: form.descriptionController,
                barcode: shelf.shelfId.isNotEmpty
                    ? ShelfBarcodeDisplay(shelfId: shelf.shelfId)
                    : null,
              ),
              const SizedBox(height: 30),
              Wrap(
                spacing: isMobile ? 10 : 25,
                runSpacing: 10,
                children: [
                  ShelfStatusDropdown(
                    width: isMobile ? 140 : 250,
                    value: form.status,
                    onChanged: form.setStatus,
                  ),
                  ShelfPillButton(
                    width: isMobile ? 140 : 250,
                    title: 'Delete',
                    icon: Icons.delete_outline,
                    color: const Color(0xffDD745D),
                    onTap: () => _confirmDelete(context),
                  ),
                  ShelfPillButton(
                    width: isMobile ? 140 : 250,
                    title: 'Save Changes',
                    icon: Icons.save_outlined,
                    onTap: () => _save(context),
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
