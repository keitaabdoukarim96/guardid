class PasswordEntry {
  final String id;
  final String site;
  final String username;
  final String password;
  final DateTime createdAt;
  final String? category;
  final String? platform; // Nouvelle propriété pour identifier la plateforme

  PasswordEntry({
    required this.id,
    required this.site,
    required this.username,
    required this.password,
    required this.createdAt,
    this.category,
    this.platform, // Ajout du paramètre platform
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'site': site,
    'username': username,
    'password': password,
    'createdAt': createdAt.toIso8601String(),
    'category': category,
    'platform': platform, // Ajout de platform dans la sérialisation
  };

  factory PasswordEntry.fromJson(Map<String, dynamic> json) => PasswordEntry(
    id: json['id'],
    site: json['site'],
    username: json['username'],
    password: json['password'],
    createdAt: DateTime.parse(json['createdAt']),
    category: json['category'],
    platform: json['platform'], // Ajout de platform dans la désérialisation
  );
}
