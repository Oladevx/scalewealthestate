import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scalewealthestate/core/constants/app_colors.dart';
import 'package:scalewealthestate/models/academy.dart';

class AcademyScreen extends StatefulWidget {
  const AcademyScreen({super.key});

  @override
  State<AcademyScreen> createState() => _AcademyScreenState();
}

class _AcademyScreenState extends State<AcademyScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  final List<LearningModule> _modules = const [
    LearningModule(
      id: 'm1',
      title: 'Exam 1: Real Estate Fundamentals & Nigerian Land Law',
      category: 'Legal & Regulatory',
      description: 'Comprehensive 50-question exam covering the Land Use Act, title documents (Certificate of Occupancy, Deed of Assignment), due diligence, FCT regulations, and foundational real estate knowledge.',
      durationMinutes: 30,
      xpReward: 200,
      keyTakeaways: [
        'Land Use Act 1978 & Governor Consent Rules',
        'Distinguishing C of O, Right of Occupancy, and Gazette Titles',
        'Conducting AGIS & Sub-Registry Title Searches in Abuja & Lagos',
      ],
      questions: [
        ExamQuestion(
          id: 'q1',
          questionText: 'Under the Land Use Act of 1978, all land in a Nigerian State is vested in whom?',
          options: [
            'The President of Nigeria',
            'The State Governor',
            'The Local Government Chairman',
            'The Traditional Rulers'
          ],
          correctOptionIndex: 1,
          explanation: 'Section 1 of the Land Use Act 1978 vests all land comprised in the territory of each State in the Governor of that State.',
        ),
        ExamQuestion(
          id: 'q2',
          questionText: 'What is the maximum statutory period granted for a Certificate of Occupancy (C of O)?',
          options: ['99 Years', '50 Years', '100 Years', 'Perpetual'],
          correctOptionIndex: 0,
          explanation: 'A statutory Certificate of Occupancy grants a leasehold interest for a maximum term of 99 years.',
        ),
        ExamQuestion(
          id: 'q3',
          questionText: 'Which document legally transfers property ownership from a seller to a buyer?',
          options: ['Letter of Allocation', 'Deed of Assignment', 'Purchase Receipt', 'Power of Attorney'],
          correctOptionIndex: 1,
          explanation: 'A Deed of Assignment is the formal legal instrument executing the transfer of title from an assignor to an assignee.',
        ),
      ],
    ),
    LearningModule(
      id: 'm2',
      title: 'Exam 2: Sales Mastery, Closing Techniques & Client Psychology',
      category: 'Sales & Marketing',
      description: 'Exam on the full real estate sales cycle — prospecting, objection handling, closing psychology, follow-up systems, and high-ticket negotiation.',
      durationMinutes: 45,
      xpReward: 250,
      keyTakeaways: [
        'Overcoming "The Price is Too High" Objection',
        'Leveraging Scarcity & Early-Bird Pre-Launch Pricing',
        'Structuring Flexible Payment Plan Agreements',
      ],
      questions: [
        ExamQuestion(
          id: 'q4',
          questionText: 'What is the most effective approach when a prospective buyer cites price objections?',
          options: [
            'Immediately discount the property price',
            'Reframe cost into daily/monthly ROI value & location appreciation',
            'Ignore the objection and push contract signing',
            'Tell the buyer to look for cheaper areas'
          ],
          correctOptionIndex: 1,
          explanation: 'Reframing price into capital appreciation and flexible installments demonstrates true long-term ROI.',
        ),
        ExamQuestion(
          id: 'q5',
          questionText: 'What is the primary objective of conducting a physical site inspection with a client?',
          options: [
            'Fill out inspection sheets',
            'Build trust, answer site inquiries, and secure commitment deposit',
            'Show off the developer team',
            'Spend time outdoors'
          ],
          correctOptionIndex: 1,
          explanation: 'Site inspections build emotional connection and validate due diligence, paving the way for deposit commitment.',
        ),
      ],
    ),
  ];

  void _startExam(LearningModule module) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ExamRunnerDialog(
        module: module,
        onComplete: () {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🎉 Congratulations! You passed ${module.title}!'),
              backgroundColor: AppColors.accent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Scale Academy', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.surface,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.accent,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.accent,
          tabs: const [
            Tab(icon: Icon(Icons.menu_book), text: 'Study Library'),
            Tab(icon: Icon(Icons.quiz), text: 'Exams & Certifications'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ── Study Tab ──
          ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: _modules.length,
            itemBuilder: (context, index) {
              final module = _modules[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              module.category,
                              style: theme.textTheme.labelSmall?.copyWith(color: AppColors.accent, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const Spacer(),
                          const Icon(Icons.bolt, color: Colors.amber, size: 18),
                          Text(' +${module.xpReward} XP', style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(module.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(module.description, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                      const SizedBox(height: 14),
                      Text('Key Learnings:', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      ...module.keyTakeaways.map((takeaway) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle, color: AppColors.accent, size: 16),
                                const SizedBox(width: 8),
                                Expanded(child: Text(takeaway, style: theme.textTheme.bodySmall)),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              );
            },
          ),

          // ── Exams Tab ──
          ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: _modules.length,
            itemBuilder: (context, index) {
              final module = _modules[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Passing Score: 80%', style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold, color: AppColors.accent)),
                          const Spacer(),
                          Text('${module.durationMinutes} mins', style: theme.textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(module.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text('${module.questions.length} Exam Questions', style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _startExam(module),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text('Take Certification Exam', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ExamRunnerDialog extends StatefulWidget {
  final LearningModule module;
  final VoidCallback onComplete;

  const _ExamRunnerDialog({required this.module, required this.onComplete});

  @override
  State<_ExamRunnerDialog> createState() => _ExamRunnerDialogState();
}

class _ExamRunnerDialogState extends State<_ExamRunnerDialog> {
  int _currentQuestionIndex = 0;
  final Map<int, int> _selectedAnswers = {};
  bool _submitted = false;
  int _score = 0;

  void _selectOption(int optionIndex) {
    if (_submitted) return;
    setState(() {
      _selectedAnswers[_currentQuestionIndex] = optionIndex;
    });
  }

  void _submitExam() {
    int scoreCount = 0;
    for (int i = 0; i < widget.module.questions.length; i++) {
      if (_selectedAnswers[i] == widget.module.questions[i].correctOptionIndex) {
        scoreCount++;
      }
    }
    setState(() {
      _score = scoreCount;
      _submitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final question = widget.module.questions[_currentQuestionIndex];
    final totalQuestions = widget.module.questions.length;
    final percentage = _submitted ? ((_score / totalQuestions) * 100).round() : 0;
    final passed = percentage >= 80;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: _submitted
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  passed ? Icons.stars_rounded : Icons.cancel_outlined,
                  color: passed ? Colors.amber : Colors.red,
                  size: 80,
                ),
                const SizedBox(height: 16),
                Text(
                  passed ? 'Exam Passed!' : 'Exam Needs Retake',
                  style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your Score: $percentage% ($_score / $totalQuestions Correct)',
                  style: theme.textTheme.titleMedium?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: widget.onComplete,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(200, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Done'),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Question ${_currentQuestionIndex + 1} of $totalQuestions', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: (_currentQuestionIndex + 1) / totalQuestions,
                  backgroundColor: Colors.grey.shade200,
                  color: AppColors.accent,
                ),
                const SizedBox(height: 24),
                Text(question.questionText, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                ...List.generate(question.options.length, (optIdx) {
                  final isSelected = _selectedAnswers[_currentQuestionIndex] == optIdx;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () => _selectOption(optIdx),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.accent.withValues(alpha: 0.1) : AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? AppColors.accent : AppColors.border,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                              color: isSelected ? AppColors.accent : AppColors.textTertiary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(question.options[optIdx], style: theme.textTheme.bodyMedium)),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_currentQuestionIndex > 0)
                      OutlinedButton(
                        onPressed: () => setState(() => _currentQuestionIndex--),
                        child: const Text('Previous'),
                      )
                    else
                      const SizedBox.shrink(),
                    if (_currentQuestionIndex < totalQuestions - 1)
                      ElevatedButton(
                        onPressed: () => setState(() => _currentQuestionIndex++),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, foregroundColor: Colors.white),
                        child: const Text('Next Question'),
                      )
                    else
                      ElevatedButton(
                        onPressed: _submitExam,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                        child: const Text('Submit Exam'),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}
