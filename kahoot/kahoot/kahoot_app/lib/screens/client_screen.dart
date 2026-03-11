import 'package:flutter/material.dart';
import '../services/client_session_manager.dart';

class ClientScreen extends StatefulWidget {
  const ClientScreen({super.key});

  @override
  State<ClientScreen> createState() => _ClientScreenState();
}

class _ClientScreenState extends State<ClientScreen>
    with TickerProviderStateMixin {
  final ClientSessionManager _manager = ClientSessionManager.instance;
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _manager.addListener(_onManagerChanged);
  }

  @override
  void dispose() {
    _manager.removeListener(_onManagerChanged);
    _codeController.dispose();
    _nameController.dispose();
    // NOTE: We do NOT reset the manager — the session lives on!
    super.dispose();
  }

  void _onManagerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _joinGame() async {
    final code = _codeController.text.trim();
    final name = _nameController.text.trim();

    if (code.isEmpty || name.isEmpty) {
      _showError('Introduce el código y tu nombre');
      return;
    }

    setState(() => _loading = true);
    try {
      final success = await _manager.joinGame(code, name);
      if (!success) {
        _showError('No se pudo unir. Código inválido o la partida ya empezó.');
      }
    } catch (e) {
      _showError('Error: $e');
    }
    setState(() => _loading = false);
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
          'Cliente',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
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
      case 'join':
        return _buildJoinScreen();
      case 'waiting':
        return _buildWaitingScreen();
      case 'question':
        return _buildQuestionScreen();
      case 'answered':
        return _buildAnsweredScreen();
      case 'results':
        return _buildResultsScreen();
      case 'finished':
        return _buildFinishedScreen();
      default:
        return _buildJoinScreen();
    }
  }

  Widget _buildJoinScreen() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF6584), Color(0xFFE05070)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF6584).withAlpha(60),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: const Icon(
                Icons.phone_android_rounded,
                size: 56,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Unirse a partida',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 40),
            // Code input
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A3E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF6C63FF).withAlpha(60),
                ),
              ),
              child: TextField(
                controller: _codeController,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  letterSpacing: 8,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  hintText: 'CÓDIGO',
                  hintStyle: TextStyle(
                    color: Colors.white.withAlpha(60),
                    letterSpacing: 4,
                  ),
                  border: InputBorder.none,
                  counterText: '',
                  contentPadding: const EdgeInsets.all(20),
                  prefixIcon: const Icon(
                    Icons.pin_rounded,
                    color: Color(0xFF6C63FF),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Name input
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A3E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFFF6584).withAlpha(60),
                ),
              ),
              child: TextField(
                controller: _nameController,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: 'Tu nombre',
                  hintStyle: TextStyle(color: Colors.white.withAlpha(60)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(20),
                  prefixIcon: const Icon(
                    Icons.person_rounded,
                    color: Color(0xFFFF6584),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            _loading
                ? const CircularProgressIndicator(color: Color(0xFFFF6584))
                : ElevatedButton.icon(
                    onPressed: _joinGame,
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('UNIRSE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6584),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 56),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaitingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.8, end: 1.2),
            duration: const Duration(seconds: 1),
            curve: Curves.easeInOut,
            builder: (context, value, child) {
              return Transform.scale(scale: value, child: child);
            },
            child: const Icon(
              Icons.hourglass_top_rounded,
              size: 80,
              color: Color(0xFF6C63FF),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '¡Estás dentro!',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Hola, ${_manager.playerName} 👋',
            style: const TextStyle(fontSize: 20, color: Color(0xFFFF6584)),
          ),
          const SizedBox(height: 8),
          Text(
            'Esperando a que empiece la partida...',
            style: TextStyle(fontSize: 14, color: Colors.white.withAlpha(150)),
          ),
          const SizedBox(height: 40),
          const SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              color: Color(0xFF6C63FF),
              strokeWidth: 3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionScreen() {
    final question = _manager.currentQuestion;
    if (question == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final timeRemaining = _manager.timeRemaining;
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
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Timer
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: timeRemaining <= 5
                      ? const Color(0xFFE21B3C).withAlpha(40)
                      : const Color(0xFF6C63FF).withAlpha(40),
                  border: Border.all(
                    color: timeRemaining <= 5
                        ? const Color(0xFFE21B3C)
                        : const Color(0xFF6C63FF),
                    width: 3,
                  ),
                ),
                child: Center(
                  child: Text(
                    '$timeRemaining',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: timeRemaining <= 5
                          ? const Color(0xFFE21B3C)
                          : const Color(0xFF6C63FF),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Question
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A3E),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF6C63FF).withAlpha(40)),
            ),
            child: Text(
              question.text,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          // Answer buttons
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: List.generate(question.options.length, (index) {
                return GestureDetector(
                  onTap: () => _manager.submitAnswer(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: optionColors[index % 4],
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: optionColors[index % 4].withAlpha(60),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            optionIcons[index % 4],
                            color: Colors.white,
                            size: 28,
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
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
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnsweredScreen() {
    final selectedAnswer = _manager.selectedAnswer;
    final optionColors = [
      const Color(0xFFE21B3C),
      const Color(0xFF1368CE),
      const Color(0xFFD89E00),
      const Color(0xFF26890C),
    ];
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (selectedAnswer != null && selectedAnswer >= 0)
                  ? optionColors[selectedAnswer % 4].withAlpha(40)
                  : Colors.grey.withAlpha(40),
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 64,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '¡Respuesta enviada!',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Esperando resultados...',
            style: TextStyle(fontSize: 14, color: Colors.white.withAlpha(150)),
          ),
          const SizedBox(height: 32),
          // Timer display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: _manager.timeRemaining <= 5
                  ? const Color(0xFFE21B3C).withAlpha(40)
                  : const Color(0xFF6C63FF).withAlpha(40),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _manager.timeRemaining <= 5
                    ? const Color(0xFFE21B3C)
                    : const Color(0xFF6C63FF),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.timer_outlined,
                  color: Colors.white70,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  '${_manager.timeRemaining}s',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const CircularProgressIndicator(
            color: Color(0xFF6C63FF),
            strokeWidth: 3,
          ),
        ],
      ),
    );
  }

  Widget _buildResultsScreen() {
    final currentQuestion = _manager.currentQuestion;
    final selectedAnswer = _manager.selectedAnswer;
    final score = _manager.score;
    final isCorrect =
        currentQuestion != null &&
        selectedAnswer != null &&
        selectedAnswer == currentQuestion.correctIndex;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isCorrect ? Icons.celebration_rounded : Icons.close_rounded,
            size: 80,
            color: isCorrect
                ? const Color(0xFF00C9A7)
                : const Color(0xFFE21B3C),
          ),
          const SizedBox(height: 16),
          Text(
            isCorrect ? '¡CORRECTO! 🎉' : 'INCORRECTO ❌',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: isCorrect
                  ? const Color(0xFF00C9A7)
                  : const Color(0xFFE21B3C),
            ),
          ),
          if (currentQuestion != null) ...[
            const SizedBox(height: 12),
            Text(
              'Respuesta correcta: ${currentQuestion.options[currentQuestion.correctIndex]}',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withAlpha(180),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF).withAlpha(40),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  'Tu puntuación',
                  style: TextStyle(
                    color: Colors.white.withAlpha(150),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$score pts',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF6C63FF),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Esperando siguiente pregunta...',
            style: TextStyle(color: Colors.white.withAlpha(120)),
          ),
        ],
      ),
    );
  }

  Widget _buildFinishedScreen() {
    final rankings = _manager.rankings;
    final playerName = _manager.playerName;
    final score = _manager.score;
    final myRank = rankings.indexWhere((r) => r['name'] == playerName) + 1;
    return Center(
      child: SingleChildScrollView(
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
            const Text(
              '¡PARTIDA TERMINADA!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            // Personal result
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: myRank == 1
                      ? [const Color(0xFFFFD700), const Color(0xFFFFA500)]
                      : [const Color(0xFF6C63FF), const Color(0xFF5A52E0)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text(
                    myRank == 1 ? '🏆 ¡GANASTE! 🏆' : 'Posición #$myRank',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: myRank == 1 ? Colors.black87 : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$score puntos',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: myRank == 1 ? Colors.black87 : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Rankings
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Ranking Final',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(rankings.length, (index) {
              final r = rankings[index];
              final isMe = r['name'] == playerName;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isMe
                      ? const Color(0xFF6C63FF).withAlpha(40)
                      : const Color(0xFF1A1A3E),
                  borderRadius: BorderRadius.circular(14),
                  border: isMe
                      ? Border.all(color: const Color(0xFF6C63FF))
                      : null,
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
                      '${r['name']}${isMe ? ' (tú)' : ''}',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: isMe ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${r['score']} pts',
                      style: const TextStyle(
                        color: Color(0xFF6C63FF),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                _manager.reset();
                Navigator.pop(context);
              },
              icon: const Icon(Icons.home_rounded),
              label: const Text('VOLVER AL INICIO'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF6584),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 56),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
