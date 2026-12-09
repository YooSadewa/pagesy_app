class AccountModel {
  final String id;
  final String name;
  final String username;
  final String email;
  final String? readingGoal;
  final String? bio;
  final String? avatarPath;

  const AccountModel({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    this.readingGoal,
    this.bio,
    this.avatarPath,
  });

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    return AccountModel(
      id: json['id'].toString(),
      name: (json['name'] ?? '') as String,
      username: (json['username'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      readingGoal: json['readingGoal'] as String?,
      bio: json['bio'] as String?,
      avatarPath: json['avatarPath'] as String?,
    );
  }
}

class AccountValidationException implements Exception {
  final String message;
  final Map<String, List<String>> fieldErrors;

  const AccountValidationException(this.message, {this.fieldErrors = const {}});

  String? firstErrorFor(String field) {
    final errors = fieldErrors[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  @override
  String toString() => message;
}
