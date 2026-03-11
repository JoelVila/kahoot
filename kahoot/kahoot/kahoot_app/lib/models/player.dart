class Player {
  final String name;
  int score;
  int? lastAnswer;
  bool hasAnswered;

  Player({
    required this.name,
    this.score = 0,
    this.lastAnswer,
    this.hasAnswered = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'score': score,
      'lastAnswer': lastAnswer,
      'hasAnswered': hasAnswered,
    };
  }

  factory Player.fromMap(Map<dynamic, dynamic> map) {
    return Player(
      name: map['name'] ?? '',
      score: map['score'] ?? 0,
      lastAnswer: map['lastAnswer'],
      hasAnswered: map['hasAnswered'] ?? false,
    );
  }
}
