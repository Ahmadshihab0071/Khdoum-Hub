import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/shelf_model.dart';
import '../providers/shelves_provider.dart';
import 'shelf_form_fields.dart';
import 'shelf_status_dropdown.dart';

Future<void> showShelfFormSheet(
  BuildContext context, {
  ShelfModel? shelf,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => ShelfFormSheet(existingShelf: shelf),
  );
}

class ShelfFormSheet extends StatefulWidget {
  const ShelfFormSheet({super.key, this.existingShelf});

  final ShelfModel? existingShelf;

  @override
  State<ShelfFormSheet> createState() => _ShelfFormSheetState();
}

class _ShelfFormSheetState extends State<ShelfFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _rackNumberController;
  late final TextEditingController _rowNumberController;
  late final TextEditingController _levelNumberController;
  late final TextEditingController _descriptionController;

  late bool _isActive;
  bool _isSubmitting = false;
  String? _nameError;
  String? _rackNumberError;
  String? _rowNumberError;
  String? _locationError;

  bool get _isEditing => widget.existingShelf != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingShelf;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _rackNumberController = TextEditingController(
      text: existing?.rackNumber ?? '',
    );
    _rowNumberController = TextEditingController(
      text: existing?.rowNumber ?? '',
    );
    _levelNumberController = TextEditingController(
      text: existing?.levelNumber ?? '',
    );
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _isActive = existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _rackNumberController.dispose();
    _rowNumberController.dispose();
    _levelNumberController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  bool _validateRequiredFields() {
    final name = _nameController.text.trim();
    final rackNumber = _rackNumberController.text.trim();
    final rowNumber = _rowNumberController.text.trim();

    setState(() {
      _nameError = name.isEmpty ? 'Name is required' : null;
      _rackNumberError = rackNumber.isEmpty ? 'Rack number is required' : null;
      _rowNumberError = rowNumber.isEmpty ? 'Row number is required' : null;
      _locationError = null;
    });

    return _nameError == null &&
        _rackNumberError == null &&
        _rowNumberError == null;
  }

  Future<void> _submit() async {
    if (!_validateRequiredFields()) {
      return;
    }

    final hubId = context.read<AuthProvider>().selectedHubApiId;
    if (hubId == null || hubId.isEmpty) {
      setState(() {
        _locationError = 'No hub selected.';
      });
      return;
    }

    final rackNumber = _rackNumberController.text.trim();
    final rowNumber = _rowNumberController.text.trim();
    final levelNumber = _levelNumberController.text.trim();
    final resolvedLevel = levelNumber.isEmpty ? null : levelNumber;

    final shelvesProvider = context.read<ShelvesProvider>();
    final isUnique = shelvesProvider.isShelfLocationUnique(
      rackNumber: rackNumber,
      rowNumber: rowNumber,
      levelNumber: resolvedLevel,
      excludeShelfId: widget.existingShelf?.shelfId,
    );

    if (!isUnique) {
      setState(() {
        _locationError =
            'A shelf with this rack, row, and level already exists.';
      });
      return;
    }

    final description = _descriptionController.text.trim();
    final shelf = ShelfModel(
      shelfId: widget.existingShelf?.shelfId ?? '',
      name: _nameController.text.trim(),
      rackNumber: rackNumber,
      rowNumber: rowNumber,
      levelNumber: resolvedLevel,
      description: description.isEmpty ? null : description,
      isActive: _isActive,
    );

    setState(() => _isSubmitting = true);

    final success = _isEditing
        ? await shelvesProvider.updateShelf(hubId, shelf.shelfId, shelf)
        : await shelvesProvider.createShelf(hubId, shelf);

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    if (success) {
      Navigator.of(context).pop();
      return;
    }

    final errorMessage = shelvesProvider.errorMessage;
    if (errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errorMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxHeight = media.size.height * 0.9;

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: 560),
          child: Material(
            color: kBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: kBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: CustomText(
                          text: _isEditing ? 'Edit shelf' : 'Create shelf',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: kTextDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ShelfFormFields(
                    nameController: _nameController,
                    rackNumberController: _rackNumberController,
                    rowNumberController: _rowNumberController,
                    levelNumberController: _levelNumberController,
                    descriptionController: _descriptionController,
                    enabled: !_isSubmitting,
                  ),
                  const SizedBox(height: 16),
                  ShelfStatusDropdown(
                    value: _isActive ? 'Active' : 'Suspended',
                    onChanged: (value) {
                      setState(() => _isActive = value == 'Active');
                    },
                    enabled: !_isSubmitting,
                  ),
                  if (_locationError != null) ...[
                    const SizedBox(height: 12),
                    CustomText(
                      text: _locationError!,
                      fontSize: 13,
                      color: kRed,
                    ),
                  ],
                  const SizedBox(height: 24),
                  CustomButton(
                    title: _isEditing ? 'Save changes' : 'Create shelf',
                    height: 52,
                    radius: 16,
                    titleSize: 16,
                    isLoading: _isSubmitting,
                    onTap: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
