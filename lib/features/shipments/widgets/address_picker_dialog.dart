import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_alerts.dart';
import '../../../core/utils/maps_platform.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../models/governorate_model.dart';
import '../providers/address_picker_provider.dart';
import 'shipments_embedded_map_view.dart';

/// Opens the "select address on map" dialog (same flow as the Courier app's
/// change-address screen). Returns the `variables.address` map and a
/// readable label, or null when cancelled.
Future<({Map<String, dynamic> address, String label})?> showAddressPickerDialog(
  BuildContext context, {
  required String title,
  required double initialLatitude,
  required double initialLongitude,
  required List<GovernorateModel> governorates,
}) {
  return showAppDialog<({Map<String, dynamic> address, String label})>(
    context: context,
    builder: (_) => ChangeNotifierProvider(
      create: (_) => AddressPickerProvider(
        initialLatitude: initialLatitude,
        initialLongitude: initialLongitude,
        governorates: governorates,
      ),
      child: _AddressPickerDialog(title: title),
    ),
  );
}

class _AddressPickerDialog extends StatefulWidget {
  const _AddressPickerDialog({required this.title});

  final String title;

  @override
  State<_AddressPickerDialog> createState() => _AddressPickerDialogState();
}

class _AddressPickerDialogState extends State<_AddressPickerDialog> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _confirm(AddressPickerProvider picker) async {
    final address = picker.buildAddress();
    if (address == null) {
      await showWarningAlert(context, text: 'Could not resolve governorate for this location');
      return;
    }
    final label = picker.result?.formattedAddress ?? '${picker.latitude}, ${picker.longitude}';
    Navigator.of(context).pop((address: address, label: label));
  }

  @override
  Widget build(BuildContext context) {
    final picker = context.watch<AddressPickerProvider>();
    final result = picker.result;

    return BrandDialog(
      title: widget.title,
      subtitle: 'Move the map to place the pin on the new address',
      maxWidth: 720,
      icon: (c) => Icon(Icons.location_on_rounded, color: c, size: 22),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DialogSearchField(
            controller: _search,
            hint: 'Search location',
            onChanged: picker.onSearchChanged,
          ),
          if (picker.isSearching)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator(color: kSacredOrange)),
            )
          else if (picker.searchResults.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...spaced(
              [
                for (final place in picker.searchResults)
                  OptionRow(
                    title: place.formattedAddress,
                    selected: false,
                    onTap: () {
                      _search.clear();
                      picker.selectSearchResult(place);
                    },
                  ),
              ],
              6,
            ),
          ],
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 360,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PickerMap(picker: picker),
                  const IgnorePointer(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 40),
                        child: Icon(Icons.location_on, color: kSacredOrange, size: 48),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          FieldLabel('Selected address', color: kDeepNavy),
          const SizedBox(height: 6),
          Text(
            picker.isResolving
                ? 'Looking up address…'
                : (result?.formattedAddress.isNotEmpty ?? false)
                    ? result!.formattedAddress
                    : 'No address found for this point',
            style: AppTextStyles.body(fontSize: 17, color: kDeepNavy),
          ),
          if (!picker.isResolving) ...[
            const SizedBox(height: 4),
            Text(
              picker.governorateName != null
                  ? 'Governorate: ${picker.governorateName}'
                  : 'Governorate not recognised for this point',
              style: AppTextStyles.body(fontSize: 15, color: picker.governorateName != null ? kMuted : kSacredOrange),
            ),
          ],
        ],
      ),
      footer: KButton(
        label: 'Use this address',
        expand: true,
        icon: (c) => BrandIcon(AppAssets.checkCircle, color: c),
        onTap: picker.isResolving ? null : () => _confirm(picker),
      ),
    );
  }
}

/// Google Map on Android/iOS, OpenStreetMap elsewhere (web) — same split as
/// the rest of the hub app (`useNativeGoogleMap`).
class _PickerMap extends StatelessWidget {
  const _PickerMap({required this.picker});

  final AddressPickerProvider picker;

  @override
  Widget build(BuildContext context) {
    // Re-created only when the picker jumps to a new place (search result).
    final key = ValueKey(picker.cameraRevision);
    if (useNativeGoogleMap) {
      return GoogleMap(
        key: key,
        initialCameraPosition: CameraPosition(
          target: LatLng(picker.latitude, picker.longitude),
          zoom: 15,
        ),
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        mapToolbarEnabled: false,
        onCameraMove: (position) => picker.onCenterChanged(position.target.latitude, position.target.longitude),
      );
    }
    return ShipmentsEmbeddedMapView(
      key: key,
      shipments: const [],
      onMarkerTap: (_) {},
      initialLatitude: picker.latitude,
      initialLongitude: picker.longitude,
      initialZoom: 15,
      onCameraChanged: (latitude, longitude, _) => picker.onCenterChanged(latitude, longitude),
    );
  }
}
