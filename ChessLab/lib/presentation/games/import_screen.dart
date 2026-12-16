import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/models/models.dart';
import '../../domain/services/challenge_service.dart';
import '../../domain/services/pgn_importer.dart';

class ImportScreen extends StatefulWidget {
  final String username;
  final Set<String> existingIds;
  final List<OpeningDef> openings;
  final List<ChallengeProgressDelta> Function(List<GameRecord> newGames)
      onCommitGames;

  const ImportScreen({
    super.key,
    required this.username,
    required this.existingIds,
    required this.openings,
    required this.onCommitGames,
  });

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  String _mode = 'file'; // file | text
  final TextEditingController _textController = TextEditingController();
  String? _errorMsg;
  List<ParsedGameCandidate>? _pendingColorCandidates;
  int _pendingDuplicates = 0;
  int _pendingInvalid = 0;

  ({
    int totalRead,
    int added,
    int duplicates,
    int invalid,
    List<ChallengeProgressDelta> progressed,
  })? _summary;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _finalize(
    List<ParsedGameCandidate> candidates,
    int duplicates,
    int invalid,
  ) {
    final games = candidates.map((c) => c.game).toList();
    final progressed = widget.onCommitGames(games);
    setState(() {
      _pendingColorCandidates = null;
      _summary = (
        totalRead: games.length + duplicates,
        added: games.length,
        duplicates: duplicates,
        invalid: invalid,
        progressed: progressed,
      );
    });
  }

  void _processPgn(String raw) {
    setState(() => _errorMsg = null);
    final res = PgnImporter.parsePgnText(
      rawPgn: raw,
      username: widget.username,
      existingIds: widget.existingIds,
      openings: widget.openings,
    );

    if (res.candidates.isEmpty &&
        res.duplicatesCount == 0 &&
        res.errors.isNotEmpty) {
      setState(() => _errorMsg = res.errors.first);
      return;
    }

    if (res.candidates.isEmpty && res.duplicatesCount > 0) {
      setState(() {
        _summary = (
          totalRead: res.duplicatesCount,
          added: 0,
          duplicates: res.duplicatesCount,
          invalid: res.invalidCount,
          progressed: const [],
        );
      });
      return;
    }

    final needsChoice = res.candidates.any((c) => c.needsColorChoice);
    if (needsChoice) {
      setState(() {
        _pendingColorCandidates = res.candidates;
        _pendingDuplicates = res.duplicatesCount;
        _pendingInvalid = res.invalidCount;
      });
      return;
    }

    _finalize(res.candidates, res.duplicatesCount, res.invalidCount);
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pgn', 'txt'],
      );
      if (result.isEmpty) return;
      final path = result.first.path;
      if (path == null) return;
      final content = await File(path).readAsString();
      _processPgn(content);
    } catch (_) {
      setState(() => _errorMsg = 'Não foi possível ler o arquivo selecionado.');
    }
  }

  void _resolveColor(UserColor chosen) {
    final pending = _pendingColorCandidates;
    if (pending == null) return;
    final resolved = pending
        .map(
          (c) => c.needsColorChoice
              ? ParsedGameCandidate(
                  game: c.game.copyWith(userColor: chosen),
                  needsColorChoice: false,
                )
              : c,
        )
        .toList();
    _finalize(resolved, _pendingDuplicates, _pendingInvalid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChessLabColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: ChessLabColors.ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'NOVA LEITURA',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: ChessLabColors.muted,
              ),
            ),
            Text(
              'Importar PGN',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: ChessLabColors.ink,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: _summary == null
            ? [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: ChessLabColors.subtle,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SegmentBtn(
                          label: 'Arquivo .pgn',
                          active: _mode == 'file',
                          onTap: () => setState(() => _mode = 'file'),
                        ),
                      ),
                      Expanded(
                        child: _SegmentBtn(
                          label: 'Colar texto',
                          active: _mode == 'text',
                          onTap: () => setState(() => _mode = 'text'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (_mode == 'file')
                  GestureDetector(
                    onTap: _pickFile,
                    child: Container(
                      height: 240,
                      decoration: BoxDecoration(
                        color: ChessLabColors.surface.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: ChessLabColors.accent,
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: ChessLabColors.accent,
                              borderRadius: BorderRadius.circular(17),
                            ),
                            child: const Icon(
                              Icons.upload_file,
                              color: ChessLabColors.surface,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Escolher arquivo',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: ChessLabColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Selecione um ou vários jogos em .pgn',
                            style: TextStyle(
                              fontSize: 11,
                              color: ChessLabColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  TextField(
                    controller: _textController,
                    maxLines: 11,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: ChessLabColors.ink,
                    ),
                    decoration: InputDecoration(
                      hintText:
                          'Cole aqui o texto PGN exportado do chess.com...',
                      filled: true,
                      fillColor: ChessLabColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide:
                            const BorderSide(color: ChessLabColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide:
                            const BorderSide(color: ChessLabColors.border),
                      ),
                    ),
                  ),
                if (_errorMsg != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEA),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      _errorMsg!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF8A231C),
                      ),
                    ),
                  ),
                ],
                if (_pendingColorCandidates != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: ChessLabColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: ChessLabColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'De que lado você jogou?',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: ChessLabColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Seu usuário (${widget.username.isEmpty ? "não configurado" : widget.username}) não apareceu nos cabeçalhos.',
                          style: const TextStyle(
                            fontSize: 11,
                            color: ChessLabColors.muted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    _resolveColor(UserColor.white),
                                child: const Text('Brancas'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    _resolveColor(UserColor.black),
                                child: const Text('Pretas'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: ChessLabColors.muted,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Suas partidas ficam salvas apenas localmente neste aparelho.',
                        style: TextStyle(
                          fontSize: 11,
                          color: ChessLabColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_mode == 'text' && _pendingColorCandidates == null) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ChessLabColors.ink,
                        foregroundColor: ChessLabColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => _processPgn(_textController.text),
                      child: const Text(
                        'Importar partidas',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ]
            : [
                const SizedBox(height: 24),
                Center(
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: ChessLabColors.accent,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: const Icon(
                      Icons.check,
                      size: 38,
                      color: ChessLabColors.surface,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Center(
                  child: Text(
                    'IMPORTAÇÃO CONCLUÍDA',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: ChessLabColors.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    '${_summary!.totalRead} ${_summary!.totalRead == 1 ? "partida lida" : "partidas lidas"}',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: ChessLabColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    '${_summary!.added} nova(s) adicionada(s)'
                    '${_summary!.duplicates > 0 ? " · ${_summary!.duplicates} duplicada(s) ignorada(s)" : ""}'
                    '${_summary!.invalid > 0 ? " · ${_summary!.invalid} inválida(s)" : ""}.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ChessLabColors.muted,
                    ),
                  ),
                ),
                if (_summary!.progressed.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: ChessLabColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: ChessLabColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Desafios que avançaram',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ChessLabColors.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ..._summary!.progressed.map(
                          (item) => Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(color: ChessLabColors.border),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.track_changes,
                                  size: 20,
                                  color: ChessLabColors.ink,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.challenge.title,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        '${item.challenge.progress} de ${item.challenge.target}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: ChessLabColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '+${item.delta}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: ChessLabColors.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ChessLabColors.ink,
                      foregroundColor: ChessLabColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Ver minhas partidas',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
      ),
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SegmentBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? ChessLabColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? ChessLabColors.ink : ChessLabColors.muted,
          ),
        ),
      ),
    );
  }
}
