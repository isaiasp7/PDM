import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/models/models.dart';

class OpeningsScreen extends StatelessWidget {
  final List<GameRecord> games;

  const OpeningsScreen({super.key, required this.games});

  @override
  Widget build(BuildContext context) {
    final statsMap = <String, _OpeningStat>{};
    var totalWins = 0;

    for (final g in games) {
      final outcome = g.outcomeLabel;
      if (outcome == 'V') totalWins++;

      final existing = statsMap[g.openingName] ??
          _OpeningStat(name: g.openingName, eco: g.eco);
      existing.count++;
      if (outcome == 'V') existing.wins++;
      if (outcome == 'D') existing.losses++;
      if (g.analyzed && g.analysis != null) {
        existing.errors += g.analysis!
            .where(
              (m) =>
                  m.color == g.userColor &&
                  (m.classification == MoveClassification.error ||
                      m.classification == MoveClassification.blunder),
            )
            .length;
      }
      statsMap[g.openingName] = existing;
    }

    final sorted = statsMap.values.toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    final winPct =
        games.isNotEmpty ? ((totalWins / games.length) * 100).round() : 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChessLabColors.background,
        elevation: 0,
        toolbarHeight: 78,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SEU REPERTÓRIO',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: ChessLabColors.muted,
              ),
            ),
            Text(
              'Aberturas',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                color: ChessLabColors.ink,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: ChessLabColors.ink,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SUAS ${games.length} PARTIDAS',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                    color: ChessLabColors.surface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$winPct%',
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.5,
                        height: 1,
                        color: ChessLabColors.surface,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'de aproveitamento nas aberturas jogadas.',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.4,
                          color: ChessLabColors.surface.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Mais jogadas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ChessLabColors.ink,
                ),
              ),
              Text(
                '${games.length} partidas',
                style: const TextStyle(
                  fontSize: 12,
                  color: ChessLabColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
              decoration: BoxDecoration(
                color: ChessLabColors.surface.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: ChessLabColors.border),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.menu_book_outlined,
                    size: 32,
                    color: ChessLabColors.muted,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Sem estatísticas ainda',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Importe partidas na aba Partidas para acompanhar seu desempenho por abertura.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: ChessLabColors.muted,
                    ),
                  ),
                ],
              ),
            )
          else
            ...List.generate(sorted.length, (idx) {
              final item = sorted[idx];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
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
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  item.eco,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: ChessLabColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${item.count}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Row(
                          children: [
                            if (item.wins > 0)
                              Expanded(
                                flex: item.wins,
                                child: Container(
                                  height: 6,
                                  color: ChessLabColors.accent,
                                ),
                              ),
                            if (item.losses > 0)
                              Expanded(
                                flex: item.losses,
                                child: Container(
                                  height: 6,
                                  color: ChessLabColors.ink
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                            if (item.count - item.wins - item.losses > 0)
                              Expanded(
                                flex: item.count - item.wins - item.losses,
                                child: Container(
                                  height: 6,
                                  color: ChessLabColors.subtle,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${item.wins} vitórias  ·  ${item.losses} derrotas  ·  ${item.errors} erros',
                        style: const TextStyle(
                          fontSize: 10,
                          color: ChessLabColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _OpeningStat {
  final String name;
  final String eco;
  int count = 0;
  int wins = 0;
  int losses = 0;
  int errors = 0;

  _OpeningStat({required this.name, required this.eco});
}
