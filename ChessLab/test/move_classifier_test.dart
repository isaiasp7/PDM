import 'package:chesslab/domain/models/models.dart';
import 'package:chesslab/domain/services/move_classifier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoveClassifier', () {
    test('calcula winPct simetricamente em torno de 0 cp', () {
      expect(MoveClassifier.winPct(0), closeTo(50.0, 0.01));
      expect(MoveClassifier.winPct(300), greaterThan(70.0));
      expect(MoveClassifier.winPct(-300), lessThan(30.0));
      expect(
        MoveClassifier.winPct(300) + MoveClassifier.winPct(-300),
        closeTo(100.0, 0.001),
      );
    });

    test('limita winLoss a >= 0', () {
      expect(MoveClassifier.computeWinLoss(0, 100, UserColor.white), 0.0);
      expect(
        MoveClassifier.computeWinLoss(100, -200, UserColor.white),
        greaterThan(10.0),
      );
    });

    test('classifica livro, melhor e capivarada corretamente', () {
      expect(
        MoveClassifier.classifyMove(
          isBook: true,
          uci: 'e2e4',
          bestUci: 'd2d4',
          evalBeforeCp: 20,
          evalAfterCp: 10,
          mover: UserColor.white,
        ).classification,
        MoveClassification.book,
      );

      expect(
        MoveClassifier.classifyMove(
          isBook: false,
          uci: 'e2e4',
          bestUci: 'e2e4',
          evalBeforeCp: 20,
          evalAfterCp: 25,
          mover: UserColor.white,
        ).classification,
        MoveClassification.best,
      );

      expect(
        MoveClassifier.classifyMove(
          isBook: false,
          uci: 'a2a3',
          bestUci: 'e2e4',
          evalBeforeCp: 200,
          evalAfterCp: -300,
          mover: UserColor.white,
        ).classification,
        MoveClassification.blunder,
      );
    });

    test('calcula precisão limitada entre 0 e 100', () {
      expect(MoveClassifier.calculateAccuracy([0, 0, 0]), 100.0);
      expect(MoveClassifier.calculateAccuracy([10, 20]), 85.0);
      expect(MoveClassifier.calculateAccuracy([120]), 0.0);
    });
  });
}
