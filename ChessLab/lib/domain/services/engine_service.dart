import 'dart:convert';
import 'dart:math';

import 'package:dartchess/dartchess.dart';
import 'package:http/http.dart' as http;

class EngineEval {
  final int cp; // Sempre do ponto de vista das brancas
  final String bestUci;

  const EngineEval({required this.cp, required this.bestUci});
}

class EngineService {
  static const Map<Role, int> _pieceScore = {
    Role.pawn: 100,
    Role.knight: 320,
    Role.bishop: 330,
    Role.rook: 500,
    Role.queen: 900,
    Role.king: 20000,
  };

  static const List<List<int>> _pawnPst = [
    [0, 0, 0, 0, 0, 0, 0, 0],
    [50, 50, 50, 50, 50, 50, 50, 50],
    [10, 10, 20, 30, 30, 20, 10, 10],
    [5, 5, 10, 25, 25, 10, 5, 5],
    [0, 0, 0, 22, 22, 0, 0, 0],
    [5, -5, -10, 0, 0, -10, -5, 5],
    [5, 10, 10, -20, -20, 10, 10, 5],
    [0, 0, 0, 0, 0, 0, 0, 0],
  ];

  static const List<List<int>> _knightPst = [
    [-50, -40, -30, -30, -30, -30, -40, -50],
    [-40, -20, 0, 0, 0, 0, -20, -40],
    [-30, 0, 10, 15, 15, 10, 0, -30],
    [-30, 5, 15, 20, 20, 15, 5, -30],
    [-30, 0, 15, 20, 20, 15, 0, -30],
    [-30, 5, 10, 15, 15, 10, 5, -30],
    [-40, -20, 0, 5, 5, 0, -20, -40],
    [-50, -40, -30, -30, -30, -30, -40, -50],
  ];

  static int _evaluateBoardWhitePerspective(Position pos) {
    if (pos.isCheckmate) {
      return pos.turn == Side.white ? -10000 : 10000;
    }
    if (pos.isStalemate || pos.isInsufficientMaterial) {
      return 0;
    }

    var score = 0;
    for (var rank = 0; rank < 8; rank++) {
      for (var file = 0; file < 8; file++) {
        final sq = Square.fromCoords(File(file), Rank(rank));
        final piece = pos.board.pieceAt(sq);
        if (piece == null) continue;

        var val = _pieceScore[piece.role] ?? 0;
        final pstRow = piece.color == Side.white ? 7 - rank : rank;
        if (piece.role == Role.pawn) {
          val += _pawnPst[pstRow][file];
        } else if (piece.role == Role.knight) {
          val += _knightPst[pstRow][file];
        }

        score += piece.color == Side.white ? val : -val;
      }
    }
    return score;
  }

  static List<NormalMove> _orderedMoves(Position pos) {
    final moves = <NormalMove>[];
    for (final entry in pos.legalMoves.entries) {
      final from = entry.key;
      for (final to in entry.value.squares) {
        final piece = pos.board.pieceAt(from);
        if (piece?.role == Role.pawn &&
            (to.rank == Rank.first || to.rank == Rank.eighth)) {
          moves.add(NormalMove(from: from, to: to, promotion: Role.queen));
        } else {
          moves.add(NormalMove(from: from, to: to));
        }
      }
    }

    moves.sort((a, b) {
      final capA = pos.board.pieceAt(a.to);
      final capB = pos.board.pieceAt(b.to);
      final scoreA = (capA != null ? (_pieceScore[capA.role] ?? 0) * 10 : 0) +
          (a.promotion != null ? 800 : 0);
      final scoreB = (capB != null ? (_pieceScore[capB.role] ?? 0) * 10 : 0) +
          (b.promotion != null ? 800 : 0);
      return scoreB.compareTo(scoreA);
    });
    return moves;
  }

  static int _alphaBeta(
    Position pos,
    int depth,
    int alpha,
    int beta,
    bool maximizingWhite,
    int plyFromRoot,
  ) {
    if (pos.isGameOver) {
      if (pos.isCheckmate) {
        return pos.turn == Side.white
            ? -10000 + plyFromRoot
            : 10000 - plyFromRoot;
      }
      return 0;
    }

    if (depth <= 0) {
      return _evaluateBoardWhitePerspective(pos);
    }

    final moves = _orderedMoves(pos);
    if (maximizingWhite) {
      var best = -999999;
      for (final m in moves) {
        final next = pos.playUnchecked(m);
        final val = _alphaBeta(next, depth - 1, alpha, beta, false, plyFromRoot + 1);
        best = max(best, val);
        alpha = max(alpha, val);
        if (beta <= alpha) break;
      }
      return best;
    } else {
      var best = 999999;
      for (final m in moves) {
        final next = pos.playUnchecked(m);
        final val = _alphaBeta(next, depth - 1, alpha, beta, true, plyFromRoot + 1);
        best = min(best, val);
        beta = min(beta, val);
        if (beta <= alpha) break;
      }
      return best;
    }
  }

  static EngineEval evaluateLocal(String fen, {int settingDepth = 12}) {
    final pos = Chess.fromSetup(Setup.parseFen(fen));
    if (pos.isGameOver) {
      return EngineEval(
        cp: _evaluateBoardWhitePerspective(pos),
        bestUci: '',
      );
    }

    final searchDepth = settingDepth >= 14 ? 3 : 2;
    final maximizingWhite = pos.turn == Side.white;
    final moves = _orderedMoves(pos);

    NormalMove? bestMove = moves.isNotEmpty ? moves.first : null;
    var bestScore = maximizingWhite ? -999999 : 999999;
    var alpha = -999999;
    var beta = 999999;

    for (final move in moves) {
      final next = pos.playUnchecked(move);
      final score = _alphaBeta(
        next,
        searchDepth - 1,
        alpha,
        beta,
        !maximizingWhite,
        1,
      );

      if (maximizingWhite) {
        if (score > bestScore) {
          bestScore = score;
          bestMove = move;
        }
        alpha = max(alpha, score);
      } else {
        if (score < bestScore) {
          bestScore = score;
          bestMove = move;
        }
        beta = min(beta, score);
      }
    }

    return EngineEval(
      cp: bestScore,
      bestUci: bestMove?.uci ?? '',
    );
  }

  /// Tenta Lichess cloud-eval (Plano B SPEC 9.3) se solicitado; cai para o motor local offline.
  static Future<EngineEval> evaluatePosition(
    String fen, {
    int settingDepth = 12,
    bool useCloud = false,
  }) async {
    if (useCloud) {
      try {
        final uri = Uri.parse(
          'https://lichess.org/api/cloud-eval?fen=${Uri.encodeComponent(fen)}&multiPv=1',
        );
        final res = await http.get(uri).timeout(const Duration(milliseconds: 900));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final pvs = data['pvs'] as List<dynamic>?;
          if (pvs != null && pvs.isNotEmpty) {
            final pv = Map<String, dynamic>.from(pvs.first as Map);
            final mate = pv['mate'] as int?;
            final cp = mate != null
                ? (mate > 0 ? 10000 - mate : -10000 - mate)
                : (pv['cp'] as int?) ?? 0;
            final movesStr = (pv['moves'] as String?) ?? '';
            final bestUci = movesStr.split(' ').first;
            return EngineEval(cp: cp, bestUci: bestUci);
          }
        }
      } catch (_) {
        // Offline ou timeout: usa motor local
      }
    }

    return evaluateLocal(fen, settingDepth: settingDepth);
  }
}
