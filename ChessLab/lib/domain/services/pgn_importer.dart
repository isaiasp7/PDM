import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dartchess/dartchess.dart';

import '../models/models.dart';
import 'opening_detector.dart';

class ParsedGameCandidate {
  final GameRecord game;
  final bool needsColorChoice;

  const ParsedGameCandidate({
    required this.game,
    required this.needsColorChoice,
  });
}

class PgnImportResult {
  final List<ParsedGameCandidate> candidates;
  final int duplicatesCount;
  final int invalidCount;
  final List<String> errors;

  const PgnImportResult({
    required this.candidates,
    required this.duplicatesCount,
    required this.invalidCount,
    required this.errors,
  });
}

class PgnImporter {
  static List<String> splitPgnGames(String rawPgn) {
    final normalized = rawPgn.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return const [];

    final lines = normalized.split('\n');
    final chunks = <String>[];
    final current = <String>[];
    var seenMoves = false;

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('[Event ') && current.isNotEmpty && seenMoves) {
        chunks.add(current.join('\n').trim());
        current
          ..clear()
          ..add(line);
        seenMoves = false;
      } else {
        current.add(line);
        if (trimmed.isNotEmpty && !trimmed.startsWith('[')) {
          seenMoves = true;
        }
      }
    }

    if (current.isNotEmpty) {
      chunks.add(current.join('\n').trim());
    }

    return chunks.where((c) => c.isNotEmpty).toList();
  }

  static String _normalizeDate(String? pgnDate) {
    if (pgnDate == null || pgnDate.contains('?') || pgnDate.trim().isEmpty) {
      return DateTime.now().toIso8601String().substring(0, 10);
    }
    return pgnDate.replaceAll('.', '-').trim();
  }

  static PgnImportResult parsePgnText({
    required String rawPgn,
    required String username,
    required Set<String> existingIds,
    required List<OpeningDef> openings,
  }) {
    final rawGames = splitPgnGames(rawPgn);
    if (rawGames.isEmpty) {
      return const PgnImportResult(
        candidates: [],
        duplicatesCount: 0,
        invalidCount: 1,
        errors: ['Nenhuma partida encontrada no texto ou arquivo PGN.'],
      );
    }

    final candidates = <ParsedGameCandidate>[];
    var duplicatesCount = 0;
    var invalidCount = 0;
    final errors = <String>[];
    final seenInBatch = <String>{};
    final normalizedUser = username.trim().toLowerCase();

    for (var idx = 0; idx < rawGames.length; idx++) {
      final chunk = rawGames[idx];
      PgnGame<PgnNodeData> parsed;
      try {
        parsed = PgnGame.parsePgn(chunk);
      } catch (_) {
        invalidCount++;
        errors.add('Partida ${idx + 1}: PGN inválido ou corrompido.');
        continue;
      }

      final movesSan = <String>[];
      Position pos = Chess.initial;
      var invalidMove = false;

      for (final node in parsed.moves.mainline()) {
        final move = pos.parseSan(node.san);
        if (move == null) {
          invalidMove = true;
          break;
        }
        movesSan.add(node.san);
        pos = pos.play(move);
      }

      if (invalidMove || movesSan.isEmpty) {
        invalidCount++;
        errors.add(
          movesSan.isEmpty
              ? 'Partida ${idx + 1}: partida sem lances.'
              : 'Partida ${idx + 1}: lance inválido encontrado no PGN.',
        );
        continue;
      }

      final headers = parsed.headers;
      final white = headers['White'] ?? 'Brancas';
      final black = headers['Black'] ?? 'Pretas';
      final dateStr = _normalizeDate(headers['Date']);
      final result = headers['Result'] ?? '*';

      final hashInput = '$dateStr|$white|$black|${movesSan.join(" ")}';
      final hash = sha1.convert(utf8.encode(hashInput)).toString();

      if (existingIds.contains(hash) || seenInBatch.contains(hash)) {
        duplicatesCount++;
        continue;
      }
      seenInBatch.add(hash);

      var userColor = UserColor.white;
      var needsColorChoice = false;
      if (normalizedUser.isNotEmpty && black.toLowerCase() == normalizedUser) {
        userColor = UserColor.black;
      } else if (normalizedUser.isNotEmpty &&
          white.toLowerCase() == normalizedUser) {
        userColor = UserColor.white;
      } else {
        needsColorChoice = true;
      }

      final opening = OpeningDetector.detect(
        movesSan,
        openings,
        ecoHeader: headers['ECO'],
        ecoUrlHeader: headers['ECOUrl'],
      );

      candidates.add(
        ParsedGameCandidate(
          needsColorChoice: needsColorChoice,
          game: GameRecord(
            id: hash,
            white: white,
            black: black,
            whiteElo: headers['WhiteElo'],
            blackElo: headers['BlackElo'],
            userColor: userColor,
            result: result,
            playedAt: dateStr,
            eco: opening.eco,
            openingId: opening.openingId,
            openingName: opening.openingName,
            pgn: chunk,
            movesSan: movesSan,
            importedAt: DateTime.now().toIso8601String(),
            analyzed: false,
          ),
        ),
      );
    }

    return PgnImportResult(
      candidates: candidates,
      duplicatesCount: duplicatesCount,
      invalidCount: invalidCount,
      errors: errors,
    );
  }
}
