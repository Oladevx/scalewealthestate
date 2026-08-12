class ExamQuestion {
  final String id;
  final String questionText;
  final List<String> options;
  final int correctOptionIndex;
  final String explanation;

  const ExamQuestion({
    required this.id,
    required this.questionText,
    required this.options,
    required this.correctOptionIndex,
    required this.explanation,
  });
}

class LearningModule {
  final String id;
  final String title;
  final String category;
  final String description;
  final int durationMinutes;
  final int xpReward;
  final List<String> keyTakeaways;
  final List<ExamQuestion> questions;

  const LearningModule({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.durationMinutes,
    required this.xpReward,
    required this.keyTakeaways,
    required this.questions,
  });
}
