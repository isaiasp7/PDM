import 'dart:math';

import 'package:dartchess/dartchess.dart';

import '../models/models.dart';

class MoveClassifier {
  /// Fórmula de winPct do Lichess (SPEC.md 9.2):
  /// winPct(cp) = 50 + 50 * (2 / (1 + exp(-0.00368208 * cp)) - 1)
  static double winPct(int cp) {
    final clamped = cp.clamp(-2000, 2000);
    return 50.0 + 50.0 * (2.0 / (1.0 + exp(-0.00368208 * clamped)) - 1.0);
  }

  static double computeWinLoss(
    int evalBeforeCp,
    int evalAfterCp,
    UserColor mover,
  ) {
    final winBefore = mover == UserColor.white
        ? winPct(evalBeforeCp)
        : 100.0 - winPct(evalBeforeCp);
    final winAfter = mover == UserColor.white
        ? winPct(evalAfterCp)
        : 100.0 - winPct(evalAfterCp);
    return max(0.0, winBefore - winAfter);
  }

  static int _pieceValue(Role role) {
    switch (role) {
      case Role.pawn:
        return 1;
      case Role.knight:
      case Role.bishop:
        return 3;
      case Role.rook:
        return 5;
      case Role.queen:
        return 9;
      case Role.king:
        return 0;
    }
  }

  static bool _isBrilliantSacrifice({
    required String fenBefore,
    required String fenAfter,
    required String uci,
    required String bestUci,
    required int evalAfterCp,
    required UserColor mover,
    required double winLoss,
  }) {
    if (uci != bestUci && winLoss >= 1.0) return false;
    final moverEvalAfter =
        mover == UserColor.white ? evalAfterCp : -evalAfterCp;
    if (moverEvalAfter < -50) return false;
    if (uci.length < 4) return false;

    try {
      final beforePos = Chess.fromSetup(Setup.parseFen(fenBefore));
      final afterPos = Chess.fromSetup(Setup.parseFen(fenAfter));
      final toSq = Square.fromName(uci.substring(2, 4));
      final movedPiece = afterPos.board.pieceAt(toSq);
      final side = mover == UserColor.white ? Side.white : Side.black;
      if (movedPiece == null || movedPiece.color != side) return false;

      final movedVal = _pieceValue(movedPiece.role);
      if (movedVal < 3) return false;

      final capturedBefore = beforePos.board.pieceAt(toSq);
      final capturedVal =
          capturedBefore != null ? _pieceValue(capturedBefore.role) : 0;

      final opponent = side.opposite;
      final isAttacked = afterPos.board.attacksTo(toSq, opponent).isNotEmpty;
      final isDefended = afterPos.board.attacksTo(toSq, side).isNotEmpty;

      return isAttacked && (!isDefended || movedVal > capturedVal + 1);
    } catch (_) {
      return false;
    }
  }

  static ({MoveClassification classification, double winLoss}) classifyMove({
    required bool isBook,
    required String uci,
    required String bestUci,
    required int evalBeforeCp,
    required int evalAfterCp,
    required UserColor mover,
    String? fenBefore,
    String? fenAfter,
  }) {
    final winLoss = computeWinLoss(evalBeforeCp, evalAfterCp, mover);

    if (isBook) {
      return (classification: MoveClassification.book, winLoss: winLoss);
    }

    if (fenBefore != null &&
        fenAfter != null &&
        _isBrilliantSacrifice(
          fenBefore: fenBefore,
          fenAfter: fenAfter,
          uci: uci,
          bestUci: bestUci,
          evalAfterCp: evalAfterCp,
          mover: mover,
          winLoss: winLoss,
        )) {
      return (classification: MoveClassification.brilliant, winLoss: winLoss);
    }

    if (uci == bestUci || winLoss < 1.0) {
      return (classification: MoveClassification.best, winLoss: winLoss);
    }
    if (winLoss < 2.0) {
      return (classification: MoveClassification.great, winLoss: winLoss);
    }
    if (winLoss < 5.0) {
      return (classification: MoveClassification.good, winLoss: winLoss);
    }
    if (winLoss < 10.0) {
      return (classification: MoveClassification.inaccuracy, winLoss: winLoss);
    }
    if (winLoss < 20.0) {
      return (classification: MoveClassification.error, winLoss: winLoss);
    }
    return (classification: MoveClassification.blunder, winLoss: winLoss);
  }

  static double calculateAccuracy(List<double> winLosses) {
    if (winLosses.isEmpty) return 100.0;
    var sum = 0.0;
    for (final wl in winLosses) {
      sum += (100.0 - wl).clamp(0.0, 100.0);
    }
    return ((sum / winLosses.length) * 10.0).round() / 10.0;
  }
}
