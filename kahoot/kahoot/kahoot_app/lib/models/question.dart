class Question {
  final String id;
  final String text;
  final List<String> options;
  final int correctIndex;
  final int timeLimitSeconds;

  Question({
    required this.id,
    required this.text,
    required this.options,
    required this.correctIndex,
    this.timeLimitSeconds = 20,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'options': options,
      'correctIndex': correctIndex,
      'timeLimitSeconds': timeLimitSeconds,
    };
  }

  factory Question.fromMap(Map<dynamic, dynamic> map) {
    return Question(
      id: map['id'] ?? '',
      text: map['text'] ?? '',
      options: List<String>.from(map['options'] ?? []),
      correctIndex: map['correctIndex'] ?? 0,
      timeLimitSeconds: map['timeLimitSeconds'] ?? 20,
    );
  }
}
