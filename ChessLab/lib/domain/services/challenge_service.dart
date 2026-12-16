import 'dart:convert';
import 'dart:math';

import '../models/models.dart';

class ChallengeTemplate {
  final String id;
  final String level;
  final String type;
  final String title;
  final String description;
  final Map<String, dynamic> params;
  final int target;
  final int reward;
  final ChallengeStudy? study;

  const ChallengeTemplate({
    required this.id,
    required this.level,
    required this.type,
    required this.title,
    required this.description,
    required this.params,
    required this.target,
    required this.reward,
    this.study,
  });

  factory ChallengeTemplate.fromJson(Map<String, dynamic> json) {
    return ChallengeTemplate(
      id: json['id'] as String,
      level: json['level'] as String,
      type: json['type'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      params: Map<String, dynamic>.from(json['params'] as Map),
      target: json['target'] as int,
      reward: json['reward'] as int,
      study: json['study'] != null
          ? ChallengeStudy.fromJson(
              Map<String, dynamic>.from(json['study'] as Map),
            )
          : null,
    );
  }
}

class ChallengeProgressDelta {
  final ChallengeRecord challenge;
  final int delta;

  const ChallengeProgressDelta({required this.challenge, required this.delta});
}

class ChallengeEvaluationResult {
  final List<ChallengeRecord> challenges;
  final Map<String, Set<String>> challengeGames;
  final List<ChallengeProgressDelta> progressed;
  final List<ChallengeRecord> newlyCompleted;

  const ChallengeEvaluationResult({
    required this.challenges,
    required this.challengeGames,
    required this.progressed,
    required this.newlyCompleted,
  });
}

class ChallengeService {
  static String getMonthKey([DateTime? date]) {
    final d = date ?? DateTime.now();
    final m = d.month.toString().padLeft(2, '0');
    return '${d.year}-$m';
  }

  static String formatMonthLabel(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    const months = [
      'JANEIRO',
      'FEVEREIRO',
      'MARÇO',
      'ABRIL',
      'MAIO',
      'JUNHO',
      'JULHO',
      'AGOSTO',
      'SETEMBRO',
      'OUTUBRO',
      'NOVEMBRO',
      'DEZEMBRO',
    ];
    final idx = (int.tryParse(parts[1]) ?? 1).clamp(1, 12) - 1;
    return '${months[idx]} ${parts[0]}';
  }

  static List<ChallengeTemplate> parseTemplates(String rawJson) {
    final list = jsonDecode(rawJson) as List<dynamic>;
    return list
        .map((e) => ChallengeTemplate.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static int _seedFromMonth(String monthKey) {
    var h = 2166136261;
    for (final code in monthKey.codeUnits) {
      h ^= code;
      h = (h * 16777619) & 0x7fffffff;
    }
    return h;
  }

  static List<ChallengeTemplate> _pickTemplates(
    List<ChallengeTemplate> pool,
    int count,
    Random rand,
    Set<String> avoidIds,
  ) {
    final preferred = pool.where((t) => !avoidIds.contains(t.id)).toList();
    final source = preferred.length >= count ? preferred : List<ChallengeTemplate>.from(pool);
    source.shuffle(rand);
    return source.take(count).toList();
  }

  /// Gera 5 desafios determinísticos por mês: 2 fáceis, 1 médio, 2 difíceis (10 créditos).
  static List<ChallengeRecord> generateMonthlyChallenges(
    String monthKey,
    List<ChallengeTemplate> templates, [
    List<String> previousTemplateIds = const [],
  ]) {
    final rand = Random(_seedFromMonth(monthKey));
    final avoid = previousTemplateIds.toSet();

    final easy = _pickTemplates(
      templates.where((t) => t.level == 'Fácil').toList(),
      2,
      rand,
      avoid,
    );
    final medium = _pickTemplates(
      templates.where((t) => t.level == 'Médio').toList(),
      1,
      rand,
      avoid,
    );
    final hard = _pickTemplates(
      templates.where((t) => t.level == 'Difícil').toList(),
      2,
      rand,
      avoid,
    );

    return [...easy, ...medium, ...hard]
        .map(
          (tpl) => ChallengeRecord(
            id: '${monthKey}_${tpl.id}',
            monthKey: monthKey,
            templateId: tpl.id,
            type: tpl.type,
            title: tpl.title,
            description: tpl.description,
            level: tpl.level,
            params: tpl.params,
            target: tpl.target,
            progress: 0,
            reward: tpl.reward,
            status: 'active',
            study: tpl.study,
          ),
        )
        .toList();
  }

  static bool _startsWithMoves(List<String> movesSan, List<String> prefix) {
    if (prefix.isEmpty || movesSan.length < prefix.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      if (movesSan[i] != prefix[i]) return false;
    }
    return true;
  }

  static bool _userCastledKingsideBefore(GameRecord game, int maxMoveNumber) {
    final maxPly = min(game.movesSan.length, maxMoveNumber * 2);
    final startIdx = game.userColor == UserColor.white ? 0 : 1;
    for (var i = startIdx; i < maxPly; i += 2) {
      if (game.movesSan[i] == 'O-O') return true;
    }
    return false;
  }

  static bool _gameMatches(GameRecord game, ChallengeRecord challenge) {
    final params = challenge.params;
    switch (challenge.type) {
      case 'play_opening':
        return game.openingId == params['openingId'];
      case 'play_opening_as_color':
        final color =
            params['color'] == 'black' ? UserColor.black : UserColor.white;
        return game.openingId == params['openingId'] && game.userColor == color;
      case 'play_move_sequence':
        final moves = List<String>.from((params['moves'] as List?) ?? const []);
        return _startsWithMoves(game.movesSan, moves);
      case 'combo_same_game':
        final openingId = params['openingId'] as String?;
        final castleBefore = (params['castleBeforeMove'] as int?) ?? 10;
        return game.openingId == openingId &&
            _userCastledKingsideBefore(game, castleBefore);
      case 'streak':
        return game.openingId == params['openingId'];
      case 'analyze_games':
        return game.analyzed;
      default:
        return false;
    }
  }

  /// Avalia automaticamente todos os desafios ativos do mês sem duplicar partidas.
  static ChallengeEvaluationResult evaluateChallenges({
    required List<ChallengeRecord> challenges,
    required Map<String, Set<String>> challengeGames,
    required List<GameRecord> allGames,
    String? monthKey,
  }) {
    final currentMonth = monthKey ?? getMonthKey();
    final updatedMap = <String, Set<String>>{
      for (final e in challengeGames.entries) e.key: Set<String>.from(e.value),
    };
    final progressed = <ChallengeProgressDelta>[];
    final newlyCompleted = <ChallengeRecord>[];

    final monthGames = allGames
        .where((g) => g.playedAt.startsWith(currentMonth))
        .toList()
      ..sort((a, b) {
        final cmp = a.playedAt.compareTo(b.playedAt);
        return cmp != 0 ? cmp : a.importedAt.compareTo(b.importedAt);
      });

    final nextChallenges = challenges.map((challenge) {
      if (challenge.status != 'active' || challenge.monthKey != currentMonth) {
        return challenge;
      }

      if (challenge.type == 'streak') {
        var currentStreak = 0;
        var maxStreak = 0;
        for (final game in monthGames) {
          if (_gameMatches(game, challenge)) {
            currentStreak++;
            if (currentStreak > maxStreak) maxStreak = currentStreak;
          } else {
            currentStreak = 0;
          }
        }
        final nextProgress = min(
          challenge.target,
          max(challenge.progress, maxStreak),
        );
        final delta = nextProgress - challenge.progress;
        final completed = nextProgress >= challenge.target;
        final updated = challenge.copyWith(
          progress: nextProgress,
          status: completed ? 'completed' : 'active',
        );
        if (delta > 0) {
          progressed.add(ChallengeProgressDelta(challenge: updated, delta: delta));
        }
        if (completed) newlyCompleted.add(updated);
        return updated;
      }

      final counted = updatedMap.putIfAbsent(challenge.id, () => <String>{});
      var added = 0;
      for (final game in monthGames) {
        if (counted.contains(game.id)) continue;
        if (_gameMatches(game, challenge)) {
          counted.add(game.id);
          added++;
        }
      }

      if (added == 0) return challenge;

      final nextProgress = min(challenge.target, counted.length);
      final delta = nextProgress - challenge.progress;
      final completed = nextProgress >= challenge.target;
      final updated = challenge.copyWith(
        progress: nextProgress,
        status: completed ? 'completed' : 'active',
      );
      if (delta > 0) {
        progressed.add(ChallengeProgressDelta(challenge: updated, delta: delta));
      }
      if (completed) newlyCompleted.add(updated);
      return updated;
    }).toList();

    return ChallengeEvaluationResult(
      challenges: nextChallenges,
      challengeGames: updatedMap,
      progressed: progressed,
      newlyCompleted: newlyCompleted,
    );
  }
}
