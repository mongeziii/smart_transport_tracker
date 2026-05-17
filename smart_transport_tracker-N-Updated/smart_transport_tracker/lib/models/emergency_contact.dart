/// Emergency contact for SOS (personal trusted contact or SA service line).
class EmergencyContact {
  const EmergencyContact({
    required this.name,
    required this.phone,
    required this.type,
    required this.icon,
    this.displayPhone,
  });

  final String name;
  /// Digits for `tel:` / SMS (no spaces).
  final String phone;
  /// `'personal'` or `'service'`.
  final String type;
  /// Semantic key for UI icon mapping (e.g. `police`, `ambulance`).
  final String icon;
  /// Optional formatted label for UI (e.g. `082 911 9`).
  final String? displayPhone;

  String get dialPhone => phone.replaceAll(RegExp(r'\s'), '');
}
