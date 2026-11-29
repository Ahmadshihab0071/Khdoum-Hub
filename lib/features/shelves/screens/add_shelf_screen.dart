import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/widgets/khdoum_top_bar.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/shelf_model.dart';
import '../providers/shelf_form_provider.dart';
import '../providers/shelves_provider.dart';
import '../widgets/shelf_action_flow.dart';
import '../widgets/shelf_form_fields.dart';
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
    final hubName = context.watch<AuthProvider>().selectedHubName;
    final form = context.watch<ShelfFormProvider>();

    return KhdoumPage(
      children: [
        const KhdoumTopBar(current: HubSection.shelves),
        ShelfScreenHeader(
          title: 'Add',
          accent: 'shelf',
          hubName: hubName.isEmpty ? 'New shelf' : 'New shelf in $hubName',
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
            const right = ShelfLabelCard(note: 'Available after saving');
            if (constraints.maxWidth >= KBreakpoints.tablet - 40) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 115, child: left),
                  const SizedBox(width: 24),
                  const Expanded(flex: 100, child: right),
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
              label: 'Create shelf',
              icon: (c) => BrandIcon(AppAssets.addCircle, color: c),
              onTap: () => _submit(context),
            ),
          ],
        ),
      ],
    );
  }
}
