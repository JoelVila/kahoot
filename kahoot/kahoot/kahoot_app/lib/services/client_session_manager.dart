import 'dart:async';
import 'package:flutter/foundation.dart';
import 'game_service.dart';
import '../models/question.dart';

/// Singleton that keeps the client game session alive
/// even when the ClientScreen widget is disposed.
class ClientSessionManager extends ChangeNotifier {
  ClientSessionManager._();
  static final ClientSessionManager instance = ClientSessionManager._();

  final GameService _gameService = GameService();

  // Session state
  String _status =
      'join'; // join, waiting, question, answered, results, finished
  String? _gameCode;
  String? _playerName;
  int _currentQuestionIndex = -1;
  Question? _currentQuestion;
  int? _selectedAnswer;
  int _score = 0;
  int _timeRemaining = 20;
  List<Map<String, dynamic>> _rankings = [];

  // Firebase subscription
  StreamSubscription? _gameSubscription;

  // Getters
  String get status => _status;
  String? get gameCode => _gameCode;
  String? get playerName => _playerName;
  int get currentQuestionIndex => _currentQuestionIndex;
  Question? get currentQuestion => _currentQuestion;
  int? get selectedAnswer => _selectedAnswer;
  int get score => _score;
  int get timeRemaining => _timeRemaining;
  List<Map<String, dynamic>> get rankings => List.unmodifiable(_rankings);
  bool get hasActiveSession =>
      _gameCode != null && _status != 'join' && _status != 'finished';

  // Timer
  Timer? _timer;

  // ==================== SESSION LIFECYCLE ====================

  Future<bool> joinGame(String code, String name) async {
    final success = await _gameService.joinGame(code, name);
    if (success) {
      _gameCode = code;
      _playerName = name;
      _status = 'waiting';
      _listenToGame();
      notifyListeners();
    }
    return success;
  }

  void _listenToGame() {
    _gameSubscription?.cancel();
    _gameSubscription = _gameService.listenToGame(_gameCode!).listen((event) {
      try {
        if (!event.snapshot.exists) {
          debugPrint('[CLIENT-MGR] Snapshot no existe para $_gameCode');
          return;
        }
        final data = event.snapshot.value as Map<dynamic, dynamic>;
        final gameStatus = data['status'] as String? ?? 'waiting';
        final questionIndex =
            (data['currentQuestionIndex'] as num?)?.toInt() ?? -1;

        debugPrint(
          '[CLIENT-MGR] Evento: status=$gameStatus, index=$questionIndex',
        );

        // Get player score
        if (data['players'] != null && _playerName != null) {
          final playersData = data['players'] as Map<dynamic, dynamic>;
          if (playersData[_playerName] != null) {
            final playerData =
                playersData[_playerName] as Map<dynamic, dynamic>;
            _score = (playerData['score'] as num?)?.toInt() ?? 0;
          }

          // Build rankings
          _rankings = [];
          playersData.forEach((key, value) {
            final pData = value as Map<dynamic, dynamic>;
            _rankings.add({
              'name': key,
              'score': (pData['score'] as num?)?.toInt() ?? 0,
            });
          });
          _rankings.sort(
            (a, b) => (b['score'] as int).compareTo(a['score'] as int),
          );
        }

        if (gameStatus == 'question' || gameStatus == 'playing') {
          if (questionIndex != _currentQuestionIndex && questionIndex >= 0) {
            debugPrint('[CLIENT-MGR] Cambiando a pregunta $questionIndex');
            _currentQuestionIndex = questionIndex;
            _selectedAnswer = null;

            final questionsData = data['questions'];
            if (questionsData != null) {
              dynamic qData;
              if (questionsData is List) {
                if (questionIndex < questionsData.length) {
                  qData = questionsData[questionIndex];
                }
              } else if (questionsData is Map) {
                qData = questionsData[questionIndex.toString()];
              }

              if (qData != null) {
                _currentQuestion = Question.fromMap(
                  qData as Map<dynamic, dynamic>,
                );
                _startTimer();
              } else {
                debugPrint(
                  '[CLIENT-MGR] No se encontró data para pregunta $questionIndex',
                );
              }
            }
            _status = 'question';
          } else if (_status == 'waiting' && questionIndex >= 0) {
            debugPrint('[CLIENT-MGR] Forzando transición a question');
            _status = 'question';
          }
        } else if (gameStatus == 'results') {
          _timer?.cancel();
          _status = 'results';
        } else if (gameStatus == 'finished') {
          _timer?.cancel();
          _status = 'finished';
        } else if (gameStatus == 'waiting') {
          _status = 'waiting';
        }
        notifyListeners();
      } catch (e, stack) {
        debugPrint('[CLIENT-MGR] ERROR en listener: $e');
        debugPrint(stack.toString());
      }
    });
  }

  void _startTimer() {
    _timer?.cancel();
    final timeLimit = _currentQuestion?.timeLimitSeconds ?? 20;
    _timeRemaining = timeLimit;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _timeRemaining--;
      notifyListeners();
      if (_timeRemaining <= 0) {
        timer.cancel();
        if (_selectedAnswer == null) {
          submitAnswer(-1);
        }
      }
    });
  }

  Future<void> submitAnswer(int answerIndex) async {
    if (_selectedAnswer != null) return;
    _selectedAnswer = answerIndex;
    _status = 'answered';
    // _timer?.cancel(); // We keep it running so the UI can show the countdown
    notifyListeners();
    await _gameService.submitAnswer(
      _gameCode!,
      _playerName!,
      answerIndex,
      _currentQuestionIndex,
      _timeRemaining,
    );
  }

  /// Reset all state and cancel subscriptions
  void reset() {
    _timer?.cancel();
    _gameSubscription?.cancel();
    _gameSubscription = null;
    _gameCode = null;
    _playerName = null;
    _status = 'join';
    _currentQuestionIndex = -1;
    _currentQuestion = null;
    _selectedAnswer = null;
    _score = 0;
    _timeRemaining = 20;
    _rankings = [];
    notifyListeners();
  }
}
