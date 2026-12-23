/// Endorsement record submitted for a candidate.
class Endorsement {
  const Endorsement({
    required this.id,
    required this.candidateId,
    required this.candidateName,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.skill,
    this.relationship,
    required this.comment,
    this.createdAt,
  });

  final String id;
  final String candidateId;
  final String candidateName;
  final String authorId;
  final String authorName;
  final String authorRole;
  final String skill;
  final String? relationship;
  final String comment;
  final DateTime? createdAt;

  factory Endorsement.fromJson(Map<String, dynamic> json) => Endorsement(
    id: json['id']?.toString() ?? '',
    candidateId: json['candidateId']?.toString() ?? '',
    candidateName: json['candidateName']?.toString() ?? '',
    authorId: json['authorId']?.toString() ?? '',
    authorName: json['authorName']?.toString() ?? '',
    authorRole: json['authorRole']?.toString() ?? '',
    skill: json['skill']?.toString() ?? '',
    relationship: json['relationship']?.toString(),
    comment: json['comment']?.toString() ?? '',
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
  );
}
