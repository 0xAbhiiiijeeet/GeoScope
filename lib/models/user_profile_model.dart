class UserProfileModel {
  final String id;
  final String email;
  final String? fullName;
  final String? avatarUrl;
  final String? defaultBusinessType;
  final int searchRadius;
  final bool autoCache;
  final String themeMode; // 'light', 'dark', 'system'
  final DateTime createdAt;
  final DateTime updatedAt;
  UserProfileModel({
    required this.id,
    required this.email,
    this.fullName,
    this.avatarUrl,
    this.defaultBusinessType,
    this.searchRadius = 2000,
    this.autoCache = true,
    this.themeMode = 'dark',
    required this.createdAt,
    required this.updatedAt,
  });
  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id'] as String,
      email: json['email'] as String,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      defaultBusinessType: json['default_business_type'] as String?,
      searchRadius: json['search_radius'] as int? ?? 2000,
      autoCache: json['auto_cache'] as bool? ?? true,
      themeMode: json['theme_mode'] as String? ?? 'dark',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'avatar_url': avatarUrl,
      'default_business_type': defaultBusinessType,
      'search_radius': searchRadius,
      'auto_cache': autoCache,
      'theme_mode': themeMode,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
  UserProfileModel copyWith({
    String? id,
    String? email,
    String? fullName,
    String? avatarUrl,
    String? defaultBusinessType,
    int? searchRadius,
    bool? autoCache,
    String? themeMode,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      defaultBusinessType: defaultBusinessType ?? this.defaultBusinessType,
      searchRadius: searchRadius ?? this.searchRadius,
      autoCache: autoCache ?? this.autoCache,
      themeMode: themeMode ?? this.themeMode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
  String get displayName => fullName ?? email.split('@').first;
  String get initials {
    if (fullName != null && fullName!.isNotEmpty) {
      final parts = fullName!.split(' ');
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return fullName![0].toUpperCase();
    }
    return email[0].toUpperCase();
  }
  @override
  String toString() {
    return 'UserProfileModel(id: $id, email: $email, fullName: $fullName)';
  }
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfileModel &&
        other.id == id &&
        other.email == email &&
        other.fullName == fullName &&
        other.avatarUrl == avatarUrl &&
        other.defaultBusinessType == defaultBusinessType &&
        other.searchRadius == searchRadius &&
        other.autoCache == autoCache &&
        other.themeMode == themeMode;
  }
  @override
  int get hashCode {
    return id.hashCode ^
        email.hashCode ^
        fullName.hashCode ^
        avatarUrl.hashCode ^
        defaultBusinessType.hashCode ^
        searchRadius.hashCode ^
        autoCache.hashCode ^
        themeMode.hashCode;
  }
}