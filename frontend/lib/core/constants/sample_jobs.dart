import '../../models/job_listing.dart';

/// Static sample job listings used in Guest / Offline mode for client-side
/// search, filtering, bookmarking, and company overview previews.
class SampleJobs {
  SampleJobs._();

  static final List<JobListing> listings = [
    JobListing(
      id: 'sample-1',
      title: 'Flutter Mobile Engineer',
      companyName: 'NovaTech Systems',
      location: 'Bengaluru, India',
      jobType: 'Full-Time',
      workMode: 'Hybrid',
      experienceLevel: 'Mid-Level (2-4 yrs)',
      salaryRange: '12 - 18 LPA',
      salaryMin: 12,
      salaryMax: 18,
      matchPercentage: 86,
      postedAt: DateTime(2026, 12, 20),
      description:
          'Build cross-platform mobile and desktop experiences in Flutter with Riverpod, REST APIs, and offline-first local storage.',
      requiredSkills: ['Flutter', 'Dart', 'Riverpod', 'REST APIs', 'Git'],
      matchedSkills: ['Flutter', 'Dart'],
      missingSkills: ['Riverpod'],
      companyIndustry: 'Enterprise SaaS & Cloud Tools',
      companyHeadquarters: 'Bengaluru, Karnataka',
      companySummary:
          'NovaTech Systems builds developer productivity and workflow automation software for distributed engineering teams.',
      eligibility: 'B.E./B.Tech in CS/IT or equivalent, 2+ years Flutter experience.',
    ),
    JobListing(
      id: 'sample-2',
      title: 'Java Spring Boot Backend Developer',
      companyName: 'NovaTech Systems',
      location: 'Hyderabad, India',
      jobType: 'Full-Time',
      workMode: 'Remote',
      experienceLevel: 'Senior (4+ yrs)',
      salaryRange: '18 - 26 LPA',
      salaryMin: 18,
      salaryMax: 26,
      matchPercentage: 78,
      postedAt: DateTime(2026, 12, 18),
      description:
          'Design scalable microservices with Spring Boot 3, PostgreSQL, Spring Security, and JWT authentication.',
      requiredSkills: ['Java', 'Spring Boot', 'PostgreSQL', 'JWT', 'Docker'],
      matchedSkills: ['Java', 'Spring Boot'],
      missingSkills: ['Docker'],
      companyIndustry: 'Enterprise SaaS & Cloud Tools',
      companyHeadquarters: 'Bengaluru, Karnataka',
      companySummary:
          'NovaTech Systems builds developer productivity and workflow automation software for distributed engineering teams.',
      eligibility: '4+ years Java/Spring Boot, strong SQL and REST API design.',
    ),
    JobListing(
      id: 'sample-3',
      title: 'Junior Data & AI Analyst',
      companyName: 'PulseMetrics AI',
      location: 'Pune, India',
      jobType: 'Full-Time',
      workMode: 'Onsite',
      experienceLevel: 'Entry-Level (0-2 yrs)',
      salaryRange: '6 - 10 LPA',
      salaryMin: 6,
      salaryMax: 10,
      matchPercentage: 72,
      postedAt: DateTime(2026, 12, 22),
      description:
          'Analyze recruitment and talent pipelines using Python, SQL, and NLP/TF-IDF scoring models.',
      requiredSkills: ['Python', 'SQL', 'NLP', 'Data Analysis'],
      matchedSkills: ['Python'],
      missingSkills: ['NLP'],
      companyIndustry: 'HR Tech & Applied AI',
      companyHeadquarters: 'Pune, Maharashtra',
      companySummary:
          'PulseMetrics AI delivers predictive workforce analytics and automated screening tools.',
      eligibility: 'Fresh graduates or up to 2 years experience in Data/Analytics.',
    ),
  ];
}
