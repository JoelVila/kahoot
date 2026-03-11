import 'package:flutter/material.dart';
import '../services/server_session_manager.dart';
import '../models/question.dart';
import '../models/player.dart';

class ServerScreen extends StatefulWidget {
  const ServerScreen({super.key});

  @override
  State<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends State<ServerScreen>
    with TickerProviderStateMixin {
  final ServerSessionManager _manager = ServerSessionManager.instance;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _manager.addListener(_onManagerChanged);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _manager.removeListener(_onManagerChanged);
    // NOTE: We do NOT reset the manager here — the session lives on!
    super.dispose();
  }

  void _onManagerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _cancelGame() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A3E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          '¿Cancelar partida?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Se eliminará la partida y todos los jugadores serán desconectados.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE21B3C),
              foregroundColor: Colors.white,
            ),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _manager.cancelGame();
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _createGame() async {
    try {
      await _manager.createGame();
      // Load available question sets
      await _loadQuestions();
    } catch (e) {
      debugPrint('[SERVER] Error: $e');
      if (mounted) _showError('Error al crear la partida: $e');
    }
  }

  Future<void> _loadQuestions() async {
    final sets = await _manager.getQuestionSets();
    if (sets.isEmpty) {
      _manager.setQuestions([
        Question(
          id: '1',
          text: '¿Cuál es la capital de España?',
          options: ['Barcelona', 'Madrid', 'Valencia', 'Sevilla'],
          correctIndex: 1,
        ),
        Question(
          id: '2',
          text: '¿Cuánto es 2 + 2?',
          options: ['3', '4', '5', '6'],
          correctIndex: 1,
        ),
        Question(
          id: '3',
          text: '¿De qué color es el cielo?',
          options: ['Rojo', 'Verde', 'Azul', 'Amarillo'],
          correctIndex: 2,
        ),
      ]);
    } else {
      if (mounted) {
        await _showQuestionSetPicker(sets);
      }
    }
  }

  Future<void> _showQuestionSetPicker(List<Map<String, dynamic>> sets) async {
    final selected = await showDialog<List<Question>>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A3E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Selecciona un cuestionario',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: sets.length + 1,
            itemBuilder: (context, index) {
              if (index == sets.length) {
                return ListTile(
                  leading: const Icon(
                    Icons.auto_awesome,
                    color: Color(0xFF00C9A7),
                  ),
                  title: const Text(
                    'Preguntas de ejemplo',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(context, [
                      Question(
                        id: '1',
                        text: '¿Cuál es la capital de España?',
                        options: ['Barcelona', 'Madrid', 'Valencia', 'Sevilla'],
                        correctIndex: 1,
                      ),
                      Question(
                        id: '2',
                        text: '¿Cuánto es 2 + 2?',
                        options: ['3', '4', '5', '6'],
                        correctIndex: 1,
                      ),
                      Question(
                        id: '3',
                        text: '¿De qué color es el cielo?',
                        options: ['Rojo', 'Verde', 'Azul', 'Amarillo'],
                        correctIndex: 2,
                      ),
                    ]);
                  },
                );
              }
              return ListTile(
                leading: const Icon(Icons.quiz, color: Color(0xFF6C63FF)),
                title: Text(
                  sets[index]['name'],
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  '${(sets[index]['questions'] as List).length} preguntas',
                  style: TextStyle(color: Colors.white.withAlpha(120)),
                ),
                onTap: () {
                  Navigator.pop(
                    context,
                    sets[index]['questions'] as List<Question>,
                  );
                },
              );
            },
          ),
        ),
      ),
    );

    if (selected != null) {
      _manager.setQuestions(selected);
    } else {
      _manager.setQuestions([
        Question(
          id: '1',
          text: '¿Cuál es la capital de España?',
          options: ['Barcelona', 'Madrid', 'Valencia', 'Sevilla'],
          correctIndex: 1,
        ),
        Question(
          id: '2',
          text: '¿Cuánto es 2 + 2?',
          options: ['3', '4', '5', '6'],
          correctIndex: 1,
        ),
        Question(
          id: '3',
          text: '¿De qué color es el cielo?',
          options: ['Rojo', 'Verde', 'Azul', 'Amarillo'],
          correctIndex: 2,
        ),
      ]);
    }
  }

  Future<void> _startGame() async {
    try {
      await _manager.startGame();
    } catch (e) {
      _showError('$e');
    }
  }

  Future<void> _nextQuestion() async {
    await _manager.nextQuestion();
  }

  Future<void> _showResultsForQuestion() async {
    await _manager.showResults();
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: const Color(0xFFFF6584),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Servidor',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (_manager.gameCode != null &&
              _manager.status != 'idle' &&
              _manager.status != 'finished')
            IconButton(
              onPressed: _cancelGame,
              icon: const Icon(Icons.cancel_rounded, color: Color(0xFFE21B3C)),
              tooltip: 'Cancelar partida',
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D0D2B), Color(0xFF1A1A4E), Color(0xFF2D1B69)],
          ),
        ),
        child: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    switch (_manager.status) {
      case 'idle':
        return _buildIdleState();
      case 'waiting':
        return _buildWaitingState();
      case 'playing':
      case 'question':
        return _buildQuestionState();
      case 'results':
        return _buildResultsState();
      case 'finished':
        return _buildFinishedState();
      default:
        return _buildIdleState();
    }
  }

  Widget _buildIdleState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF5A52E0)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withAlpha(60),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: const Icon(Icons.dns_rounded, size: 64, color: Colors.white),
          ),
          const SizedBox(height: 32),
          const Text(
            'Crear nueva partida',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Crea una sala y espera a que se conecten los jugadores',
            style: TextStyle(fontSize: 14, color: Colors.white.withAlpha(150)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          _manager.loading
              ? const CircularProgressIndicator(color: Color(0xFF6C63FF))
              : ElevatedButton.icon(
                  onPressed: _createGame,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: const Text('CREAR PARTIDA'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 18,
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildWaitingState() {
    final players = _manager.players;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Game Code Display
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 32,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(
                        0xFF6C63FF,
                      ).withAlpha((180 + 75 * _pulseController.value).toInt()),
                      const Color(
                        0xFFFF6584,
                      ).withAlpha((180 + 75 * _pulseController.value).toInt()),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(
                        0xFF6C63FF,
                      ).withAlpha((40 + 40 * _pulseController.value).toInt()),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      'CÓDIGO DE PARTIDA',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withAlpha(200),
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _manager.gameCode ?? '',
                      style: const TextStyle(
                        fontSize: 52,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Esperando jugadores...',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withAlpha(180),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          // Players list
          Expanded(
            child: players.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 64,
                          color: Colors.white.withAlpha(60),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Ningún jugador conectado aún',
                          style: TextStyle(
                            color: Colors.white.withAlpha(100),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: players.length,
                    itemBuilder: (context, index) {
                      final player = players[index];
                      final colors = [
                        const Color(0xFF6C63FF),
                        const Color(0xFFFF6584),
                        const Color(0xFF00C9A7),
                        const Color(0xFFFFBE0B),
                      ];
                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(milliseconds: 400 + index * 100),
                        builder: (context, value, child) {
                          return Transform.translate(
                            offset: Offset(50 * (1 - value), 0),
                            child: Opacity(opacity: value, child: child),
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A3E),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: colors[index % colors.length].withAlpha(
                                80,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: colors[index % colors.length]
                                      .withAlpha(50),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Text(
                                    player.name[0].toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: colors[index % colors.length],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Text(
                                player.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                Icons.check_circle,
                                color: Colors.green.withAlpha(200),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          // Start Button
          if (players.isNotEmpty)
            ElevatedButton.icon(
              onPressed: _startGame,
              icon: const Icon(Icons.play_arrow_rounded, size: 28),
              label: const Text('EMPEZAR PARTIDA'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C9A7),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 48,
                  vertical: 18,
                ),
                minimumSize: const Size(double.infinity, 56),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuestionState() {
    final questions = _manager.questions;
    final currentIndex = _manager.currentQuestionIndex;
    final players = _manager.players;

    if (currentIndex < 0 || currentIndex >= questions.length) {
      return const Center(child: CircularProgressIndicator());
    }
    final question = questions[currentIndex];
    final answeredCount = players.where((p) => p.hasAnswered).length;
    final optionColors = [
      const Color(0xFFE21B3C),
      const Color(0xFF1368CE),
      const Color(0xFFD89E00),
      const Color(0xFF26890C),
    ];
    final optionIcons = [
      Icons.change_history_rounded,
      Icons.diamond_outlined,
      Icons.circle_outlined,
      Icons.square_outlined,
    ];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Question number
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withAlpha(60),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Pregunta ${currentIndex + 1}/${questions.length}',
                  style: const TextStyle(
                    color: Color(0xFF6C63FF),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _manager.timeRemaining <= 5
                      ? const Color(0xFFE21B3C).withAlpha(60)
                      : const Color(0xFF6C63FF).withAlpha(60),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _manager.timeRemaining <= 5
                        ? const Color(0xFFE21B3C)
                        : const Color(0xFF6C63FF),
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 18,
                      color: _manager.timeRemaining <= 5
                          ? const Color(0xFFE21B3C)
                          : const Color(0xFF6C63FF),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${_manager.timeRemaining}s',
                      style: TextStyle(
                        color: _manager.timeRemaining <= 5
                            ? const Color(0xFFE21B3C)
                            : const Color(0xFF6C63FF),
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF00C9A7).withAlpha(60),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$answeredCount/${players.length} respondieron',
                  style: const TextStyle(
                    color: Color(0xFF00C9A7),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Question text
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A3E),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF6C63FF).withAlpha(40)),
            ),
            child: Text(
              question.text,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          // Options grid
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.2,
              children: List.generate(question.options.length, (index) {
                return Container(
                  decoration: BoxDecoration(
                    color: optionColors[index % 4],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          optionIcons[index % 4],
                          color: Colors.white,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            question.options[index],
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          // Action button
          ElevatedButton.icon(
            onPressed: _showResultsForQuestion,
            icon: const Icon(Icons.bar_chart_rounded),
            label: const Text('VER RESULTADOS'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6584),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 56),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsState() {
    final questions = _manager.questions;
    final currentIndex = _manager.currentQuestionIndex;
    final players = _manager.players;

    if (currentIndex < 0 || currentIndex >= questions.length) {
      return const Center(child: CircularProgressIndicator());
    }
    final question = questions[currentIndex];
    final sortedPlayers = List<Player>.from(players)
      ..sort((a, b) => b.score.compareTo(a.score));
    final optionColors = [
      const Color(0xFFE21B3C),
      const Color(0xFF1368CE),
      const Color(0xFFD89E00),
      const Color(0xFF26890C),
    ];

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Correct answer
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00C9A7), Color(0xFF00A88A)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 36,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Respuesta correcta:',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                Text(
                  question.options[question.correctIndex],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Answer distribution
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A3E),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(question.options.length, (index) {
                final count = players
                    .where((p) => p.lastAnswer == index)
                    .length;
                final total = players.isEmpty ? 1 : players.length;
                final percentage = count / total;
                return Column(
                  children: [
                    Text(
                      '$count',
                      style: TextStyle(
                        color: optionColors[index],
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 40,
                      height: 60,
                      decoration: BoxDecoration(
                        color: optionColors[index].withAlpha(40),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 40,
                          height: 60 * percentage,
                          decoration: BoxDecoration(
                            color: optionColors[index],
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (index == question.correctIndex)
                      const Icon(
                        Icons.check,
                        color: Color(0xFF00C9A7),
                        size: 16,
                      ),
                  ],
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          // Scoreboard
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Ranking',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: sortedPlayers.length,
              itemBuilder: (context, index) {
                final player = sortedPlayers[index];
                final medalColors = [
                  const Color(0xFFFFD700),
                  const Color(0xFFC0C0C0),
                  const Color(0xFFCD7F32),
                ];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A3E),
                    borderRadius: BorderRadius.circular(14),
                    border: index < 3
                        ? Border.all(color: medalColors[index].withAlpha(100))
                        : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: index < 3
                              ? medalColors[index].withAlpha(50)
                              : Colors.white.withAlpha(20),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: index < 3
                                  ? medalColors[index]
                                  : Colors.white70,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        player.name,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${player.score} pts',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF6C63FF),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          ElevatedButton.icon(
            onPressed: _nextQuestion,
            icon: Icon(
              currentIndex + 1 >= questions.length
                  ? Icons.emoji_events_rounded
                  : Icons.arrow_forward_rounded,
            ),
            label: Text(
              currentIndex + 1 >= questions.length
                  ? 'FINALIZAR'
                  : 'SIGUIENTE PREGUNTA',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C63FF),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 56),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinishedState() {
    final players = _manager.players;
    final sortedPlayers = List<Player>.from(players)
      ..sort((a, b) => b.score.compareTo(a.score));
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            size: 80,
            color: Color(0xFFFFD700),
          ),
          const SizedBox(height: 16),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
            ).createShader(bounds),
            child: const Text(
              '¡PARTIDA FINALIZADA!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 32),
          if (sortedPlayers.isNotEmpty) ...[
            // Winner
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFD700).withAlpha(60),
                    blurRadius: 30,
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    '🏆 GANADOR 🏆',
                    style: TextStyle(fontSize: 16, color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    sortedPlayers.first.name,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    '${sortedPlayers.first.score} puntos',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // All players
            Expanded(
              child: ListView.builder(
                itemCount: sortedPlayers.length,
                itemBuilder: (context, index) {
                  final player = sortedPlayers[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A3E),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${index + 1}.',
                          style: TextStyle(
                            color: Colors.white.withAlpha(120),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          player.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${player.score} pts',
                          style: const TextStyle(
                            color: Color(0xFF6C63FF),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              _manager.reset();
              Navigator.pop(context);
            },
            icon: const Icon(Icons.home_rounded),
            label: const Text('VOLVER AL INICIO'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C63FF),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 56),
            ),
          ),
        ],
      ),
    );
  }
}
