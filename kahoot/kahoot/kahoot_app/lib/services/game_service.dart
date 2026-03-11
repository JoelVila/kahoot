import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/question.dart';
import '../models/player.dart';

class GameService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  // Generate a random 6-digit game code
  String generateGameCode() {
    final random = Random();
    return (100000 + random.nextInt(900000)).toString();
  }

  // ==================== SERVER FUNCTIONS ====================

  /// Create a new game session in Firebase
  Future<String> createGameSession() async {
    final gameCode = generateGameCode();
    final ref = _database.ref('games/$gameCode');

    await ref.set({
      'code': gameCode,
      'status': 'waiting', // waiting, playing, question, results, finished
      'currentQuestionIndex': -1,
      'createdAt': ServerValue.timestamp,
      'players': {},
      'questions': {},
    });

    return gameCode;
  }

  /// Listen to players joining the game
  Stream<DatabaseEvent> listenToPlayers(String gameCode) {
    return _database.ref('games/$gameCode/players').onValue;
  }

  /// Listen to game status changes
  Stream<DatabaseEvent> listenToGameStatus(String gameCode) {
    return _database.ref('games/$gameCode').onValue;
  }

  /// Start the quiz - change status to playing
  Future<void> startGame(String gameCode) async {
    await _database.ref('games/$gameCode').update({
      'status': 'playing',
      'currentQuestionIndex': 0,
    });
    // Reset all player answers
    await _resetPlayerAnswers(gameCode);
  }

  /// Move to next question
  Future<void> nextQuestion(String gameCode, int index) async {
    await _database.ref('games/$gameCode').update({
      'status': 'question',
      'currentQuestionIndex': index,
    });
    await _resetPlayerAnswers(gameCode);
  }

  /// Show results for current question
  Future<void> showResults(String gameCode) async {
    await _database.ref('games/$gameCode').update({'status': 'results'});
  }

  /// End the game
  Future<void> endGame(String gameCode) async {
    await _database.ref('games/$gameCode').update({'status': 'finished'});
  }

  /// Add questions to the game
  Future<void> addQuestionsToGame(
    String gameCode,
    List<Question> questions,
  ) async {
    final questionsMap = <String, dynamic>{};
    for (int i = 0; i < questions.length; i++) {
      questionsMap[i.toString()] = questions[i].toMap();
    }
    await _database.ref('games/$gameCode/questions').set(questionsMap);
  }

  /// Reset all player answers for a new question
  Future<void> _resetPlayerAnswers(String gameCode) async {
    final snapshot = await _database.ref('games/$gameCode/players').get();
    if (snapshot.exists) {
      final players = snapshot.value as Map<dynamic, dynamic>;
      for (final playerName in players.keys) {
        await _database.ref('games/$gameCode/players/$playerName').update({
          'hasAnswered': false,
          'lastAnswer': null,
        });
      }
    }
  }

  // ==================== CLIENT FUNCTIONS ====================

  /// Join a game with a player name
  Future<bool> joinGame(String gameCode, String playerName) async {
    final ref = _database.ref('games/$gameCode');
    final snapshot = await ref.get();

    if (!snapshot.exists) return false;

    final gameData = snapshot.value as Map<dynamic, dynamic>;
    if (gameData['status'] != 'waiting') return false;

    await _database
        .ref('games/$gameCode/players/$playerName')
        .set(Player(name: playerName).toMap());
    return true;
  }

  /// Submit an answer
  Future<void> submitAnswer(
    String gameCode,
    String playerName,
    int answerIndex,
    int questionIndex,
    int timeRemaining,
  ) async {
    // Get the correct answer
    final questionSnapshot = await _database
        .ref('games/$gameCode/questions/$questionIndex')
        .get();
    if (!questionSnapshot.exists) return;

    final questionData = questionSnapshot.value as Map<dynamic, dynamic>;
    final correctIndex = questionData['correctIndex'] as int;

    int points = 0;
    if (answerIndex == correctIndex) {
      // More points for faster answers
      points = 100 + (timeRemaining * 5);
    }

    // Get current score
    final playerSnapshot = await _database
        .ref('games/$gameCode/players/$playerName')
        .get();
    int currentScore = 0;
    if (playerSnapshot.exists) {
      final playerData = playerSnapshot.value as Map<dynamic, dynamic>;
      currentScore = playerData['score'] ?? 0;
    }

    await _database.ref('games/$gameCode/players/$playerName').update({
      'hasAnswered': true,
      'lastAnswer': answerIndex,
      'score': currentScore + points,
    });
  }

  /// Listen to game updates (for client)
  Stream<DatabaseEvent> listenToGame(String gameCode) {
    return _database.ref('games/$gameCode').onValue;
  }

  // ==================== QUESTION CREATOR FUNCTIONS ====================

  /// Helper to parse questions from Firebase data (handles both List and Map)
  List<Question> _parseQuestionsData(dynamic questionsRaw) {
    final questions = <Question>[];
    if (questionsRaw == null) return questions;

    if (questionsRaw is List) {
      // Firebase converted sequential keys ("0","1","2") into an array
      debugPrint(
        '[GAME-SERVICE] Questions data is a List (${questionsRaw.length} items)',
      );
      for (final item in questionsRaw) {
        if (item != null && item is Map) {
          questions.add(Question.fromMap(item));
        }
      }
    } else if (questionsRaw is Map) {
      // Normal map format
      debugPrint(
        '[GAME-SERVICE] Questions data is a Map (${questionsRaw.length} items)',
      );
      questionsRaw.forEach((key, value) {
        if (value != null && value is Map) {
          questions.add(Question.fromMap(value));
        }
      });
    } else {
      debugPrint(
        '[GAME-SERVICE] WARNING: Questions data is unexpected type: ${questionsRaw.runtimeType}',
      );
    }

    return questions;
  }

  /// Save a question set
  Future<void> saveQuestionSet(String name, List<Question> questions) async {
    debugPrint(
      '[GAME-SERVICE] saveQuestionSet: name="$name", questions=${questions.length}',
    );
    final ref = _database.ref('questionSets/$name');
    // Use question IDs as keys instead of sequential integers
    // to prevent Firebase from converting the Map into an Array
    final questionsMap = <String, dynamic>{};
    for (int i = 0; i < questions.length; i++) {
      questionsMap['q_$i'] = questions[i].toMap();
    }
    final data = {
      'name': name,
      'questions': questionsMap,
      'createdAt': ServerValue.timestamp,
    };
    debugPrint(
      '[GAME-SERVICE] Escribiendo en Firebase: questionSets/$name -> $data',
    );
    await ref.set(data);
    debugPrint('[GAME-SERVICE] ¡Escritura exitosa en Firebase!');
  }

  /// Get all question sets
  Future<List<Map<String, dynamic>>> getQuestionSets() async {
    debugPrint('[GAME-SERVICE] getQuestionSets: Leyendo de Firebase...');
    try {
      final snapshot = await _database.ref('questionSets').get();
      if (!snapshot.exists) {
        debugPrint(
          '[GAME-SERVICE] getQuestionSets: No hay cuestionarios en Firebase',
        );
        return [];
      }

      final rawValue = snapshot.value;
      debugPrint(
        '[GAME-SERVICE] getQuestionSets: Tipo de dato recibido: ${rawValue.runtimeType}',
      );

      if (rawValue is! Map) {
        debugPrint(
          '[GAME-SERVICE] getQuestionSets: Dato inesperado, no es Map',
        );
        return [];
      }

      final data = rawValue as Map<dynamic, dynamic>;
      debugPrint(
        '[GAME-SERVICE] getQuestionSets: Encontrados ${data.length} cuestionarios',
      );
      final sets = <Map<String, dynamic>>[];

      data.forEach((key, value) {
        debugPrint('[GAME-SERVICE] getQuestionSets: Procesando set "$key"');
        try {
          if (value is! Map) {
            debugPrint(
              '[GAME-SERVICE] WARNING: Set "$key" no es un Map, es ${value.runtimeType}',
            );
            return;
          }
          final setData = value as Map<dynamic, dynamic>;
          final questions = _parseQuestionsData(setData['questions']);
          debugPrint(
            '[GAME-SERVICE] getQuestionSets: Set "$key" tiene ${questions.length} preguntas',
          );
          sets.add({'name': key, 'questions': questions});
        } catch (e) {
          debugPrint('[GAME-SERVICE] ERROR procesando set "$key": $e');
        }
      });

      debugPrint(
        '[GAME-SERVICE] getQuestionSets: Devolviendo ${sets.length} cuestionarios',
      );
      return sets;
    } catch (e, stackTrace) {
      debugPrint('[GAME-SERVICE] ERROR en getQuestionSets: $e');
      debugPrint('[GAME-SERVICE] StackTrace: $stackTrace');
      return [];
    }
  }

  /// Load questions from a set
  Future<List<Question>> loadQuestionSet(String name) async {
    final snapshot = await _database.ref('questionSets/$name/questions').get();
    if (!snapshot.exists) return [];

    return _parseQuestionsData(snapshot.value);
  }

  /// Delete game session
  Future<void> deleteGame(String gameCode) async {
    await _database.ref('games/$gameCode').remove();
  }
}
