import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../services/game_service.dart';
import '../models/question.dart';

class QuestionCreatorScreen extends StatefulWidget {
  const QuestionCreatorScreen({super.key});

  @override
  State<QuestionCreatorScreen> createState() => _QuestionCreatorScreenState();
}

class _QuestionCreatorScreenState extends State<QuestionCreatorScreen> {
  final GameService _gameService = GameService();
  final TextEditingController _setNameController = TextEditingController();
  final List<Question> _questions = [];
  bool _saving = false;

  void _addQuestion() {
    showDialog(
      context: context,
      builder: (context) => _QuestionDialog(
        onSave: (question) {
          setState(() => _questions.add(question));
        },
      ),
    );
  }

  void _editQuestion(int index) {
    showDialog(
      context: context,
      builder: (context) => _QuestionDialog(
        question: _questions[index],
        onSave: (question) {
          setState(() => _questions[index] = question);
        },
      ),
    );
  }

  void _deleteQuestion(int index) {
    setState(() => _questions.removeAt(index));
  }

  Future<void> _saveQuestionSet() async {
    final name = _setNameController.text.trim();
    if (name.isEmpty) {
      _showError('Introduce un nombre para el cuestionario');
      return;
    }
    if (_questions.isEmpty) {
      _showError('Añade al menos una pregunta');
      return;
    }

    setState(() => _saving = true);
    try {
      debugPrint(
        '[QUESTION-CREATOR] Guardando cuestionario "$name" con ${_questions.length} preguntas...',
      );
      for (int i = 0; i < _questions.length; i++) {
        debugPrint(
          '[QUESTION-CREATOR] Pregunta $i: ${_questions[i].text} - Opciones: ${_questions[i].options} - Correcta: ${_questions[i].correctIndex}',
        );
      }
      await _gameService.saveQuestionSet(name, _questions);
      debugPrint(
        '[QUESTION-CREATOR] ¡Cuestionario guardado correctamente en Firebase!',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('¡Cuestionario guardado! ✅'),
            backgroundColor: const Color(0xFF00C9A7),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e, stackTrace) {
      debugPrint('[QUESTION-CREATOR] ERROR al guardar: $e');
      debugPrint('[QUESTION-CREATOR] StackTrace: $stackTrace');
      if (mounted) {
        _showError('Error al guardar: $e');
      }
    }
    if (mounted) {
      setState(() => _saving = false);
    }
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
  void dispose() {
    _setNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final optionColors = [
      const Color(0xFFE21B3C),
      const Color(0xFF1368CE),
      const Color(0xFFD89E00),
      const Color(0xFF26890C),
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Crear Preguntas',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (_questions.isNotEmpty)
            TextButton.icon(
              onPressed: _saving ? null : _saveQuestionSet,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF00C9A7),
                      ),
                    )
                  : const Icon(Icons.save_rounded, color: Color(0xFF00C9A7)),
              label: const Text(
                'Guardar',
                style: TextStyle(color: Color(0xFF00C9A7)),
              ),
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
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Set name
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A3E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF00C9A7).withAlpha(60),
                    ),
                  ),
                  child: TextField(
                    controller: _setNameController,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                    decoration: InputDecoration(
                      hintText: 'Nombre del cuestionario',
                      hintStyle: TextStyle(color: Colors.white.withAlpha(60)),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(20),
                      prefixIcon: const Icon(
                        Icons.edit_note_rounded,
                        color: Color(0xFF00C9A7),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Info
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_questions.length} pregunta${_questions.length != 1 ? 's' : ''}',
                      style: TextStyle(
                        color: Colors.white.withAlpha(150),
                        fontSize: 14,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00C9A7).withAlpha(30),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '20s por pregunta',
                        style: TextStyle(
                          color: Colors.white.withAlpha(150),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Questions list
                Expanded(
                  child: _questions.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.quiz_outlined,
                                size: 64,
                                color: Colors.white.withAlpha(40),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No hay preguntas aún',
                                style: TextStyle(
                                  color: Colors.white.withAlpha(80),
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Pulsa + para añadir una pregunta',
                                style: TextStyle(
                                  color: Colors.white.withAlpha(50),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ReorderableListView.builder(
                          itemCount: _questions.length,
                          onReorder: (oldIndex, newIndex) {
                            setState(() {
                              if (newIndex > oldIndex) newIndex--;
                              final item = _questions.removeAt(oldIndex);
                              _questions.insert(newIndex, item);
                            });
                          },
                          itemBuilder: (context, index) {
                            final q = _questions[index];
                            return Container(
                              key: ValueKey(q.id),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A1A3E),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFF6C63FF).withAlpha(30),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Question header
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      16,
                                      8,
                                      12,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(
                                              0xFF6C63FF,
                                            ).withAlpha(40),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            '#${index + 1}',
                                            style: const TextStyle(
                                              color: Color(0xFF6C63FF),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            q.text,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.edit,
                                            color: Color(0xFF6C63FF),
                                            size: 20,
                                          ),
                                          onPressed: () => _editQuestion(index),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Color(0xFFFF6584),
                                            size: 20,
                                          ),
                                          onPressed: () =>
                                              _deleteQuestion(index),
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Options preview
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      0,
                                      16,
                                      16,
                                    ),
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: List.generate(
                                        q.options.length,
                                        (i) {
                                          final isCorrect = i == q.correctIndex;
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isCorrect
                                                  ? const Color(
                                                      0xFF00C9A7,
                                                    ).withAlpha(40)
                                                  : optionColors[i % 4]
                                                        .withAlpha(30),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: isCorrect
                                                  ? Border.all(
                                                      color: const Color(
                                                        0xFF00C9A7,
                                                      ),
                                                    )
                                                  : null,
                                            ),
                                            child: Text(
                                              q.options[i],
                                              style: TextStyle(
                                                color: isCorrect
                                                    ? const Color(0xFF00C9A7)
                                                    : Colors.white70,
                                                fontSize: 12,
                                                fontWeight: isCorrect
                                                    ? FontWeight.bold
                                                    : FontWeight.normal,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addQuestion,
        backgroundColor: const Color(0xFF00C9A7),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Añadir pregunta',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

// ==================== QUESTION CREATION DIALOG ====================

class _QuestionDialog extends StatefulWidget {
  final Question? question;
  final Function(Question) onSave;

  const _QuestionDialog({this.question, required this.onSave});

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  final _questionController = TextEditingController();
  final List<TextEditingController> _optionControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  int _correctIndex = 0;
  final _uuid = Uuid();

  @override
  void initState() {
    super.initState();
    if (widget.question != null) {
      _questionController.text = widget.question!.text;
      for (int i = 0; i < widget.question!.options.length && i < 4; i++) {
        _optionControllers[i].text = widget.question!.options[i];
      }
      _correctIndex = widget.question!.correctIndex;
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (final c in _optionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final text = _questionController.text.trim();
    final options = _optionControllers.map((c) => c.text.trim()).toList();

    if (text.isEmpty) {
      return;
    }
    if (options.any((o) => o.isEmpty)) {
      return;
    }

    final question = Question(
      id: widget.question?.id ?? _uuid.v4(),
      text: text,
      options: options,
      correctIndex: _correctIndex,
    );
    widget.onSave(question);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final optionLabels = ['A', 'B', 'C', 'D'];
    final optionColors = [
      const Color(0xFFE21B3C),
      const Color(0xFF1368CE),
      const Color(0xFFD89E00),
      const Color(0xFF26890C),
    ];

    return Dialog(
      backgroundColor: const Color(0xFF1A1A3E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.quiz_rounded, color: Color(0xFF6C63FF)),
                const SizedBox(width: 12),
                Text(
                  widget.question != null
                      ? 'Editar pregunta'
                      : 'Nueva pregunta',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Question text
            TextField(
              controller: _questionController,
              style: const TextStyle(color: Colors.white),
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Escribe la pregunta...',
                hintStyle: TextStyle(color: Colors.white.withAlpha(60)),
                filled: true,
                fillColor: const Color(0xFF0D0D2B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Opciones (toca la correcta)',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 12),
            // Options
            ...List.generate(4, (index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => _correctIndex = index),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _correctIndex == index
                              ? const Color(0xFF00C9A7)
                              : optionColors[index].withAlpha(60),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: _correctIndex == index
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : Text(
                                  optionLabels[index],
                                  style: TextStyle(
                                    color: optionColors[index],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _optionControllers[index],
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Opción ${optionLabels[index]}',
                          hintStyle: TextStyle(
                            color: Colors.white.withAlpha(40),
                          ),
                          filled: true,
                          fillColor: const Color(0xFF0D0D2B),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 20),
            // Buttons
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(color: Colors.white54),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Guardar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
