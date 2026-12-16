import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/models/models.dart';
import '../../domain/services/challenge_service.dart';
import 'challenge_detail_screen.dart';

class ChallengesScreen extends StatelessWidget {
  final List<ChallengeRecord> challenges;
  final int credits;
  final VoidCallback onGoImport;

  const ChallengesScreen({
    super.key,
    required this.challenges,
    required this.credits,
    required this.onGoImport,
  });

  @override
  Widget build(BuildContext context) {
    final currentMonth = ChallengeService.getMonthKey();
    final monthChallenges =
        challenges.where((c) => c.monthKey == currentMonth).toList();
    final active =
        monthChallenges.where((c) => c.status == 'active').toList();
    final completed =
        monthChallenges.where((c) => c.status == 'completed').toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChessLabColors.background,
        elevation: 0,
        toolbarHeight: 78,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ChallengeService.formatMonthLabel(currentMonth),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: ChessLabColors.muted,
              ),
            ),
            const Text(
              'Desafios',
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
          Container(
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
                  '$credits',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: ChessLabColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Seu saldo',
                      style: TextStyle(
                        fontSize: 11,
                        color: ChessLabColors.surface,
                      ),
                    ),
                    Text(
                      '$credits',
                      style: const TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.5,
                        color: ChessLabColors.surface,
                      ),
                    ),
                    Text(
                      'créditos disponíveis',
                      style: TextStyle(
                        fontSize: 10,
                        color: ChessLabColors.surface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
                const Icon(
                  Icons.monetization_on_outlined,
                  size: 46,
                  color: ChessLabColors.surface,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seu mês',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: ChessLabColors.ink,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Toque em um desafio para ver a posição e quando usar.',
                      style: TextStyle(
                        fontSize: 11,
                        color: ChessLabColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: ChessLabColors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${completed.length}/${monthChallenges.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ChessLabColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...active.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ChallengeCard(
                challenge: c,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChallengeDetailScreen(
                      challenge: c,
                      onImport: () {
                        Navigator.of(context).pop();
                        onGoImport();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (completed.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Concluídos',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ChessLabColors.ink,
                  ),
                ),
                Text(
                  '${completed.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: ChessLabColors.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...completed.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CompletedChallengeCard(
                  challenge: c,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ChallengeDetailScreen(
                        challenge: c,
                        onImport: () {
                          Navigator.of(context).pop();
                          onGoImport();
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  final ChallengeRecord challenge;
  final VoidCallback onTap;

  const _ChallengeCard({required this.challenge, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ratio = (challenge.progress / challenge.target).clamp(0.0, 1.0);

    return Material(
      color: ChessLabColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ChessLabColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _LevelBadge(level: challenge.level),
                  Row(
                    children: [
                      Text(
                        '+${challenge.reward}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ChessLabColors.accent,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.monetization_on_outlined,
                        size: 15,
                        color: ChessLabColors.accent,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                challenge.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ChessLabColors.ink,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                challenge.description,
                style: const TextStyle(
                  fontSize: 12,
                  color: ChessLabColors.muted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        backgroundColor: ChessLabColors.subtle,
                        color: ChessLabColors.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${challenge.progress}/${challenge.target}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: ChessLabColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.only(top: 10),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: ChessLabColors.border),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ver ilustração da posição e importância',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ChessLabColors.accent,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: ChessLabColors.accent,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletedChallengeCard extends StatelessWidget {
  final ChallengeRecord challenge;
  final VoidCallback onTap;

  const _CompletedChallengeCard({
    required this.challenge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.85,
      child: Material(
        color: ChessLabColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ChessLabColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: ChessLabColors.accent,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.check,
                    color: ChessLabColors.surface,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _LevelBadge(level: challenge.level),
                      const SizedBox(height: 6),
                      Text(
                        challenge.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: ChessLabColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '+${challenge.reward} crédito(s) recebidos · Toque para revisar',
                        style: const TextStyle(
                          fontSize: 11,
                          color: ChessLabColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: ChessLabColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  final String level;

  const _LevelBadge({required this.level});

  @override
  Widget build(BuildContext context) {
    final isHard = level == 'Difícil';
    final isMedium = level == 'Médio';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isHard
            ? ChessLabColors.ink
            : isMedium
                ? ChessLabColors.accentSoft
                : ChessLabColors.subtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        level.toUpperCase(),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: isHard
              ? ChessLabColors.surface
              : isMedium
                  ? ChessLabColors.ink
                  : ChessLabColors.muted,
        ),
      ),
    );
  }
}
