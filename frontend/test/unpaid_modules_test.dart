import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/sample_jobs.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/models/job_listing.dart';
import 'package:frontend/models/user_profile.dart';

void main() {
  group('Unpaid / Client-Side Modules', () {
    test('Profile completeness & chronological education & experience years', () {
      const emptyProfile = UserProfile(
        id: '1',
        fullName: 'Asha Rao',
        email: 'asha@example.com',
      );
      final emptyReport = emptyProfile.computeCompleteness();
      expect(emptyReport.percentage, lessThan(30));
      expect(emptyReport.incompletePrompts, isNotEmpty);

      final richProfile = emptyProfile.copyWith(
        headline: 'Flutter Developer',
        summary: '3 years building mobile apps',
        location: 'Bengaluru',
        phone: '+91-9999999999',
        detailedSkills: const [
          SkillEntry(name: 'Flutter', category: 'Technical', proficiency: 'Expert', isPrimary: true),
          SkillEntry(name: 'Dart', category: 'Technical', proficiency: 'Expert'),
          SkillEntry(name: 'Riverpod', category: 'Technical', proficiency: 'Advanced'),
          SkillEntry(name: 'REST', category: 'Domain', proficiency: 'Advanced'),
          SkillEntry(name: 'Communication', category: 'Soft', proficiency: 'Advanced'),
        ],
        education: const [
          EducationItem(degree: 'B.Tech', institution: 'VTU', period: '2016 - 2020', graduationYear: 2020, grade: '8.7'),
          EducationItem(degree: 'M.Tech', institution: 'IIIT', period: '2020 - 2022', graduationYear: 2022, grade: '9.1'),
        ],
        experiences: const [
          ExperienceItem(title: 'SWE', company: 'NovaTech', period: '2022 - 2025', yearsOfExperience: 3.0),
        ],
        jobPreferences: const JobPreferences(
          targetRoles: ['Flutter Engineer'],
          preferredLocations: ['Bengaluru'],
          workModes: ['Hybrid'],
          minCompensationLpa: 12,
          maxCompensationLpa: 18,
          noticePeriod: '30 Days',
        ),
      );

      final fullReport = richProfile.computeCompleteness();
      expect(fullReport.percentage, 100);
      expect(fullReport.incompletePrompts, isEmpty);
      expect(richProfile.sortedEducation.first.degree, 'M.Tech');
      expect(richProfile.totalExperienceYears, 3.0);
    });

    test('StorageService local cache, saved jobs, and clearLocalCache', () async {
      final storage = StorageService();
      await storage.setJsonList(
        StorageService.localSavedJobsKey,
        [SampleJobs.listings.first.copyWith(isSaved: true).toJson()],
      );
      final loaded = storage
          .getJsonList(StorageService.localSavedJobsKey)
          .map(JobListing.fromJson)
          .toList();
      expect(loaded.length, 1);
      expect(loaded.first.isSaved, isTrue);
      expect(loaded.first.companyIndustry, isNotEmpty);

      await storage.clearLocalCache();
      expect(storage.getJsonList(StorageService.localSavedJobsKey), isEmpty);
    });
  });
}
