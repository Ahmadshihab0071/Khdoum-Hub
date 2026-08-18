class ShipmentStatusOption {
  const ShipmentStatusOption({
    required this.statusKey,
    required this.label,
  });

  final String statusKey;
  final String label;

  factory ShipmentStatusOption.fromJson(Map<String, dynamic> json) {
    final statusKey = (json['statusKey'] ??
            json['key'] ??
            json['value'] ??
            json['status'] ??
            json['actionKey'])
        ?.toString();

    if (statusKey == null || statusKey.isEmpty) {
      throw FormatException('Status option is missing statusKey: $json');
    }

    final label = (json['label'] ??
            json['name'] ??
            json['title'] ??
            json['displayName'] ??
            statusKey)
        .toString();

    return ShipmentStatusOption(statusKey: statusKey, label: label);
  }
}
