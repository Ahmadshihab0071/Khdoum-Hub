class HubUserModel {
  const HubUserModel({
    required this.hubUserId,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.email,
    required this.isActive,
  });

  final String hubUserId;
  final String firstName;
  final String lastName;
  final String phone;
  final String email;
  final bool isActive;

  factory HubUserModel.fromJson(Map<String, dynamic> json) {
    return HubUserModel(
      hubUserId: json['hubUserId']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'hubUserId': hubUserId,
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'email': email,
      'isActive': isActive,
    };
  }
}
