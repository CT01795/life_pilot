/// Display-only snapshot of the decision made by the game's scoring rules.
typedef GameAnswerFeedback = ({
  bool correct,
  String selectedAnswer,
  String? referenceAnswer,
  String? explanation,
});
