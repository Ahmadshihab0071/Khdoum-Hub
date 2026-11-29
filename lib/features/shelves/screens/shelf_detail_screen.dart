import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/colors.dart';
import '../../../core/utils/app_alerts.dart';
import '../../../core/widgets/custom_text.dart';
import '../../../core/widgets/responsive.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/shelf_model.dart';
import '../providers/shelves_provider.dart';
import '../widgets/shelf_form_fields.dart';
import '../widgets/shelf_pill_button.dart';
import '../widgets/shelf_screen_header.dart';
import '../widgets/shelf_status_dropdown.dart';

class ShelfDetailScreen extends StatefulWidget {
  const ShelfDetailScreen({super.key, required this.shelfId});

  final String shelfId;

  @override
  State<ShelfDetailScreen> createState() => _ShelfDetailScreenState();
}

class _ShelfDetailScreenState extends State<ShelfDetailScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _rackNumberController;
  late final TextEditingController _rowNumberController;
  late final TextEditingController _levelNumberController;
  late final TextEditingController _descriptionController;

  late bool _isActive;
  bool _initialized = false;
  bool _isSubmitting = false;
  String? _nameError;
  String? _rackNumberError;
  String? _rowNumberError;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _rackNumberController = TextEditingController();
    _rowNumberController = TextEditingController();
    _levelNumberController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) {
      return;
    }
    final shelf = context.read<ShelvesProvider>().getShelfById(widget.shelfId);
    if (shelf != null) {
      _nameController.text = shelf.name;
      _rackNumberController.text = shelf.rackNumber;
      _rowNumberController.text = shelf.rowNumber;
      _levelNumberController.text = shelf.levelNumber ?? '';
      _descriptionController.text = shelf.description ?? '';
      _isActive = shelf.isActive;
    } else {
      _isActive = true;
    }
    _initialized = true;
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

  Future<void> _save() async {
    if (!_validateRequiredFields()) {
      return;
    }

    final hubId = context.read<AuthProvider>().selectedHubApiId;
    if (hubId == null || hubId.isEmpty) {
      setState(() => _locationError = 'No hub selected.');
      return;
    }

    final rackNumber = _rackNumberController.text.trim();
    final rowNumber = _rowNumberController.text.trim();
    final levelNumber = _levelNumberController.text.trim();
    final resolvedLevel = levelNumber.isEmpty ? null : levelNumber;

    final shelvesProvider = context.read<ShelvesProvider>();
    if (!shelvesProvider.isShelfLocationUnique(
      rackNumber: rackNumber,
      rowNumber: rowNumber,
      levelNumber: resolvedLevel,
      excludeShelfId: widget.shelfId,
    )) {
      setState(() {
        _locationError =
            'A shelf with this rack, row, and level already exists.';
      });
      return;
    }

    final description = _descriptionController.text.trim();
    final shelf = ShelfModel(
      shelfId: widget.shelfId,
      name: _nameController.text.trim(),
      rackNumber: rackNumber,
      rowNumber: rowNumber,
      levelNumber: resolvedLevel,
      description: description.isEmpty ? null : description,
      isActive: _isActive,
    );

    setState(() => _isSubmitting = true);
    final success = await shelvesProvider.updateShelf(
      hubId,
      widget.shelfId,
      shelf,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      context.goNamed('shelves');
      return;
    }

    final errorMessage = shelvesProvider.errorMessage;
    if (errorMessage != null) {
      await showErrorAlert(context, text: errorMessage);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const CustomText(
            text: 'Delete shelf',
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          content: CustomText(
            text: 'Delete "${_nameController.text.trim()}"? This cannot be undone.',
            fontSize: 14,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const CustomText(text: 'Cancel', fontSize: 15),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const CustomText(
                text: 'Delete',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: kRed,
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final hubId = context.read<AuthProvider>().selectedHubApiId;
    if (hubId == null || hubId.isEmpty) {
      await showWarningAlert(context, text: 'No hub selected.');
      return;
    }

    setState(() => _isSubmitting = true);
    final provider = context.read<ShelvesProvider>();
    final success = await provider.deleteShelf(hubId, widget.shelfId);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      context.goNamed('shelves');
      return;
    }

    final errorMessage = provider.errorMessage;
    await showErrorAlert(
      context,
      text: errorMessage ?? 'Unable to delete shelf.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final hubName = context.watch<AuthProvider>().selectedHubName;
    final shelf = context.watch<ShelvesProvider>().getShelfById(widget.shelfId);

    if (shelf == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            ShelfScreenHeader(
              title: 'Shelf',
              hubName: hubName,
              onBack: () => context.goNamed('shelves'),
            ),
            const Expanded(
              child: Center(child: CustomText(text: 'Shelf not found')),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: Responsive.pagePadding(context).copyWith(bottom: 0),
              child: ShelfScreenHeader(
                title: shelf.name,
                hubName: hubName,
                onBack: () => context.goNamed('shelves'),
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: Responsive.contentMaxWidth(context),
                  ),
                  child: SingleChildScrollView(
                    padding: Responsive.pagePadding(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShelfFormFields(
                          nameController: _nameController,
                          rackNumberController: _rackNumberController,
                          rowNumberController: _rowNumberController,
                          levelNumberController: _levelNumberController,
                          descriptionController: _descriptionController,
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
                        const SizedBox(height: 32),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final stack =
                                constraints.maxWidth <
                                Responsive.splitLayoutBreakpoint;
                            final deleteBtn = ShelfPillButton(
                              title: 'Delete',
                              icon: Icons.delete_outline,
                              color: const Color(0xFFE57373),
                              height: 48,
                              width: stack ? constraints.maxWidth : null,
                              onTap: _isSubmitting ? null : _delete,
                            );
                            final saveBtn = ShelfPillButton(
                              title: 'Save Changes',
                              icon: Icons.save_outlined,
                              height: 48,
                              width: stack ? constraints.maxWidth : null,
                              isLoading: _isSubmitting,
                              onTap: _save,
                            );

                            if (stack) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ShelfStatusDropdown(
                                    value: _isActive ? 'Active' : 'Suspended',
                                    onChanged: (value) {
                                      setState(
                                        () => _isActive = value == 'Active',
                                      );
                                    },
                                    enabled: !_isSubmitting,
                                    width: constraints.maxWidth,
                                  ),
                                  const SizedBox(height: 12),
                                  deleteBtn,
                                  const SizedBox(height: 12),
                                  saveBtn,
                                ],
                              );
                            }

                            return Row(
                              children: [
                                ShelfStatusDropdown(
                                  value: _isActive ? 'Active' : 'Suspended',
                                  onChanged: (value) {
                                    setState(
                                      () => _isActive = value == 'Active',
                                    );
                                  },
                                  enabled: !_isSubmitting,
                                ),
                                const Spacer(),
                                deleteBtn,
                                const SizedBox(width: 12),
                                saveBtn,
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
