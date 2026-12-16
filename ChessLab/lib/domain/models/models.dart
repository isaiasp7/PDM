enum UserColor { white, black }

enum MoveClassification {
  book,
  brilliant,
  best,
  great,
  good,
  inaccuracy,
  error,
  blunder,
}

String classificationLabel(MoveClassification c) {
  switch (c) {
    case MoveClassification.book:
      return 'Livro';
    case MoveClassification.brilliant:
      return 'Brilhante';
    case MoveClassification.best:
      return 'Melhor';
    case MoveClassification.great:
      return 'Ótimo';
    case MoveClassification.good:
      return 'Bom';
    case MoveClassification.inaccuracy:
      return 'Imprecisão';
    case MoveClassification.error:
      return 'Erro';
    case MoveClassification.blunder:
      return 'Capivarada';
  }
}

class OpeningDef {
  final String id;
  final String name;
  final String eco;
  final String color;
  final List<String> moves;

  const OpeningDef({
    required this.id,
    required this.name,
    required this.eco,
    required this.color,
    required this.moves,
  });

  factory OpeningDef.fromJson(Map<String, dynamic> json) {
    return OpeningDef(
      id: json['id'] as String,
      name: json['name'] as String,
      eco: json['eco'] as String,
      color: json['color'] as String,
      moves: List<String>.from(json['moves'] as List),
    );
  }
}

class MoveAnalysis {
  final int ply;
  final String san;
  final String uci;
  final String from;
  final String to;
  final UserColor color;
  final String fenBefore;
  final String fenAfter;
  final int evalBeforeCp;
  final int evalAfterCp;
  final String bestUci;
  final MoveClassification classification;
  final double winLoss;

  const MoveAnalysis({
    required this.ply,
    required this.san,
    required this.uci,
    required this.from,
    required this.to,
    required this.color,
    required this.fenBefore,
    required this.fenAfter,
    required this.evalBeforeCp,
    required this.evalAfterCp,
    required this.bestUci,
    required this.classification,
    required this.winLoss,
  });

  Map<String, dynamic> toMap(String gameId) => {
        'game_id': gameId,
        'ply': ply,
        'san': san,
        'uci': uci,
        'from_sq': from,
        'to_sq': to,
        'color': color == UserColor.white ? 'w' : 'b',
        'fen_before': fenBefore,
        'fen_after': fenAfter,
        'eval_before_cp': evalBeforeCp,
        'eval_after_cp': evalAfterCp,
        'best_uci': bestUci,
        'classification': classification.name,
        'win_loss': winLoss,
      };

  factory MoveAnalysis.fromMap(Map<String, dynamic> map) {
    return MoveAnalysis(
      ply: map['ply'] as int,
      san: map['san'] as String,
      uci: map['uci'] as String,
      from: (map['from_sq'] as String?) ?? '',
      to: (map['to_sq'] as String?) ?? '',
      color: map['color'] == 'b' ? UserColor.black : UserColor.white,
      fenBefore: map['fen_before'] as String,
      fenAfter: map['fen_after'] as String,
      evalBeforeCp: map['eval_before_cp'] as int,
      evalAfterCp: map['eval_after_cp'] as int,
      bestUci: map['best_uci'] as String,
      classification: MoveClassification.values.firstWhere(
        (e) => e.name == map['classification'],
        orElse: () => MoveClassification.good,
      ),
      winLoss: (map['win_loss'] as num).toDouble(),
    );
  }
}

class GameRecord {
  final String id;
  final String white;
  final String black;
  final String? whiteElo;
  final String? blackElo;
  final UserColor userColor;
  final String result;
  final String playedAt;
  final String eco;
  final String openingId;
  final String openingName;
  final String pgn;
  final List<String> movesSan;
  final String importedAt;
  final bool analyzed;
  final double? accuracyWhite;
  final double? accuracyBlack;
  final double? accuracyUser;
  final List<MoveAnalysis>? analysis;

  const GameRecord({
    required this.id,
    required this.white,
    required this.black,
    this.whiteElo,
    this.blackElo,
    required this.userColor,
    required this.result,
    required this.playedAt,
    required this.eco,
    required this.openingId,
    required this.openingName,
    required this.pgn,
    required this.movesSan,
    required this.importedAt,
    required this.analyzed,
    this.accuracyWhite,
    this.accuracyBlack,
    this.accuracyUser,
    this.analysis,
  });

  String get opponentName => userColor == UserColor.white ? black : white;

  String get outcomeLabel {
    if (result == '1/2-1/2') return 'E';
    if (result == '1-0') return userColor == UserColor.white ? 'V' : 'D';
    if (result == '0-1') return userColor == UserColor.black ? 'V' : 'D';
    return 'E';
  }

  GameRecord copyWith({
    UserColor? userColor,
    bool? analyzed,
    double? accuracyWhite,
    double? accuracyBlack,
    double? accuracyUser,
    List<MoveAnalysis>? analysis,
  }) {
    return GameRecord(
      id: id,
      white: white,
      black: black,
      whiteElo: whiteElo,
      blackElo: blackElo,
      userColor: userColor ?? this.userColor,
      result: result,
      playedAt: playedAt,
      eco: eco,
      openingId: openingId,
      openingName: openingName,
      pgn: pgn,
      movesSan: movesSan,
      importedAt: importedAt,
      analyzed: analyzed ?? this.analyzed,
      accuracyWhite: accuracyWhite ?? this.accuracyWhite,
      accuracyBlack: accuracyBlack ?? this.accuracyBlack,
      accuracyUser: accuracyUser ?? this.accuracyUser,
      analysis: analysis ?? this.analysis,
    );
  }
}

class ChallengeStudy {
  final List<String> moves;
  final UserColor orientation;
  final String importance;
  final String whenToUse;
  final String keyIdea;

  const ChallengeStudy({
    required this.moves,
    required this.orientation,
    required this.importance,
    required this.whenToUse,
    required this.keyIdea,
  });

  factory ChallengeStudy.fromJson(Map<String, dynamic> json) {
    return ChallengeStudy(
      moves: List<String>.from(json['moves'] as List),
      orientation: json['orientation'] == 'b' ? UserColor.black : UserColor.white,
      importance: json['importance'] as String,
      whenToUse: json['whenToUse'] as String,
      keyIdea: json['keyIdea'] as String,
    );
  }
}

class ChallengeRecord {
  final String id;
  final String monthKey;
  final String templateId;
  final String type;
  final String title;
  final String description;
  final String level;
  final Map<String, dynamic> params;
  final int target;
  final int progress;
  final int reward;
  final String status; // active | completed | expired
  final ChallengeStudy? study;

  const ChallengeRecord({
    required this.id,
    required this.monthKey,
    required this.templateId,
    required this.type,
    required this.title,
    required this.description,
    required this.level,
    required this.params,
    required this.target,
    required this.progress,
    required this.reward,
    required this.status,
    this.study,
  });

  ChallengeRecord copyWith({
    int? progress,
    String? status,
  }) {
    return ChallengeRecord(
      id: id,
      monthKey: monthKey,
      templateId: templateId,
      type: type,
      title: title,
      description: description,
      level: level,
      params: params,
      target: target,
      progress: progress ?? this.progress,
      reward: reward,
      status: status ?? this.status,
      study: study,
    );
  }
}

class CreditEntry {
  final String id;
  final int delta;
  final String reason;
  final String? refId;
  final String createdAt;

  const CreditEntry({
    required this.id,
    required this.delta,
    required this.reason,
    this.refId,
    required this.createdAt,
  });
}
