/// Recruiter/admin profile details returned by the backend.
class RecruiterProfile {
  const RecruiterProfile({
    required this.id,
    required this.fullName,
    this.email,
    required this.role,
    this.companyName,
    this.title,
    this.department,
    this.location,
    this.website,
    this.phone,
    this.bio,
    this.jobsPosted = 0,
    this.updatedAt,
  });

  final String id;
  final String fullName;
  final String? email;
  final String role;
  final String? companyName;
  final String? title;
  final String? department;
  final String? location;
  final String? website;
  final String? phone;
  final String? bio;
  final int jobsPosted;
  final DateTime? updatedAt;

  factory RecruiterProfile.fromJson(Map<String, dynamic> json) =>
      RecruiterProfile(
        id: json['id']?.toString() ?? '',
        fullName: json['fullName']?.toString() ?? '',
        email: json['email']?.toString(),
        role: json['role']?.toString() ?? 'ADMIN',
        companyName: json['companyName']?.toString(),
        title: json['title']?.toString(),
        department: json['department']?.toString(),
        location: json['location']?.toString(),
        website: json['website']?.toString(),
        phone: json['phone']?.toString(),
        bio: json['bio']?.toString(),
        jobsPosted: (json['jobsPosted'] as num?)?.toInt() ?? 0,
        updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      );

  Map<String, dynamic> toUpdateJson() => {
    'fullName': fullName,
    'companyName': companyName,
    'title': title,
    'department': department,
    'location': location,
    'website': website,
    'phone': phone,
    'bio': bio,
  };
}
