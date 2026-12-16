import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'chess_pieces.dart';

class ChessboardWidget extends StatelessWidget {
  final String fen;
  final bool flipped;
  final String? lastMoveFrom;
  final String? lastMoveTo;

  const ChessboardWidget({
    super.key,
    required this.fen,
    this.flipped = false,
    this.lastMoveFrom,
    this.lastMoveTo,
  });

  String? _pieceCodeAt(Board board, Square sq) {
    final piece = board.pieceAt(sq);
    if (piece == null) return null;
    final colorPrefix = piece.color == Side.white ? 'w' : 'b';
    final roleChar = switch (piece.role) {
      Role.pawn => 'p',
      Role.knight => 'n',
      Role.bishop => 'b',
      Role.rook => 'r',
      Role.queen => 'q',
      Role.king => 'k',
    };
    return '$colorPrefix$roleChar';
  }

  @override
  Widget build(BuildContext context) {
    final board = Setup.parseFen(fen).board;

    final files = flipped
        ? ['h', 'g', 'f', 'e', 'd', 'c', 'b', 'a']
        : ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'];
    final ranks = flipped
        ? [1, 2, 3, 4, 5, 6, 7, 8]
        : [8, 7, 6, 5, 4, 3, 2, 1];

    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: ChessLabColors.ink, width: 2),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: ChessLabColors.ink.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: List.generate(8, (rowIdx) {
            final rank = ranks[rowIdx];
            return Expanded(
              child: Row(
                children: List.generate(8, (colIdx) {
                  final file = files[colIdx];
                  final sqName = '$file$rank';
                  final sq = Square.fromName(sqName);
                  final isDark = (rowIdx + colIdx).isOdd;
                  final isFrom = lastMoveFrom == sqName;
                  final isTo = lastMoveTo == sqName;
                  final pieceCode = _pieceCodeAt(board, sq);

                  Color bg;
                  if (isTo) {
                    bg = isDark
                        ? ChessLabColors.lastToDark
                        : ChessLabColors.lastToLight;
                  } else if (isFrom) {
                    bg = isDark
                        ? ChessLabColors.lastFromDark
                        : ChessLabColors.lastFromLight;
                  } else {
                    bg = isDark
                        ? ChessLabColors.darkSquare
                        : ChessLabColors.lightSquare;
                  }

                  return Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: bg,
                        border: isTo
                            ? Border.all(color: ChessLabColors.ink, width: 2.5)
                            : isFrom
                                ? Border.all(
                                    color: ChessLabColors.ink
                                        .withValues(alpha: 0.55),
                                    width: 1.5,
                                  )
                                : null,
                      ),
                      child: Stack(
                        children: [
                          if (colIdx == 0)
                            Positioned(
                              top: 2,
                              left: 3,
                              child: Text(
                                '$rank',
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                  color: ChessLabColors.ink
                                      .withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          if (rowIdx == 7)
                            Positioned(
                              right: 3,
                              bottom: 2,
                              child: Text(
                                file,
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                  color: ChessLabColors.ink
                                      .withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          if (pieceCode != null)
                            Center(
                              child: FractionallySizedBox(
                                widthFactor: 0.84,
                                heightFactor: 0.84,
                                child: ChessPieceWidget(
                                  pieceCode: pieceCode,
                                  highlightLanding: isTo,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ),
      ),
    );
  }
}
