import 'dart:async';
import 'package:flutter/foundation.dart';
import 'game_service.dart';
import '../models/question.dart';
import '../models/player.dart';

/// Singleton that keeps the server game session alive
/// even when the ServerScreen widget is disposed.
class ServerSessionManager extends ChangeNotifier {
  ServerSessionManager._();
  static final ServerSessionManager instance = ServerSessionManager._();

  final GameService _gameService = GameService();

  // Session state
  String? _gameCode;
  String _status =
      'idle'; // idle, waiting, playing, question, results, finished
  List<Player> _players = [];
  List<Question> _questions = [];
  int _currentQuestionIndex = -1;
  bool _loading = false;
  int _timeRemaining = 0;
  Timer? _timer;

  // Firebase subscriptions
  StreamSubscription? _playersSubscription;
  StreamSubscription? _gameStatusSubscription;
  // Getters
  String? get gameCode => _gameCode;
  String get status => _status;
  List<Player> get players => List.unmodifiable(_players);
  List<Question> get questions => List.unmodifiable(_questions);
  int get currentQuestionIndex => _currentQuestionIndex;
  bool get loading => _loading;
  int get timeRemaining => _timeRemaining;
  bool get hasActiveSession =>
      _gameCode != null && _status != 'idle' && _status != 'finished';

  // ==================== SESSION LIFECYCLE ====================

  Future<void> createGame() async {
    _loading = true;
    notifyListeners();
    try {
      debugPrint('[SERVER-MGR] Creando partida...');
      final code = await _gameService.createGameSession().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Timeout: no se pudo conectar con Firebase');
        },
      );
      debugPrint('[SERVER-MGR] Partida creada: $code');
      _gameCode = code;
      _status = 'waiting';
      _listenToPlayers(code);
    } catch (e) {
      debugPrint('[SERVER-MGR] Error: $e');
      rethrow;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void _listenToPlayers(String code) {
    _playersSubscription?.cancel();
    _playersSubscription = _gameService.listenToPlayers(code).listen((event) {
      if (event.snapshot.exists) {
        final playersData = event.snapshot.value as Map<dynamic, dynamic>;
        _players = playersData.entries
            .map((e) => Player.fromMap(e.value as Map<dynamic, dynamic>))
            .toList();
      } else {
        _players = [];
      }
      notifyListeners();
    });
  }

  void _listenToGameStatus(String code) {
    _gameStatusSubscription?.cancel();
    _gameStatusSubscription = _gameService.listenToGameStatus(code).listen((
      event,
    ) {
      if (event.snapshot.exists) {
        final data = event.snapshot.value as Map<dynamic, dynamic>;
        final newStatus = data['status'] ?? 'waiting';
        final newIndex = data['currentQuestionIndex'] ?? -1;
        debugPrint(
          '[SERVER-MGR] Evento Firebase: status=$newStatus, index=$newIndex',
        );

        if ((newStatus == 'playing' || newStatus == 'question') &&
            newIndex != _currentQuestionIndex) {
          _currentQuestionIndex = newIndex;
          _status = newStatus;
          _startTimer();
        } else {
          _status = newStatus;
          _currentQuestionIndex = newIndex;
        }

        if (data['players'] != null) {
          final playersData = data['players'] as Map<dynamic, dynamic>;
          _players = playersData.entries
              .map((e) => Player.fromMap(e.value as Map<dynamic, dynamic>))
              .toList();
        }
        notifyListeners();
      }
    });
  }

  // ==================== GAME ACTIONS ====================

  void _startTimer() {
    _timer?.cancel();
    if (_currentQuestionIndex < 0 || _currentQuestionIndex >= _questions.length)
      return;

    final question = _questions[_currentQuestionIndex];
    _timeRemaining = question.timeLimitSeconds;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      _timeRemaining--;
      notifyListeners();

      if (_timeRemaining <= 0) {
        timer.cancel();
        await showResults();
      }
    });
    notifyListeners();
  }

  void setQuestions(List<Question> questions) {
    _questions = questions;
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> getQuestionSets() {
    return _gameService.getQuestionSets();
  }

  Future<void> startGame() async {
    if (_gameCode == null) return;
    if (_players.isEmpty) throw Exception('¡Necesitas al menos un jugador!');
    if (_questions.isEmpty) throw Exception('¡No hay preguntas cargadas!');

    await _gameService.addQuestionsToGame(_gameCode!, _questions);
    await _gameService.startGame(_gameCode!);
    _status = 'playing';
    _currentQuestionIndex = 0;

    // Start listening to game status changes
    _listenToGameStatus(_gameCode!);

    // Show first question
    await _gameService.nextQuestion(_gameCode!, 0);
    _startTimer();
  }

  Future<void> nextQuestion() async {
    if (_gameCode == null) return;
    final nextIndex = _currentQuestionIndex + 1;
    if (nextIndex >= _questions.length) {
      await _gameService.endGame(_gameCode!);
      _status = 'finished';
      _timer?.cancel();
      notifyListeners();
    } else {
      await _gameService.nextQuestion(_gameCode!, nextIndex);
      _startTimer();
    }
  }

  Future<void> showResults() async {
    if (_gameCode == null) return;
    _timer?.cancel();
    await _gameService.showResults(_gameCode!);
  }

  Future<void> cancelGame() async {
    _timer?.cancel();
    if (_gameCode != null) {
      await _gameService.deleteGame(_gameCode!);
    }
    reset();
  }

  /// Reset all state and cancel subscriptions
  void reset() {
    _timer?.cancel();
    _playersSubscription?.cancel();
    _gameStatusSubscription?.cancel();
    _playersSubscription = null;
    _gameStatusSubscription = null;
    _gameCode = null;
    _status = 'idle';
    _players = [];
    _questions = [];
    _currentQuestionIndex = -1;
    _loading = false;
    _timeRemaining = 0;
    notifyListeners();
  }
}
