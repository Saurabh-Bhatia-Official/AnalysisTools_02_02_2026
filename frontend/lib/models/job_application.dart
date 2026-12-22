import 'job_listing.dart';

/// An application and the job/resume data associated with it.
class JobApplication {
  const JobApplication({
    required this.id,
    required this.status,
    required this.job,
    this.resumeId,
    this.appliedAt,
  });

  final String id;
  final String status;
  final String? resumeId;
  final DateTime? appliedAt;
  final JobListing job;

  factory JobApplication.fromJson(Map<String, dynamic> json) {
    final job = json['job'];
    if (job is! Map<String, dynamic>) {
      throw const FormatException('Application response is missing its job.');
    }

    return JobApplication(
      id: json['id']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      resumeId: json['resumeId']?.toString(),
      appliedAt: json['appliedAt'] == null
          ? null
          : DateTime.tryParse(json['appliedAt'].toString()),
      job: JobListing.fromJson(job),
    );
  }

  JobApplication copyWith({String? status}) {
    return JobApplication(
      id: id,
      status: status ?? this.status,
      job: job,
      resumeId: resumeId,
      appliedAt: appliedAt,
    );
  }
}
