import 'package:chesslab/domain/models/models.dart';
import 'package:chesslab/domain/services/challenge_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _templates = [
  ChallengeTemplate(
    id: 'easy1',
    level: 'Fácil',
    type: 'play_opening',
    title: 'Italiana',
    description: 'Jogue Italiana',
    params: {'openingId': 'italian'},
    target: 2,
    reward: 1,
  ),
  ChallengeTemplate(
    id: 'easy2',
    level: 'Fácil',
    type: 'analyze_games',
    title: 'Analisar',
    description: 'Analise 3 partidas',
    params: {},
    target: 3,
    reward: 1,
  ),
  ChallengeTemplate(
    id: 'med1',
    level: 'Médio',
    type: 'play_move_sequence',
    title: 'Gambito',
    description: '1.e4 e5 2.f4',
    params: {
      'moves': ['e4', 'e5', 'f4'],
    },
    target: 2,
    reward: 2,
  ),
  ChallengeTemplate(
    id: 'hard1',
    level: 'Difícil',
    type: 'combo_same_game',
    title: 'Combo',
    description: 'Italiana + roque',
    params: {'openingId': 'italian', 'castleBeforeMove': 10},
    target: 1,
    reward: 3,
  ),
  ChallengeTemplate(
    id: 'hard2',
    level: 'Difícil',
    type: 'streak',
    title: 'Sequência',
    description: '3 seguidas',
    params: {'openingId': 'italian'},
    target: 3,
    reward: 3,
  ),
];

void main() {
  group('ChallengeService', () {
    test('gera 5 desafios determinísticos totalizando 10 créditos', () {
      final c1 = ChallengeService.generateMonthlyChallenges('2026-12', _templates);
      final c2 = ChallengeService.generateMonthlyChallenges('2026-12', _templates);
      expect(c1.length, 5);
      expect(c1.map((c) => c.id).toList(), c2.map((c) => c.id).toList());
      final totalReward = c1.fold<int>(0, (s, c) => s + c.reward);
      expect(totalReward, 10);
    });

    test('não conta a mesma partida duas vezes no mesmo desafio', () {
      final challenges =
          ChallengeService.generateMonthlyChallenges('2026-12', _templates);
      final target = challenges.firstWhere((c) => c.type == 'play_opening');
      const game = GameRecord(
        id: 'hash-1',
        white: 'u',
        black: 'opp',
        userColor: UserColor.white,
        result: '1-0',
        playedAt: '2026-12-10',
        eco: 'C50',
        openingId: 'italian',
        openingName: 'Abertura Italiana',
        pgn: '',
        movesSan: ['e4', 'e5', 'Nf3', 'Nc6', 'Bc4', 'Bc5', 'O-O'],
        importedAt: '2026-12-10T10:00:00Z',
        analyzed: false,
      );

      final first = ChallengeService.evaluateChallenges(
        challenges: challenges,
        challengeGames: const {},
        allGames: const [game],
        monthKey: '2026-12',
      );
      expect(
        first.challenges.firstWhere((c) => c.id == target.id).progress,
        1,
      );

      final second = ChallengeService.evaluateChallenges(
        challenges: first.challenges,
        challengeGames: first.challengeGames,
        allGames: const [game],
        monthKey: '2026-12',
      );
      expect(
        second.challenges.firstWhere((c) => c.id == target.id).progress,
        1,
      );
    });
  });
}
