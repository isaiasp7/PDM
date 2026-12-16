import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/models/models.dart';

class GamesScreen extends StatefulWidget {
  final List<GameRecord> games;
  final int credits;
  final VoidCallback onImport;
  final VoidCallback onImportSample;
  final ValueChanged<GameRecord> onReview;
  final ValueChanged<GameRecord> onAnalyze;
  final VoidCallback onGoChallenges;

  const GamesScreen({
    super.key,
    required this.games,
    required this.credits,
    required this.onImport,
    required this.onImportSample,
    required this.onReview,
    required this.onAnalyze,
    required this.onGoChallenges,
  });

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  String _filter = 'all'; // all | analyzed | pending
  bool _showFilters = false;

  @override
  Widget build(BuildContext context) {
    final filtered = widget.games.where((g) {
      if (_filter == 'analyzed') return g.analyzed;
      if (_filter == 'pending') return !g.analyzed;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChessLabColors.background,
        elevation: 0,
        toolbarHeight: 78,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SUA BIBLIOTECA',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: ChessLabColors.muted,
              ),
            ),
            Text(
              'Partidas',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                color: ChessLabColors.ink,
              ),
            ),
          ],
        ),
        actions: [
          GestureDetector(
            onTap: widget.onGoChallenges,
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: ChessLabColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: ChessLabColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.monetization_on_outlined,
                    size: 18,
                    color: ChessLabColors.ink,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${widget.credits}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ChessLabColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: ChessLabColors.ink,
        foregroundColor: ChessLabColors.surface,
        onPressed: widget.onImport,
        icon: const Icon(Icons.add),
        label: const Text(
          'Importar',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recentes (${filtered.length})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ChessLabColors.ink,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _showFilters = !_showFilters),
                child: const Text(
                  'Filtrar',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ChessLabColors.muted,
                  ),
                ),
              ),
            ],
          ),
          if (_showFilters) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                _FilterChip(
                  label: 'Todas',
                  selected: _filter == 'all',
                  onTap: () => setState(() => _filter = 'all'),
                ),
                _FilterChip(
                  label: 'Analisadas',
                  selected: _filter == 'analyzed',
                  onTap: () => setState(() => _filter = 'analyzed'),
                ),
                _FilterChip(
                  label: 'Não analisadas',
                  selected: _filter == 'pending',
                  onTap: () => setState(() => _filter = 'pending'),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (filtered.isEmpty)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
              decoration: BoxDecoration(
                color: ChessLabColors.surface.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: ChessLabColors.border),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.library_books_outlined,
                    size: 34,
                    color: ChessLabColors.muted,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Nenhuma partida ainda',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: ChessLabColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Exporte um PGN no chess.com e importe aqui para revisar e analisar seus lances.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: ChessLabColors.muted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ChessLabColors.ink,
                        foregroundColor: ChessLabColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: widget.onImport,
                      icon: const Icon(Icons.add),
                      label: const Text(
                        'Importar PGN',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (widget.games.isEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: ChessLabColors.ink,
                          side: const BorderSide(color: ChessLabColors.border),
                          backgroundColor: ChessLabColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: widget.onImportSample,
                        child: const Text(
                          'Carregar partida de exemplo',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            ...filtered.map(
              (game) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _GameCard(
                  game: game,
                  credits: widget.credits,
                  onReview: () => widget.onReview(game),
                  onAnalyze: () => widget.credits > 0
                      ? widget.onAnalyze(game)
                      : widget.onGoChallenges(),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: ChessLabColors.border),
                bottom: BorderSide(color: ChessLabColors.border),
              ),
            ),
            child: const Row(
              children: [
                Text(
                  '01',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -1,
                    color: ChessLabColors.ink,
                  ),
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Uma partida por vez.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ChessLabColors.ink,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Revisar devagar faz os padrões aparecerem.',
                        style: TextStyle(
                          fontSize: 11,
                          color: ChessLabColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? ChessLabColors.ink : ChessLabColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? ChessLabColors.ink : ChessLabColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: selected ? ChessLabColors.surface : ChessLabColors.muted,
          ),
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  final GameRecord game;
  final int credits;
  final VoidCallback onReview;
  final VoidCallback onAnalyze;

  const _GameCard({
    required this.game,
    required this.credits,
    required this.onReview,
    required this.onAnalyze,
  });

  @override
  Widget build(BuildContext context) {
    final outcome = game.outcomeLabel;
    final isWin = outcome == 'V';
    final colorLabel =
        game.userColor == UserColor.white ? 'Brancas' : 'Pretas';

    return Material(
      color: ChessLabColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onReview,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ChessLabColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isWin ? ChessLabColors.accent : ChessLabColors.subtle,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  outcome,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color:
                        isWin ? ChessLabColors.surface : ChessLabColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            game.opponentName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: ChessLabColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          colorLabel,
                          style: const TextStyle(
                            fontSize: 10,
                            color: ChessLabColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${game.openingName}  ${game.eco}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: ChessLabColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${game.playedAt} · ${(game.movesSan.length / 2).ceil()} lances',
                      style: const TextStyle(
                        fontSize: 9,
                        color: ChessLabColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (game.analyzed)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: ChessLabColors.accentSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check,
                        size: 14,
                        color: ChessLabColors.ink,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${(game.accuracyUser ?? 0).round()}%',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: ChessLabColors.ink,
                        ),
                      ),
                    ],
                  ),
                )
              else
                GestureDetector(
                  onTap: onAnalyze,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: ChessLabColors.ink,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: credits > 0
                        ? Row(
                            children: [
                              const Text(
                                'Analisar ',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: ChessLabColors.surface,
                                ),
                              ),
                              Container(
                                width: 17,
                                height: 17,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: ChessLabColors.accent,
                                  shape: BoxShape.circle,
                                ),
                                child: const Text(
                                  '1',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: ChessLabColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : const Text(
                            'Sem créditos',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: ChessLabColors.surface,
                            ),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
