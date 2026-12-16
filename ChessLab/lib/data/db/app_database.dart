import 'dart:convert';

import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/models/models.dart';
import '../../domain/services/challenge_service.dart';

class AppDatabase {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'chesslab.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE games (
            id TEXT PRIMARY KEY,
            white TEXT NOT NULL,
            black TEXT NOT NULL,
            white_elo TEXT,
            black_elo TEXT,
            user_color TEXT NOT NULL,
            result TEXT NOT NULL,
            played_at TEXT NOT NULL,
            eco TEXT NOT NULL,
            opening_id TEXT NOT NULL,
            opening_name TEXT NOT NULL,
            pgn TEXT NOT NULL,
            moves_json TEXT NOT NULL,
            imported_at TEXT NOT NULL,
            analyzed INTEGER NOT NULL DEFAULT 0,
            accuracy_white REAL,
            accuracy_black REAL,
            accuracy_user REAL
          )
        ''');

        await db.execute('''
          CREATE TABLE move_analysis (
            game_id TEXT NOT NULL,
            ply INTEGER NOT NULL,
            san TEXT NOT NULL,
            uci TEXT NOT NULL,
            from_sq TEXT NOT NULL,
            to_sq TEXT NOT NULL,
            color TEXT NOT NULL,
            fen_before TEXT NOT NULL,
            fen_after TEXT NOT NULL,
            eval_before_cp INTEGER NOT NULL,
            eval_after_cp INTEGER NOT NULL,
            best_uci TEXT NOT NULL,
            classification TEXT NOT NULL,
            win_loss REAL NOT NULL,
            PRIMARY KEY (game_id, ply)
          )
        ''');

        await db.execute('''
          CREATE TABLE challenges (
            id TEXT PRIMARY KEY,
            month_key TEXT NOT NULL,
            template_id TEXT NOT NULL,
            type TEXT NOT NULL,
            title TEXT NOT NULL,
            description TEXT NOT NULL,
            level TEXT NOT NULL,
            params_json TEXT NOT NULL,
            target INTEGER NOT NULL,
            progress INTEGER NOT NULL,
            reward INTEGER NOT NULL,
            status TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE challenge_games (
            challenge_id TEXT NOT NULL,
            game_id TEXT NOT NULL,
            PRIMARY KEY (challenge_id, game_id)
          )
        ''');

        await db.execute('''
          CREATE TABLE credit_ledger (
            id TEXT PRIMARY KEY,
            delta INTEGER NOT NULL,
            reason TEXT NOT NULL,
            ref_id TEXT,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  static Future<({String username, int engineDepth, String lastMonth})>
      loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      username: prefs.getString('chesscom_username') ?? '',
      engineDepth: prefs.getInt('engine_depth') ?? 12,
      lastMonth: prefs.getString('last_challenge_month') ?? '',
    );
  }

  static Future<void> savePreferences({
    required String username,
    required int engineDepth,
    required String lastMonth,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chesscom_username', username);
    await prefs.setInt('engine_depth', engineDepth);
    await prefs.setString('last_challenge_month', lastMonth);
  }

  static Future<List<GameRecord>> loadGames() async {
    final db = await database;
    final rows = await db.query('games', orderBy: 'imported_at DESC');
    final games = <GameRecord>[];

    for (final row in rows) {
      final gameId = row['id'] as String;
      final analyzed = (row['analyzed'] as int) == 1;
      List<MoveAnalysis>? analysis;
      if (analyzed) {
        final moveRows = await db.query(
          'move_analysis',
          where: 'game_id = ?',
          whereArgs: [gameId],
          orderBy: 'ply ASC',
        );
        analysis = moveRows.map(MoveAnalysis.fromMap).toList();
      }

      games.add(
        GameRecord(
          id: gameId,
          white: row['white'] as String,
          black: row['black'] as String,
          whiteElo: row['white_elo'] as String?,
          blackElo: row['black_elo'] as String?,
          userColor: row['user_color'] == 'b'
              ? UserColor.black
              : UserColor.white,
          result: row['result'] as String,
          playedAt: row['played_at'] as String,
          eco: row['eco'] as String,
          openingId: row['opening_id'] as String,
          openingName: row['opening_name'] as String,
          pgn: row['pgn'] as String,
          movesSan: List<String>.from(
            jsonDecode(row['moves_json'] as String) as List,
          ),
          importedAt: row['imported_at'] as String,
          analyzed: analyzed,
          accuracyWhite: (row['accuracy_white'] as num?)?.toDouble(),
          accuracyBlack: (row['accuracy_black'] as num?)?.toDouble(),
          accuracyUser: (row['accuracy_user'] as num?)?.toDouble(),
          analysis: analysis,
        ),
      );
    }
    return games;
  }

  static Future<void> upsertGames(List<GameRecord> games) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final g in games) {
        await txn.insert(
          'games',
          {
            'id': g.id,
            'white': g.white,
            'black': g.black,
            'white_elo': g.whiteElo,
            'black_elo': g.blackElo,
            'user_color': g.userColor == UserColor.black ? 'b' : 'w',
            'result': g.result,
            'played_at': g.playedAt,
            'eco': g.eco,
            'opening_id': g.openingId,
            'opening_name': g.openingName,
            'pgn': g.pgn,
            'moves_json': jsonEncode(g.movesSan),
            'imported_at': g.importedAt,
            'analyzed': g.analyzed ? 1 : 0,
            'accuracy_white': g.accuracyWhite,
            'accuracy_black': g.accuracyBlack,
            'accuracy_user': g.accuracyUser,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        if (g.analyzed && g.analysis != null) {
          for (final m in g.analysis!) {
            await txn.insert(
              'move_analysis',
              m.toMap(g.id),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      }
    });
  }

  static Future<List<CreditEntry>> loadOrInitLedger() async {
    final db = await database;
    final rows = await db.query('credit_ledger', orderBy: 'created_at DESC');
    if (rows.isEmpty) {
      final welcome = CreditEntry(
        id: 'welcome_bonus',
        delta: 3,
        reason: 'Créditos de boas-vindas',
        createdAt: DateTime.now().toIso8601String(),
      );
      await db.insert('credit_ledger', {
        'id': welcome.id,
        'delta': welcome.delta,
        'reason': welcome.reason,
        'ref_id': welcome.refId,
        'created_at': welcome.createdAt,
      });
      return [welcome];
    }

    return rows
        .map(
          (r) => CreditEntry(
            id: r['id'] as String,
            delta: r['delta'] as int,
            reason: r['reason'] as String,
            refId: r['ref_id'] as String?,
            createdAt: r['created_at'] as String,
          ),
        )
        .toList();
  }

  static Future<void> insertLedgerEntries(List<CreditEntry> entries) async {
    if (entries.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final e in entries) {
        await txn.insert(
          'credit_ledger',
          {
            'id': e.id,
            'delta': e.delta,
            'reason': e.reason,
            'ref_id': e.refId,
            'created_at': e.createdAt,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
  }

  static Future<List<ChallengeRecord>> loadOrGenerateChallenges(
    List<ChallengeTemplate> templates,
    String lastMonth,
    Future<void> Function(String currentMonth) onUpdateMonth,
  ) async {
    final db = await database;
    final currentMonth = ChallengeService.getMonthKey();
    final rows = await db.query('challenges');

    final studyByTpl = {
      for (final t in templates) t.id: t.study,
    };

    var stored = rows
        .map(
          (r) => ChallengeRecord(
            id: r['id'] as String,
            monthKey: r['month_key'] as String,
            templateId: r['template_id'] as String,
            type: r['type'] as String,
            title: r['title'] as String,
            description: r['description'] as String,
            level: r['level'] as String,
            params: Map<String, dynamic>.from(
              jsonDecode(r['params_json'] as String) as Map,
            ),
            target: r['target'] as int,
            progress: r['progress'] as int,
            reward: r['reward'] as int,
            status: r['status'] as String,
            study: studyByTpl[r['template_id'] as String],
          ),
        )
        .toList();

    if (lastMonth == currentMonth &&
        stored.any((c) => c.monthKey == currentMonth)) {
      return stored;
    }

    // Expira desafios ativos de meses anteriores
    stored = stored
        .map(
          (c) => (c.monthKey != currentMonth && c.status == 'active')
              ? c.copyWith(status: 'expired')
              : c,
        )
        .toList();

    final prevTplIds = stored
        .where((c) => c.monthKey == lastMonth)
        .map((c) => c.templateId)
        .toList();

    final fresh = ChallengeService.generateMonthlyChallenges(
      currentMonth,
      templates,
      prevTplIds,
    );
    final combined = [...fresh, ...stored];
    await saveChallenges(combined);
    await onUpdateMonth(currentMonth);
    return combined;
  }

  static Future<void> saveChallenges(List<ChallengeRecord> challenges) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final c in challenges) {
        await txn.insert(
          'challenges',
          {
            'id': c.id,
            'month_key': c.monthKey,
            'template_id': c.templateId,
            'type': c.type,
            'title': c.title,
            'description': c.description,
            'level': c.level,
            'params_json': jsonEncode(c.params),
            'target': c.target,
            'progress': c.progress,
            'reward': c.reward,
            'status': c.status,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  static Future<Map<String, Set<String>>> loadChallengeGames() async {
    final db = await database;
    final rows = await db.query('challenge_games');
    final map = <String, Set<String>>{};
    for (final r in rows) {
      final cId = r['challenge_id'] as String;
      final gId = r['game_id'] as String;
      map.putIfAbsent(cId, () => <String>{}).add(gId);
    }
    return map;
  }

  static Future<void> saveChallengeGames(Map<String, Set<String>> map) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final entry in map.entries) {
        for (final gameId in entry.value) {
          await txn.insert(
            'challenge_games',
            {'challenge_id': entry.key, 'game_id': gameId},
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }
    });
  }
}
