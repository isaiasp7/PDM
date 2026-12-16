import 'package:dartchess/dartchess.dart';

import '../models/models.dart';
import 'engine_service.dart';
import 'move_classifier.dart';
import 'opening_detector.dart';

class AnalysisProgress {
  final int currentPly;
  final int totalPlies;

  const AnalysisProgress({
    required this.currentPly,
    required this.totalPlies,
  });
}

class AnalysisCancelledException implements Exception {}

class AnalysisService {
  static Future<GameRecord> analyzeGame({
    required GameRecord game,
    required int engineDepth,
    required List<OpeningDef> openings,
    void Function(AnalysisProgress progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final totalPlies = game.movesSan.length;
    final opening = OpeningDetector.detect(
      game.movesSan,
      openings,
      ecoHeader: game.eco,
    );

    Position pos = Chess.initial;
    final steps = <({
      int ply,
      String san,
      String uci,
      String from,
      String to,
      UserColor color,
      String fenBefore,
      String fenAfter,
    })>[];

    for (var i = 0; i < totalPlies; i++) {
      final san = game.movesSan[i];
      final fenBefore = pos.fen;
      final move = pos.parseSan(san);
      if (move == null) break;
      final mover =
          pos.turn == Side.white ? UserColor.white : UserColor.black;
      pos = pos.play(move);
      final fenAfter = pos.fen;
      final fromSq = move is NormalMove ? move.from.name : '';
      final toSq = move is NormalMove ? move.to.name : '';

      steps.add((
        ply: i + 1,
        san: san,
        uci: move.uci,
        from: fromSq,
        to: toSq,
        color: mover,
        fenBefore: fenBefore,
        fenAfter: fenAfter,
      ));
    }

    if (steps.isEmpty) {
      return game.copyWith(
        analyzed: true,
        accuracyWhite: 100,
        accuracyBlack: 100,
        accuracyUser: 100,
        analysis: const [],
      );
    }

    var prevEval = await EngineService.evaluatePosition(
      steps.first.fenBefore,
      settingDepth: engineDepth,
    );

    final analysis = <MoveAnalysis>[];
    final whiteWinLosses = <double>[];
    final blackWinLosses = <double>[];

    for (var i = 0; i < steps.length; i++) {
      if (isCancelled?.call() ?? false) {
        throw AnalysisCancelledException();
      }

      final step = steps[i];
      final nextEval = await EngineService.evaluatePosition(
        step.fenAfter,
        settingDepth: engineDepth,
      );

      final isBook = step.ply <= opening.bookPlyCount;
      final classified = MoveClassifier.classifyMove(
        isBook: isBook,
        uci: step.uci,
        bestUci: prevEval.bestUci,
        evalBeforeCp: prevEval.cp,
        evalAfterCp: nextEval.cp,
        mover: step.color,
        fenBefore: step.fenBefore,
        fenAfter: step.fenAfter,
      );

      if (step.color == UserColor.white) {
        whiteWinLosses.add(classified.winLoss);
      } else {
        blackWinLosses.add(classified.winLoss);
      }

      analysis.add(
        MoveAnalysis(
          ply: step.ply,
          san: step.san,
          uci: step.uci,
          from: step.from,
          to: step.to,
          color: step.color,
          fenBefore: step.fenBefore,
          fenAfter: step.fenAfter,
          evalBeforeCp: prevEval.cp,
          evalAfterCp: nextEval.cp,
          bestUci: prevEval.bestUci,
          classification: classified.classification,
          winLoss: classified.winLoss,
        ),
      );

      prevEval = nextEval;
      onProgress?.call(
        AnalysisProgress(currentPly: i + 1, totalPlies: steps.length),
      );
      await Future<void>.delayed(const Duration(milliseconds: 12));
    }

    final accW = MoveClassifier.calculateAccuracy(whiteWinLosses);
    final accB = MoveClassifier.calculateAccuracy(blackWinLosses);
    final accUser = game.userColor == UserColor.white ? accW : accB;

    return game.copyWith(
      analyzed: true,
      accuracyWhite: accW,
      accuracyBlack: accB,
      accuracyUser: accUser,
      analysis: analysis,
    );
  }
}
