import 'package:flutter/material.dart';

import '../../../core/widgets/custom_text_field.dart';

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
    if (MediaQuery.sizeOf(context).width < 700) {
      return Column(
        children: [
          CustomTextField(
            hintText: 'Name',
            controller: nameController,
            enabled: enabled,
          ),
          const SizedBox(height: 10),
          CustomTextField(
            hintText: 'Rack Number',
            controller: rackNumberController,
            enabled: enabled,
          ),
          const SizedBox(height: 10),
          CustomTextField(
            hintText: 'Row Number',
            controller: rowNumberController,
            enabled: enabled,
          ),
          const SizedBox(height: 10),
          CustomTextField(
            hintText: 'Level Number',
            controller: levelNumberController,
            enabled: enabled,
          ),
          const SizedBox(height: 10),
          CustomTextField(
            hintText: 'Description',
            controller: descriptionController,
            enabled: enabled,
          ),
          if (barcode != null) ...[
            const SizedBox(height: 10),
            barcode!,
          ],
        ],
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 70),
          child: Row(
            children: [
              Expanded(
                child: CustomTextField(
                  hintText: 'Name',
                  controller: nameController,
                  enabled: enabled,
                ),
              ),
              const SizedBox(width: 50),
              Expanded(
                child: CustomTextField(
                  hintText: 'Rack Number',
                  controller: rackNumberController,
                  enabled: enabled,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        Padding(
          padding: const EdgeInsets.only(right: 70),
          child: Row(
            children: [
              Expanded(
                child: CustomTextField(
                  hintText: 'Row Number',
                  controller: rowNumberController,
                  enabled: enabled,
                ),
              ),
              const SizedBox(width: 50),
              Expanded(
                child: CustomTextField(
                  hintText: 'Level Number',
                  controller: levelNumberController,
                  enabled: enabled,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        Padding(
          padding: const EdgeInsets.only(right: 70),
          child: Row(
            children: [
              Expanded(
                child: CustomTextField(
                  hintText: 'Description',
                  controller: descriptionController,
                  enabled: enabled,
                ),
              ),
              const SizedBox(width: 50),
              Expanded(
                child: barcode == null
                    ? const SizedBox.shrink()
                    : Center(child: barcode),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
