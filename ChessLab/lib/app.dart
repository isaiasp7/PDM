import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'data/db/app_database.dart';
import 'domain/models/models.dart';
import 'domain/services/challenge_service.dart';
import 'domain/services/opening_detector.dart';
import 'domain/services/pgn_importer.dart';
import 'presentation/challenges/challenges_screen.dart';
import 'presentation/games/games_screen.dart';
import 'presentation/games/import_screen.dart';
import 'presentation/openings/openings_screen.dart';
import 'presentation/review/review_screen.dart';
import 'presentation/settings/settings_screen.dart';

class ChessLabApp extends StatelessWidget {
  const ChessLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ChessLab',
      debugShowCheckedModeBanner: false,
      theme: buildChessLabTheme(),
      home: const _ChessLabHome(),
    );
  }
}

class _ChessLabHome extends StatefulWidget {
  const _ChessLabHome();

  @override
  State<_ChessLabHome> createState() => _ChessLabHomeState();
}

class _ChessLabHomeState extends State<_ChessLabHome> {
  int _tabIndex = 0; // Começa direto em Partidas (sem tela de login)
  bool _loading = true;

  String _username = '';
  int _engineDepth = 12;
  String _lastMonth = '';

  List<OpeningDef> _openings = const [];
  List<GameRecord> _games = const [];
  List<ChallengeRecord> _challenges = const [];
  Map<String, Set<String>> _challengeGames = const {};
  List<CreditEntry> _ledger = const [];

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    final openingsRaw = await rootBundle.loadString('assets/openings.json');
    final templatesRaw =
        await rootBundle.loadString('assets/challenge_templates.json');

    final openings = OpeningDetector.parseOpenings(openingsRaw);
    final templates = ChallengeService.parseTemplates(templatesRaw);
    final prefs = await AppDatabase.loadPreferences();
    final games = await AppDatabase.loadGames();
    final ledger = await AppDatabase.loadOrInitLedger();
    final challengeGames = await AppDatabase.loadChallengeGames();

    var currentMonth = prefs.lastMonth;
    final challenges = await AppDatabase.loadOrGenerateChallenges(
      templates,
      prefs.lastMonth,
      (m) async {
        currentMonth = m;
        await AppDatabase.savePreferences(
          username: prefs.username,
          engineDepth: prefs.engineDepth,
          lastMonth: m,
        );
      },
    );

    if (!mounted) return;
    setState(() {
      _openings = openings;
      _username = prefs.username;
      _engineDepth = prefs.engineDepth;
      _lastMonth = currentMonth;
      _games = games;
      _ledger = ledger;
      _challenges = challenges;
      _challengeGames = challengeGames;
      _loading = false;
    });
  }

  int get _credits {
    final total = _ledger.fold<int>(0, (sum, e) => sum + e.delta);
    return total < 0 ? 0 : total;
  }

  List<ChallengeProgressDelta> _evaluateChallenges(List<GameRecord> allGames) {
    final evalRes = ChallengeService.evaluateChallenges(
      challenges: _challenges,
      challengeGames: _challengeGames,
      allGames: allGames,
    );

    _challenges = evalRes.challenges;
    _challengeGames = evalRes.challengeGames;
    AppDatabase.saveChallenges(_challenges);
    AppDatabase.saveChallengeGames(_challengeGames);

    if (evalRes.newlyCompleted.isNotEmpty) {
      final now = DateTime.now().toIso8601String();
      final rewardEntries = evalRes.newlyCompleted
          .map(
            (c) => CreditEntry(
              id: 'reward_${c.id}_${DateTime.now().microsecondsSinceEpoch}',
              delta: c.reward,
              reason: 'Desafio · ${c.title}',
              refId: c.id,
              createdAt: now,
            ),
          )
          .toList();

      _ledger = [...rewardEntries, ..._ledger];
      AppDatabase.insertLedgerEntries(rewardEntries);

      final totalReward =
          evalRes.newlyCompleted.fold<int>(0, (s, c) => s + c.reward);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: ChessLabColors.ink,
            content: Text(
              'Desafio concluído! +$totalReward crédito(s) adicionados.',
              style: const TextStyle(color: ChessLabColors.surface),
            ),
          ),
        );
      }
    }

    return evalRes.progressed;
  }

  List<ChallengeProgressDelta> _commitImportedGames(List<GameRecord> newGames) {
    final updated = [...newGames, ..._games];
    setState(() => _games = updated);
    AppDatabase.upsertGames(newGames);
    final progressed = _evaluateChallenges(updated);
    setState(() {});
    return progressed;
  }

  void _importSampleGame() {
    final today = DateTime.now().toIso8601String().substring(0, 10).replaceAll('-', '.');
    final samplePgn = '''
[Event "Live Chess"]
[Site "Chess.com"]
[Date "$today"]
[White "cavalo_urbano"]
[Black "clara_knight"]
[Result "1-0"]
[ECO "C50"]
[WhiteElo "1284"]
[BlackElo "1260"]

1. e4 e5 2. Nf3 Nc6 3. Bc4 Bc5 4. c3 Nf6 5. d3 d6 6. O-O O-O 7. Bb3 a6 8. h3 Ba7 9. Nbd2 Ne7 10. Re1 Ng6 11. Nf1 c6 12. Ng3 Re8 13. d4 exd4 14. cxd4 d5 15. e5 Ne4 16. Nxe4 dxe4 17. Rxe4 Bf5 18. Re1 Qd7 19. Be3 Rad8 20. Qe2 1-0
''';
    final res = PgnImporter.parsePgnText(
      rawPgn: samplePgn,
      username: _username.isEmpty ? 'cavalo_urbano' : _username,
      existingIds: _games.map((g) => g.id).toSet(),
      openings: _openings,
    );
    if (res.candidates.isNotEmpty) {
      _commitImportedGames(res.candidates.map((c) => c.game).toList());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: ChessLabColors.ink,
          content: Text('Partida de exemplo importada!'),
        ),
      );
    }
  }

  void _openImport() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ImportScreen(
          username: _username,
          existingIds: _games.map((g) => g.id).toSet(),
          openings: _openings,
          onCommitGames: _commitImportedGames,
        ),
      ),
    );
  }

  void _openReview(GameRecord game, {required bool startAnalysis}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReviewScreen(
          game: game,
          credits: _credits,
          engineDepth: _engineDepth,
          openings: _openings,
          startAnalysisImmediately: startAnalysis,
          onGoChallenges: () => setState(() => _tabIndex = 1),
          onAnalysisComplete: (analyzedGame) {
            final wasAnalyzed = _games
                .firstWhere(
                  (g) => g.id == analyzedGame.id,
                  orElse: () => analyzedGame,
                )
                .analyzed;

            final updated = _games
                .map((g) => g.id == analyzedGame.id ? analyzedGame : g)
                .toList();
            setState(() => _games = updated);
            AppDatabase.upsertGames([analyzedGame]);

            if (!wasAnalyzed) {
              final entry = CreditEntry(
                id: 'analysis_${analyzedGame.id}_${DateTime.now().microsecondsSinceEpoch}',
                delta: -1,
                reason: 'Análise · vs. ${analyzedGame.opponentName}',
                refId: analyzedGame.id,
                createdAt: DateTime.now().toIso8601String(),
              );
              setState(() => _ledger = [entry, ..._ledger]);
              AppDatabase.insertLedgerEntries([entry]);
            }

            _evaluateChallenges(updated);
            setState(() {});
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: ChessLabColors.accent),
        ),
      );
    }

    final screens = [
      GamesScreen(
        games: _games,
        credits: _credits,
        onImport: _openImport,
        onImportSample: _importSampleGame,
        onReview: (g) => _openReview(g, startAnalysis: false),
        onAnalyze: (g) => _openReview(g, startAnalysis: true),
        onGoChallenges: () => setState(() => _tabIndex = 1),
      ),
      ChallengesScreen(
        challenges: _challenges,
        credits: _credits,
        onGoImport: _openImport,
      ),
      OpeningsScreen(games: _games),
      SettingsScreen(
        username: _username,
        engineDepth: _engineDepth,
        credits: _credits,
        ledger: _ledger,
        onUpdateUsername: (next) {
          setState(() => _username = next);
          AppDatabase.savePreferences(
            username: next,
            engineDepth: _engineDepth,
            lastMonth: _lastMonth,
          );
        },
        onUpdateDepth: (next) {
          setState(() => _engineDepth = next);
          AppDatabase.savePreferences(
            username: _username,
            engineDepth: next,
            lastMonth: _lastMonth,
          );
        },
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: ChessLabColors.surface,
        indicatorColor: ChessLabColors.accent,
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt, color: ChessLabColors.ink),
            label: 'Partidas',
          ),
          NavigationDestination(
            icon: Icon(Icons.track_changes_outlined),
            selectedIcon: Icon(Icons.track_changes, color: ChessLabColors.ink),
            label: 'Desafios',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book, color: ChessLabColors.ink),
            label: 'Aberturas',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings, color: ChessLabColors.ink),
            label: 'Ajustes',
          ),
        ],
      ),
    );
  }
}
