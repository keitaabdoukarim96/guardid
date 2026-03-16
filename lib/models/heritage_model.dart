// GuardID — Modèle Héritage Digital
// Auteur : KEITA Abdou Karim

class HeritageConfig {
  final String trustedPersonName;
  final String trustedPersonEmail;
  final int inactivityDays;
  final List<String> selectedAccountIds;
  final bool isEnabled;

  const HeritageConfig({
    required this.trustedPersonName,
    required this.trustedPersonEmail,
    required this.inactivityDays,
    required this.selectedAccountIds,
    required this.isEnabled,
  });

  Map<String, dynamic> toJson() => {
        'trustedPersonName': trustedPersonName,
        'trustedPersonEmail': trustedPersonEmail,
        'inactivityDays': inactivityDays,
        'selectedAccountIds': selectedAccountIds,
        'isEnabled': isEnabled,
      };

  factory HeritageConfig.fromJson(Map<String, dynamic> json) => HeritageConfig(
        trustedPersonName: json['trustedPersonName'] as String? ?? '',
        trustedPersonEmail: json['trustedPersonEmail'] as String? ?? '',
        inactivityDays: json['inactivityDays'] as int? ?? 30,
        selectedAccountIds:
            List<String>.from(json['selectedAccountIds'] as List? ?? []),
        isEnabled: json['isEnabled'] as bool? ?? false,
      );

  HeritageConfig copyWith({
    String? trustedPersonName,
    String? trustedPersonEmail,
    int? inactivityDays,
    List<String>? selectedAccountIds,
    bool? isEnabled,
  }) {
    return HeritageConfig(
      trustedPersonName: trustedPersonName ?? this.trustedPersonName,
      trustedPersonEmail: trustedPersonEmail ?? this.trustedPersonEmail,
      inactivityDays: inactivityDays ?? this.inactivityDays,
      selectedAccountIds: selectedAccountIds ?? this.selectedAccountIds,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}
