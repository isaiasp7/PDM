import 'package:dartchess/dartchess.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/models/models.dart';
import '../../domain/services/analysis_service.dart';
import '../widgets/chessboard_widget.dart';
import '../widgets/move_strip.dart';

class ReviewScreen extends StatefulWidget {
  final GameRecord game;
  final int credits;
  final int engineDepth;
  final List<OpeningDef> openings;
  final bool startAnalysisImmediately;
  final ValueChanged<GameRecord> onAnalysisComplete;
  final VoidCallback onGoChallenges;

  const ReviewScreen({
    super.key,
    required this.game,
    required this.credits,
    required this.engineDepth,
    required this.openings,
    required this.startAnalysisImmediately,
    required this.onAnalysisComplete,
    required this.onGoChallenges,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late GameRecord _game;
  late final List<({String fen, String? san, String? from, String? to})>
      _positions;
  int _ply = 0;
  late bool _flipped;
  bool _analyzing = false;
  bool _cancelled = false;
  AnalysisProgress _progress =
      const AnalysisProgress(currentPly: 0, totalPlies: 0);

  @override
  void initState() {
    super.initState();
    _game = widget.game;
    _flipped = _game.userColor == UserColor.black;

    final list = <({String fen, String? san, String? from, String? to})>[];
    Position pos = Chess.initial;
    list.add((fen: pos.fen, san: null, from: null, to: null));
    for (final san in _game.movesSan) {
      final move = pos.parseSan(san);
      if (move != null) {
        pos = pos.play(move);
        final fromSq = move is NormalMove ? move.from.name : null;
        final toSq = move is NormalMove ? move.to.name : null;
        list.add((fen: pos.fen, san: san, from: fromSq, to: toSq));
      }
    }
    _positions = list;

    if (widget.startAnalysisImmediately && !_game.analyzed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runAnalysis());
    }
  }

  Future<void> _runAnalysis() async {
    if (!_game.analyzed && widget.credits <= 0) {
      Navigator.of(context).pop();
      widget.onGoChallenges();
      return;
    }

    setState(() {
      _analyzing = true;
      _cancelled = false;
      _progress =
          AnalysisProgress(currentPly: 0, totalPlies: _game.movesSan.length);
    });

    try {
      final analyzed = await AnalysisService.analyzeGame(
        game: _game,
        engineDepth: widget.engineDepth,
        openings: widget.openings,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
        isCancelled: () => _cancelled,
      );
      if (!mounted) return;
      setState(() {
        _game = analyzed;
        _analyzing = false;
      });
      widget.onAnalysisComplete(analyzed);
    } on AnalysisCancelledException {
      if (mounted) setState(() => _analyzing = false);
    } catch (_) {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  String _formatEval(int cp) {
    if (cp.abs() >= 9000) {
      final mateIn = (10000 - cp.abs()).clamp(1, 99);
      return '${cp > 0 ? '+' : '-'}M$mateIn';
    }
    final pawns = cp / 100.0;
    return '${pawns > 0 ? '+' : ''}${pawns.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    if (_analyzing) {
      final pct = _progress.totalPlies > 0
          ? (_progress.currentPly / _progress.totalPlies).clamp(0.0, 1.0)
          : 0.0;

      return Scaffold(
        appBar: AppBar(
          backgroundColor: ChessLabColors.background,
          elevation: 0,
          leading: IconButton(
            icon:
                const Icon(Icons.arrow_back_ios_new, color: ChessLabColors.ink),
            onPressed: () {
              _cancelled = true;
              Navigator.of(context).pop();
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_game.openingName.toUpperCase()} · ${_game.eco}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: ChessLabColors.muted,
                ),
              ),
              const Text(
                'Analisando',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: ChessLabColors.ink,
                ),
              ),
            ],
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: ChessLabColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ChessLabColors.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Analisando lance ${_progress.currentPly} de ${_progress.totalPlies}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${(pct * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ChessLabColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 8,
                    backgroundColor: ChessLabColors.subtle,
                    color: ChessLabColors.accent,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Avaliando posições com profundidade ${widget.engineDepth}…',
                  style: const TextStyle(
                    fontSize: 11,
                    color: ChessLabColors.muted,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => setState(() => _cancelled = true),
                    child: const Text('Cancelar análise'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentPos = _positions[_ply];
    final currentAnalysis = (_ply > 0 && _game.analysis != null)
        ? _game.analysis![_ply - 1]
        : null;

    final counts = {for (final c in MoveClassification.values) c: 0};
    if (_game.analysis != null) {
      for (final m in _game.analysis!) {
        if (m.color == _game.userColor) {
          counts[m.classification] = (counts[m.classification] ?? 0) + 1;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChessLabColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: ChessLabColors.ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_game.openingName.toUpperCase()} · ${_game.eco}',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: ChessLabColors.muted,
              ),
            ),
            const Text(
              'Revisão',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: ChessLabColors.ink,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: ChessLabColors.ink,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _game.black,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Text(
                _game.result,
                style: const TextStyle(
                  fontSize: 11,
                  color: ChessLabColors.muted,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: ChessLabColors.surface,
                      border: Border.all(color: ChessLabColors.border),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _game.white,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          ChessboardWidget(
            fen: currentPos.fen,
            flipped: _flipped,
            lastMoveFrom: currentPos.from,
            lastMoveTo: currentPos.to,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _NavBtn(
                icon: Icons.first_page,
                onTap: () => setState(() => _ply = 0),
              ),
              _NavBtn(
                icon: Icons.chevron_left,
                onTap: () =>
                    setState(() => _ply = (_ply - 1).clamp(0, _positions.length - 1)),
              ),
              SizedBox(
                width: 66,
                child: Center(
                  child: Text(
                    _ply == 0
                        ? 'Início'
                        : '${((_ply + 1) ~/ 2)}${_ply.isOdd ? '.' : '…'} ${currentPos.san ?? ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              _NavBtn(
                icon: Icons.chevron_right,
                onTap: () =>
                    setState(() => _ply = (_ply + 1).clamp(0, _positions.length - 1)),
              ),
              _NavBtn(
                icon: Icons.last_page,
                onTap: () => setState(() => _ply = _positions.length - 1),
              ),
              _NavBtn(
                icon: Icons.swap_vert,
                onTap: () => setState(() => _flipped = !_flipped),
              ),
            ],
          ),
          if (!_game.analyzed) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: ChessLabColors.ink,
                  foregroundColor: ChessLabColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _runAnalysis,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  widget.credits > 0
                      ? 'Analisar partida (1 crédito)'
                      : 'Sem créditos — Ver desafios',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          if (currentAnalysis != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ChessLabColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ChessLabColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: ChessLabColors.accentSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      size: 20,
                      color: ChessLabColors.ink,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${((currentAnalysis.ply + 1) ~/ 2)}${currentAnalysis.ply.isOdd ? '. ' : '… '}${currentAnalysis.san}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: ChessLabColors.muted,
                          ),
                        ),
                        Text(
                          classificationLabel(currentAnalysis.classification),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _formatEval(currentAnalysis.evalAfterCp),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),
          MoveStrip(
            movesSan: _game.movesSan,
            currentPly: _ply,
            getClassification: (i) =>
                _game.analysis?[i].classification ?? MoveClassification.book,
            onSelectPly: (selected) => setState(() => _ply = selected),
          ),
          if (_game.analyzed &&
              _game.analysis != null &&
              _game.analysis!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ChessLabColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ChessLabColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'AVALIAÇÃO',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.3,
                          color: ChessLabColors.muted,
                        ),
                      ),
                      Text(
                        currentAnalysis != null
                            ? _formatEval(currentAnalysis.evalAfterCp)
                            : '0.00',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 100,
                    child: LineChart(
                      LineChartData(
                        minY: -800,
                        maxY: 800,
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: List.generate(
                              _game.analysis!.length,
                              (i) => FlSpot(
                                (i + 1).toDouble(),
                                _game.analysis![i].evalAfterCp
                                    .clamp(-800, 800)
                                    .toDouble(),
                              ),
                            ),
                            isCurved: true,
                            color: ChessLabColors.accent,
                            barWidth: 2.5,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color:
                                  ChessLabColors.accent.withValues(alpha: 0.22),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ChessLabColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ChessLabColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'RESUMO',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: ChessLabColors.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _AccBox(
                          value: (_game.accuracyUser ?? 0).toStringAsFixed(1),
                          label: 'Sua precisão',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _AccBox(
                          value: (_game.userColor == UserColor.white
                                  ? (_game.accuracyBlack ?? 0)
                                  : (_game.accuracyWhite ?? 0))
                              .toStringAsFixed(1),
                          label: 'Adversário',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    children: [
                      Text('${counts[MoveClassification.brilliant]} brilhante(s)',
                          style: const TextStyle(fontSize: 11)),
                      Text(
                          '${(counts[MoveClassification.best] ?? 0) + (counts[MoveClassification.great] ?? 0)} melhores',
                          style: const TextStyle(fontSize: 11)),
                      Text('${counts[MoveClassification.good]} bons',
                          style: const TextStyle(fontSize: 11)),
                      Text('${counts[MoveClassification.inaccuracy]} imprecisões',
                          style: const TextStyle(fontSize: 11)),
                      Text('${counts[MoveClassification.error]} erros',
                          style: const TextStyle(fontSize: 11)),
                      Text('${counts[MoveClassification.blunder]} capivaradas',
                          style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _NavBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: ChessLabColors.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: ChessLabColors.border),
        ),
        child: Icon(icon, size: 20, color: ChessLabColors.ink),
      ),
    );
  }
}

class _AccBox extends StatelessWidget {
  final String value;
  final String label;

  const _AccBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ChessLabColors.subtle,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value.replaceAll('.', ','),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: ChessLabColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
