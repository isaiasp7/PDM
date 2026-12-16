import 'package:chesslab/domain/models/models.dart';
import 'package:chesslab/domain/services/pgn_importer.dart';
import 'package:flutter_test/flutter_test.dart';

const _sampleTwoGames = '''
[Event "Live Chess"]
[Site "Chess.com"]
[Date "2026.12.10"]
[White "usuario1"]
[Black "oponente1"]
[Result "1-0"]

1. e4 { [%clk 0:09:58] } e5 2. Nf3 Nc6 3. Bc4 Bc5 1-0

[Event "Live Chess"]
[Site "Chess.com"]
[Date "2026.12.11"]
[White "oponente2"]
[Black "usuario1"]
[Result "0-1"]

1. e4 c5 2. Nf3 d6 0-1
''';

const _openings = [
  OpeningDef(
    id: 'giuoco_piano',
    name: 'Giuoco Piano',
    eco: 'C50',
    color: 'white',
    moves: ['e4', 'e5', 'Nf3', 'Nc6', 'Bc4', 'Bc5'],
  ),
  OpeningDef(
    id: 'sicilian',
    name: 'Defesa Siciliana',
    eco: 'B20',
    color: 'black',
    moves: ['e4', 'c5'],
  ),
];

void main() {
  group('PgnImporter', () {
    test('importa múltiplos jogos, detecta abertura e cor do usuário', () {
      final res = PgnImporter.parsePgnText(
        rawPgn: _sampleTwoGames,
        username: 'usuario1',
        existingIds: <String>{},
        openings: _openings,
      );

      expect(res.candidates.length, 2);
      expect(res.duplicatesCount, 0);
      expect(res.candidates[0].game.userColor, UserColor.white);
      expect(res.candidates[0].game.openingId, 'giuoco_piano');
      expect(res.candidates[1].game.userColor, UserColor.black);
      expect(res.candidates[1].game.openingId, 'sicilian');
    });

    test('ignora partidas duplicadas pelo hash determinístico', () {
      final first = PgnImporter.parsePgnText(
        rawPgn: _sampleTwoGames,
        username: 'usuario1',
        existingIds: <String>{},
        openings: _openings,
      );
      final existing = first.candidates.map((c) => c.game.id).toSet();

      final second = PgnImporter.parsePgnText(
        rawPgn: _sampleTwoGames,
        username: 'usuario1',
        existingIds: existing,
        openings: _openings,
      );

      expect(second.candidates.length, 0);
      expect(second.duplicatesCount, 2);
    });

    test('trata PGN inválido sem lançar exceção', () {
      final res = PgnImporter.parsePgnText(
        rawPgn: 'texto inválido qualquer',
        username: 'usuario1',
        existingIds: <String>{},
        openings: _openings,
      );

      expect(res.candidates.length, 0);
      expect(res.invalidCount, greaterThan(0));
      expect(res.errors, isNotEmpty);
    });
  });
}
