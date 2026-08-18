import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../auth/providers/auth_provider.dart';
import '../models/shelf_model.dart';
import '../providers/shelf_form_provider.dart';
import '../providers/shelves_provider.dart';
import '../widgets/shelf_action_flow.dart';
import '../widgets/shelf_form_fields.dart';
import '../widgets/shelf_pill_button.dart';
import '../widgets/shelf_screen_header.dart';
import '../widgets/shelf_status_dropdown.dart';

class AddShelfScreen extends StatelessWidget {
  const AddShelfScreen({super.key, this.existingShelves = const []});

  final List<ShelfModel> existingShelves;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          ShelfFormProvider.forCreate(existingShelves: existingShelves),
      child: const _AddShelfBody(),
    );
  }
}

class _AddShelfBody extends StatelessWidget {
  const _AddShelfBody();

  Future<void> _submit(BuildContext context) async {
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
    ShelfModel? created;
    await runShelfAction(
      context: context,
      action: () async {
        final success = await shelvesProvider.createShelf(
          hubId,
          form.buildShelf(),
        );
        if (success) {
          created = shelvesProvider.lastCreatedShelf;
        }
        return success;
      },
      successMessage: 'Shelf added successfully!',
      resolveErrorMessage: () => shelvesProvider.errorMessage,
      navigateBack: () => context.pop(created ?? true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    final hubName = context.watch<AuthProvider>().selectedHubName;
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
                title: 'Add Shelf',
                hubName: hubName,
                onBack: () => context.pop(),
              ),
              const SizedBox(height: 40),
              ShelfFormFields(
                nameController: form.nameController,
                rackNumberController: form.rackNumberController,
                rowNumberController: form.rowNumberController,
                levelNumberController: form.levelNumberController,
                descriptionController: form.descriptionController,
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
                    title: 'Add Shelf',
                    onTap: () => _submit(context),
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
