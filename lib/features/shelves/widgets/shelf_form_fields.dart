import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/khdoum_ui.dart';

/// Orange "Shelf details" card (name, rack, row, level) followed by the white
/// "Description" card. When [barcode] is given it is appended in a navy
/// "Shelf label" card.
class ShelfFormFields extends StatelessWidget {
  const ShelfFormFields({
    super.key,
    required this.nameController,
    required this.rackNumberController,
    required this.rowNumberController,
    required this.levelNumberController,
    required this.descriptionController,
    this.enabled = true,
    this.barcode,
  });

  final TextEditingController nameController;
  final TextEditingController rackNumberController;
  final TextEditingController rowNumberController;
  final TextEditingController levelNumberController;
  final TextEditingController descriptionController;
  final bool enabled;
  final Widget? barcode;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      ShelfDetailsCard(
        nameController: nameController,
        rackNumberController: rackNumberController,
        rowNumberController: rowNumberController,
        levelNumberController: levelNumberController,
        enabled: enabled,
      ),
      ShelfDescriptionCard(
        controller: descriptionController,
        enabled: enabled,
      ),
      if (barcode != null) ShelfLabelCard(child: barcode),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: spaced(children, 22),
    );
  }
}

class ShelfDetailsCard extends StatelessWidget {
  const ShelfDetailsCard({
    super.key,
    required this.nameController,
    required this.rackNumberController,
    required this.rowNumberController,
    required this.levelNumberController,
    this.enabled = true,
  });

  final TextEditingController nameController;
  final TextEditingController rackNumberController;
  final TextEditingController rowNumberController;
  final TextEditingController levelNumberController;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      tone: CardTone.orange,
      title: 'Shelf details',
      icon: (c) => ShelfGlyph(size: 22, color: c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KField(
            label: 'Name',
            tone: CardTone.orange,
            controller: nameController,
            hint: 'e.g. A1-02',
            enabled: enabled,
          ),
          const SizedBox(height: 14),
          FieldGrid(
            columns: 3,
            children: [
              KField(
                label: 'Rack number',
                tone: CardTone.orange,
                controller: rackNumberController,
                hint: 'A1',
                enabled: enabled,
              ),
              KField(
                label: 'Row number',
                tone: CardTone.orange,
                controller: rowNumberController,
                hint: '02',
                enabled: enabled,
              ),
              KField(
                label: 'Level number',
                tone: CardTone.orange,
                controller: levelNumberController,
                hint: '1',
                enabled: enabled,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ShelfDescriptionCard extends StatelessWidget {
  const ShelfDescriptionCard({
    super.key,
    required this.controller,
    this.enabled = true,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      tone: CardTone.white,
      title: 'Description',
      icon: (c) => Icon(Icons.edit_rounded, color: c, size: 22),
      child: KField(
        label: 'Description',
        tone: CardTone.white,
        controller: controller,
        hint: 'What goes on this shelf',
        maxLines: 4,
        enabled: enabled,
      ),
    );
  }
}

/// Navy card holding the shelf barcode (or a note when there is none yet).
class ShelfLabelCard extends StatelessWidget {
  const ShelfLabelCard({super.key, this.child, this.note});

  final Widget? child;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      tone: CardTone.navy,
      title: 'Shelf label',
      subtitle: note ?? 'Scan to file a parcel here',
      icon: (c) => Icon(Icons.qr_code_2_rounded, color: c, size: 22),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: child ??
            const SizedBox(
              height: 90,
              child: Center(
                child: Icon(Icons.qr_code_2_rounded, color: kRowLine, size: 56),
              ),
            ),
      ),
    );
  }
}
