import 'package:flutter/material.dart';

import '../models/shelf_model.dart';

class ShelfFormProvider extends ChangeNotifier {
  final TextEditingController nameController;
  final TextEditingController rackNumberController;
  final TextEditingController rowNumberController;
  final TextEditingController levelNumberController;
  final TextEditingController descriptionController;

  final List<ShelfModel> existingShelves;
  final String? excludeShelfId;
  String status;

  ShelfFormProvider._({
    required this.nameController,
    required this.rackNumberController,
    required this.rowNumberController,
    required this.levelNumberController,
    required this.descriptionController,
    required this.existingShelves,
    required this.excludeShelfId,
    required this.status,
  });

  factory ShelfFormProvider.forCreate({
    List<ShelfModel> existingShelves = const [],
  }) {
    return ShelfFormProvider._(
      nameController: TextEditingController(),
      rackNumberController: TextEditingController(),
      rowNumberController: TextEditingController(),
      levelNumberController: TextEditingController(),
      descriptionController: TextEditingController(),
      existingShelves: existingShelves,
      excludeShelfId: null,
      status: 'Active',
    );
  }

  factory ShelfFormProvider.fromShelf(
    ShelfModel shelf, {
    List<ShelfModel> existingShelves = const [],
  }) {
    return ShelfFormProvider._(
      nameController: TextEditingController(text: shelf.name),
      rackNumberController: TextEditingController(text: shelf.rackNumber),
      rowNumberController: TextEditingController(text: shelf.rowNumber),
      levelNumberController: TextEditingController(
        text: shelf.levelNumber ?? '',
      ),
      descriptionController: TextEditingController(
        text: shelf.description ?? '',
      ),
      existingShelves: existingShelves,
      excludeShelfId: shelf.shelfId,
      status: shelf.isActive ? 'Active' : 'Suspended',
    );
  }

  bool get isActive => status == 'Active';

  void setStatus(String value) {
    if (status != value) {
      status = value;
      notifyListeners();
    }
  }

  String? validate() {
    if (nameController.text.trim().isEmpty) {
      return 'Name is required.';
    }
    if (rackNumberController.text.trim().isEmpty) {
      return 'Rack number is required.';
    }
    if (rowNumberController.text.trim().isEmpty) {
      return 'Row number is required.';
    }

    final rack = rackNumberController.text.trim();
    final row = rowNumberController.text.trim();
    final level = levelNumberController.text.trim();
    final taken = existingShelves.any((shelf) {
      if (excludeShelfId != null && shelf.shelfId == excludeShelfId) {
        return false;
      }
      return shelf.rackNumber.trim() == rack &&
          shelf.rowNumber.trim() == row &&
          (shelf.levelNumber ?? '').trim() == level;
    });
    if (taken) {
      return 'A shelf with this rack, row, and level already exists.';
    }
    return null;
  }

  ShelfModel buildShelf({String shelfId = ''}) {
    final level = levelNumberController.text.trim();
    final description = descriptionController.text.trim();

    return ShelfModel(
      shelfId: shelfId,
      name: nameController.text.trim(),
      rackNumber: rackNumberController.text.trim(),
      rowNumber: rowNumberController.text.trim(),
      levelNumber: level.isEmpty ? null : level,
      description: description.isEmpty ? null : description,
      isActive: isActive,
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    rackNumberController.dispose();
    rowNumberController.dispose();
    levelNumberController.dispose();
    descriptionController.dispose();
    super.dispose();
  }
}
