import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

void main() => runApp(const StroopApp());

class StroopApp extends StatelessWidget {
  const StroopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Teste de Stroop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.deepPurple),
      home: const StroopGame(),
    );
  }
}

class _ColorOption {
  const _ColorOption(this.name, this.color);
  final String name;
  final Color color;
}

enum _Feedback { right, wrong }

class StroopGame extends StatefulWidget {
  const StroopGame({super.key});

  @override
  State<StroopGame> createState() => _StroopGameState();
}

class _StroopGameState extends State<StroopGame> {
  static const int totalRounds = 20;

  // Color name palettes per language. Buttons are always painted with the
  // actual color too, so the game stays playable even if you can't read
  // the script (e.g. Russian).
  static const Map<String, List<String>> _colorNames = {
    'pt': ['VERMELHO', 'VERDE', 'AZUL', 'AMARELO', 'ROXO', 'LARANJA'],
    'ru': ['КРАСНЫЙ', 'ЗЕЛЁНЫЙ', 'СИНИЙ', 'ЖЁЛТЫЙ', 'ФИОЛЕТОВЫЙ', 'ОРАНЖЕВЫЙ'],
  };

  static const List<Color> _colors = [
    Colors.red,
    Colors.green,
    Colors.blue,
    Colors.amber,
    Colors.purple,
    Colors.deepOrange,
  ];

  static const Map<String, Map<String, String>> _strings = {
    'pt': {
      'title': 'Teste de Stroop',
      'intro':
          'Toque no botão que corresponde à COR DA TINTA da palavra, '
          'não à palavra em si.',
      'start': 'Começar',
      'round': 'Rodada',
      'score': 'Pontuação',
      'avgReaction': 'Tempo médio de reação (acertos)',
      'playAgain': 'Jogar de novo',
      'toggleToRussian': 'Mudar para russo',
      'toggleToPortuguese': 'Voltar para português',
    },
    'ru': {
      'title': 'Тест Струпа',
      'intro':
          'Нажмите кнопку, соответствующую ЦВЕТУ ЧЕРНИЛ слова, '
          'а не самому слову.',
      'start': 'Начать',
      'round': 'Раунд',
      'score': 'Счёт',
      'avgReaction': 'Среднее время реакции (правильные ответы)',
      'playAgain': 'Играть снова',
      'toggleToRussian': 'Переключиться на русский',
      'toggleToPortuguese': 'Вернуться на португальский',
    },
  };

  String _lang = 'pt';

  List<_ColorOption> get _palette {
    final names = _colorNames[_lang]!;
    return List.generate(
      names.length,
      (i) => _ColorOption(names[i], _colors[i]),
    );
  }

  Map<String, String> get _t => _strings[_lang]!;

  final _rng = Random();
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;

  late _ColorOption _word; // the text shown
  late _ColorOption _ink; // the color it's painted in
  late List<_ColorOption> _choices;

  int _round = 0;
  int _correct = 0;
  int _totalReactionMs = 0;
  bool _started = false;
  bool _finished = false;
  _Feedback? _feedback;
  int _lastRoundStartMs = 0;
  int _lastReactionMs = 0;

  void _toggleLang() {
    setState(() {
      _lang = _lang == 'pt' ? 'ru' : 'pt';
    });
  }

  void _startGame() {
    setState(() {
      _started = true;
      _finished = false;
      _round = 0;
      _correct = 0;
      _totalReactionMs = 0;
    });
    _stopwatch
      ..reset()
      ..start();
    _nextRound();
  }

  void _nextRound() {
    if (_round >= totalRounds) {
      setState(() {
        _finished = true;
        _started = false;
      });
      _stopwatch.stop();
      return;
    }

    final palette = _palette;
    final wordIdx = _rng.nextInt(palette.length);
    int inkIdx;
    do {
      inkIdx = _rng.nextInt(palette.length);
    } while (inkIdx == wordIdx);

    final options = List<_ColorOption>.from(palette)..shuffle(_rng);
    final choices = options.take(4).toList();
    if (!choices.any((c) => c.name == palette[inkIdx].name)) {
      choices[_rng.nextInt(choices.length)] = palette[inkIdx];
    }
    choices.shuffle(_rng);

    setState(() {
      _round++;
      _word = palette[wordIdx];
      _ink = palette[inkIdx];
      _choices = choices;
      _feedback = null;
      _lastRoundStartMs = _stopwatch.elapsedMilliseconds;
    });
  }

  void _answer(_ColorOption picked) {
    if (_feedback != null) return; // ignore double taps during feedback
    final reaction = _stopwatch.elapsedMilliseconds - _lastRoundStartMs;
    final right = picked.name == _ink.name;
    setState(() {
      _feedback = right ? _Feedback.right : _Feedback.wrong;
      _lastReactionMs = reaction;
      if (right) {
        _correct++;
        _totalReactionMs += reaction;
      }
    });
    _ticker?.cancel();
    _ticker = Timer(const Duration(milliseconds: 450), _nextRound);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_t['title']!)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_finished) return _buildResults();
    if (!_started) return _buildIntro();
    return _buildRound();
  }

  Widget _buildIntro() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _t['intro']!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _startGame,
            child: Text('${_t['start']} ($totalRounds)'),
          ),
          const SizedBox(height: 12),
          // Label always shown in Portuguese so you can find your way
          // back even after switching to a language you don't read.
          OutlinedButton(
            onPressed: _toggleLang,
            child: Text(
              _lang == 'pt'
                  ? _t['toggleToRussian']!
                  : _t['toggleToPortuguese']!,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRound() {
    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.max,
              children: [
                Text(
                  '${_t['round']} $_round / $totalRounds',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 32),
                Text(
                  _word.name,
                  style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.bold,
                    color: _ink.color,
                  ),
                ),
                const SizedBox(height: 48),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 2.4,
                  children: _choices.map((c) {
                    return FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: c.color),
                      onPressed: () => _answer(c),
                      child: Text(
                        c.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _feedback == null ? 0 : 1,
              duration: const Duration(milliseconds: 100),
              child: AnimatedScale(
                scale: _feedback == null ? 0.6 : 1,
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOutBack,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 32,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _feedback == _Feedback.right
                            ? Icons.check
                            : Icons.close,
                        color: _feedback == _Feedback.right
                            ? Colors.green
                            : Colors.red,
                        size: 72,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '${(_lastReactionMs / 1000).toStringAsFixed(2)}s',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    final avgReaction = _correct == 0 ? 0.0 : _totalReactionMs / _correct;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_t['score']}: $_correct / $totalRounds',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            '${_t['avgReaction']}: ${(avgReaction / 1000).toStringAsFixed(2)}s',
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _startGame, child: Text(_t['playAgain']!)),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _toggleLang,
            child: Text(
              _lang == 'pt'
                  ? _t['toggleToRussian']!
                  : _t['toggleToPortuguese']!,
            ),
          ),
        ],
      ),
    );
  }
}
