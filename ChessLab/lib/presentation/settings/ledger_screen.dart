import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/models/models.dart';

class LedgerScreen extends StatelessWidget {
  final int credits;
  final List<CreditEntry> entries;

  const LedgerScreen({
    super.key,
    required this.credits,
    required this.entries,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChessLabColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: ChessLabColors.ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CRÉDITOS',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: ChessLabColors.muted,
              ),
            ),
            Text(
              'Extrato',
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
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
            decoration: BoxDecoration(
              color: ChessLabColors.ink,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                const Text(
                  'Saldo atual',
                  style: TextStyle(
                    fontSize: 11,
                    color: ChessLabColors.surface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$credits créditos',
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: ChessLabColors.surface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Movimentações',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${entries.length}',
                style: const TextStyle(
                  fontSize: 12,
                  color: ChessLabColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: ChessLabColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ChessLabColors.border),
            ),
            child: Column(
              children: List.generate(entries.length, (i) {
                final entry = entries[i];
                final isGain = entry.delta >= 0;
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    border: i < entries.length - 1
                        ? const Border(
                            bottom: BorderSide(color: ChessLabColors.border),
                          )
                        : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isGain
                              ? ChessLabColors.accent
                              : ChessLabColors.subtle,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Text(
                          isGain ? '+' : '−',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isGain
                                ? ChessLabColors.surface
                                : ChessLabColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.reason,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              entry.createdAt.substring(0, 10),
                              style: const TextStyle(
                                fontSize: 10,
                                color: ChessLabColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        isGain ? '+${entry.delta}' : '−${entry.delta.abs()}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isGain
                              ? ChessLabColors.accent
                              : ChessLabColors.ink,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ChessLabColors.accentSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                Icon(Icons.monetization_on_outlined, color: ChessLabColors.ink),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Analisar uma partida nova custa 1 crédito. Reabrir uma análise já salva é sempre grátis.',
                    style: TextStyle(fontSize: 11, color: ChessLabColors.muted),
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
