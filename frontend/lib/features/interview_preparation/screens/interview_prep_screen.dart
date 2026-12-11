import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/section_header.dart';
import '../widgets/career_guidance_tab.dart';
import '../widgets/mock_interview_tab.dart';
import '../widgets/questions_tab.dart';
import '../widgets/resume_builder_tab.dart';

/// Module 6: Interview Preparation hub with Question Bank, Mock Interview, Resume Builder, and Career Guidance.
class InterviewPrepScreen extends StatefulWidget {
  const InterviewPrepScreen({super.key});

  @override
  State<InterviewPrepScreen> createState() => _InterviewPrepScreenState();
}

class _InterviewPrepScreenState extends State<InterviewPrepScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String? _selectedMockPrompt;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openMockWithPrompt(String prompt) {
    setState(() => _selectedMockPrompt = prompt);
    _tabController.animateTo(1);
  }

  @override
  Widget build(BuildContext context) {
    final padding = Responsive.pagePadding(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          color: AppColors.white,
          padding: EdgeInsets.fromLTRB(padding.left, 18, padding.right, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: 'Interview Preparation',
                subtitle:
                    'Explore Top, Technical, HR & Role-Based questions, run mock interviews, build resumes, and read career guides.',
              ),
              const SizedBox(height: 12),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: const [
                  Tab(text: 'Interview Questions'),
                  Tab(text: 'Mock Interview'),
                  Tab(text: 'Resume Builder'),
                  Tab(text: 'Career Guidance'),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              QuestionsTab(
                padding: padding,
                onPracticeQuestion: _openMockWithPrompt,
              ),
              MockInterviewTab(
                padding: padding,
                initialPrompt: _selectedMockPrompt,
              ),
              ResumeBuilderTab(padding: padding),
              CareerGuidanceTab(padding: padding),
            ],
          ),
        ),
      ],
    );
  }
}
