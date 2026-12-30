/// Server-persisted privacy and notification preferences.
class UserPreferences {
  const UserPreferences({
    this.profilePublic = true,
    this.showEmail = false,
    this.allowEndorsements = true,
    this.emailAlerts = true,
    this.jobMatchAlerts = true,
    this.weeklyDigest = false,
    this.updatedAt,
  });

  final bool profilePublic;
  final bool showEmail;
  final bool allowEndorsements;
  final bool emailAlerts;
  final bool jobMatchAlerts;
  final bool weeklyDigest;
  final DateTime? updatedAt;

  UserPreferences copyWith({
    bool? profilePublic,
    bool? showEmail,
    bool? allowEndorsements,
    bool? emailAlerts,
    bool? jobMatchAlerts,
    bool? weeklyDigest,
  }) => UserPreferences(
    profilePublic: profilePublic ?? this.profilePublic,
    showEmail: showEmail ?? this.showEmail,
    allowEndorsements: allowEndorsements ?? this.allowEndorsements,
    emailAlerts: emailAlerts ?? this.emailAlerts,
    jobMatchAlerts: jobMatchAlerts ?? this.jobMatchAlerts,
    weeklyDigest: weeklyDigest ?? this.weeklyDigest,
    updatedAt: updatedAt,
  );

  factory UserPreferences.fromJson(Map<String, dynamic> json) =>
      UserPreferences(
        profilePublic: json['profilePublic'] as bool? ?? true,
        showEmail: json['showEmail'] as bool? ?? false,
        allowEndorsements: json['allowEndorsements'] as bool? ?? true,
        emailAlerts: json['emailAlerts'] as bool? ?? true,
        jobMatchAlerts: json['jobMatchAlerts'] as bool? ?? true,
        weeklyDigest: json['weeklyDigest'] as bool? ?? false,
        updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      );

  Map<String, dynamic> toJson() => {
    'profilePublic': profilePublic,
    'showEmail': showEmail,
    'allowEndorsements': allowEndorsements,
    'emailAlerts': emailAlerts,
    'jobMatchAlerts': jobMatchAlerts,
    'weeklyDigest': weeklyDigest,
  };
}
