enum SocialOptionFeedback { neutral, correct, incorrect }

class ModelGameSocial {
  final String id;
  final String scene;
  final List<String> options;
  final List<int> scores;
  final String correctAnswer;

  ModelGameSocial({
    required this.id,
    required this.scene,
    required List<String> options,
    required List<int> scores,
    required this.correctAnswer,
    List<String?> optionExplanations = const [],
  }) : options = List.unmodifiable(options),
       scores = List.unmodifiable(scores) {
    final index = <String, int>{};
    final explanations = <String, String?>{};
    for (var i = 0; i < options.length; i++) {
      index.putIfAbsent(options[i], () => i < scores.length ? scores[i] : -1);
      explanations.putIfAbsent(
        options[i],
        () => i < optionExplanations.length ? optionExplanations[i] : null,
      );
    }
    _scoresByOption = Map.unmodifiable(index);
    _explanationsByOption = Map.unmodifiable(explanations);
  }

  late final Map<String, int> _scoresByOption;
  late final Map<String, String?> _explanationsByOption;

  int scoreFor(String option) => _scoresByOption[option] ?? -1;
  String? explanationFor(String option) => _explanationsByOption[option];
}
