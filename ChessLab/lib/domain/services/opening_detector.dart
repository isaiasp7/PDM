import 'dart:convert';

import '../models/models.dart';

class DetectedOpening {
  final String openingId;
  final String openingName;
  final String eco;
  final int bookPlyCount;

  const DetectedOpening({
    required this.openingId,
    required this.openingName,
    required this.eco,
    required this.bookPlyCount,
  });
}

class OpeningDetector {
  static List<OpeningDef> parseOpenings(String rawJson) {
    final list = jsonDecode(rawJson) as List<dynamic>;
    return list
        .map((e) => OpeningDef.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static DetectedOpening detect(
    List<String> movesSan,
    List<OpeningDef> openings, {
    String? ecoHeader,
    String? ecoUrlHeader,
  }) {
    OpeningDef? bestMatch;
    var bestLen = 0;

    for (final opening in openings) {
      final seq = opening.moves;
      if (seq.length > movesSan.length || seq.length <= bestLen) continue;
      var matches = true;
      for (var i = 0; i < seq.length; i++) {
        if (movesSan[i] != seq[i]) {
          matches = false;
          break;
        }
      }
      if (matches) {
        bestMatch = opening;
        bestLen = seq.length;
      }
    }

    if (bestMatch != null) {
      return DetectedOpening(
        openingId: bestMatch.id,
        openingName: bestMatch.name,
        eco: (ecoHeader != null && ecoHeader.isNotEmpty)
            ? ecoHeader
            : bestMatch.eco,
        bookPlyCount: bestLen,
      );
    }

    if (ecoUrlHeader != null && ecoUrlHeader.isNotEmpty) {
      final slug = ecoUrlHeader.split('/').last;
      final readable = slug.replaceAll('-', ' ').trim();
      if (readable.isNotEmpty) {
        return DetectedOpening(
          openingId: slug.toLowerCase(),
          openingName: readable,
          eco: (ecoHeader != null && ecoHeader.isNotEmpty) ? ecoHeader : '—',
          bookPlyCount: movesSan.length < 4 ? movesSan.length : 4,
        );
      }
    }

    if (ecoHeader != null && ecoHeader.isNotEmpty) {
      final byEco = openings.where((o) => o.eco == ecoHeader).firstOrNull;
      if (byEco != null) {
        return DetectedOpening(
          openingId: byEco.id,
          openingName: byEco.name,
          eco: ecoHeader,
          bookPlyCount: movesSan.length < byEco.moves.length
              ? movesSan.length
              : byEco.moves.length,
        );
      }
    }

    return DetectedOpening(
      openingId: 'unknown',
      openingName: 'Abertura não catalogada',
      eco: (ecoHeader != null && ecoHeader.isNotEmpty) ? ecoHeader : '—',
      bookPlyCount: 0,
    );
  }
}
