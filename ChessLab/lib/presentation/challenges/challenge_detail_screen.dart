import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/models/models.dart';
import '../widgets/chessboard_widget.dart';
import '../widgets/move_strip.dart';

class ChallengeDetailScreen extends StatefulWidget {
  final ChallengeRecord challenge;
  final VoidCallback onImport;

  const ChallengeDetailScreen({
    super.key,
    required this.challenge,
    required this.onImport,
  });

  @override
  State<ChallengeDetailScreen> createState() => _ChallengeDetailScreenState();
}

class _ChallengeDetailScreenState extends State<ChallengeDetailScreen> {
  late final List<({String fen, String? san, String? from, String? to})>
      _positions;
  late final List<String> _moves;
  late int _ply;
  late bool _flipped;

  @override
  void initState() {
    super.initState();
    final study = widget.challenge.study;
    _moves = study?.moves ?? const ['e4', 'e5', 'Nf3', 'Nc6', 'Bc4'];
    _flipped = study?.orientation == UserColor.black;

    final list = <({String fen, String? san, String? from, String? to})>[];
    Position pos = Chess.initial;
    list.add((fen: pos.fen, san: null, from: null, to: null));

    for (final san in _moves) {
      final move = pos.parseSan(san);
      if (move != null) {
        pos = pos.play(move);
        String? fromName;
        String? toName;
        if (move is NormalMove) {
          fromName = move.from.name;
          toName = move.to.name;
        }
        list.add((fen: pos.fen, san: san, from: fromName, to: toName));
      }
    }

    _positions = list;
    _ply = _positions.length - 1;
  }

  @override
  Widget build(BuildContext context) {
    final current = _positions[_ply];
    final study = widget.challenge.study;
    final ratio =
        (widget.challenge.progress / widget.challenge.target).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChessLabColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: ChessLabColors.ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DESAFIO · ${widget.challenge.level.toUpperCase()}',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: ChessLabColors.muted,
              ),
            ),
            Text(
              widget.challenge.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: ChessLabColors.ink,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          ChessboardWidget(
            fen: current.fen,
            flipped: _flipped,
            lastMoveFrom: current.from,
            lastMoveTo: current.to,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ControlBtn(
                icon: Icons.first_page,
                onTap: () => setState(() => _ply = 0),
              ),
              _ControlBtn(
                icon: Icons.chevron_left,
                onTap: () =>
                    setState(() => _ply = (_ply - 1).clamp(0, _positions.length - 1)),
              ),
              SizedBox(
                width: 66,
                child: Center(
                  child: Text(
                    _ply == 0
                        ? 'Início'
                        : '${((_ply + 1) ~/ 2)}${_ply.isOdd ? '.' : '…'} ${current.san ?? ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ChessLabColors.ink,
                    ),
                  ),
                ),
              ),
              _ControlBtn(
                icon: Icons.chevron_right,
                onTap: () =>
                    setState(() => _ply = (_ply + 1).clamp(0, _positions.length - 1)),
              ),
              _ControlBtn(
                icon: Icons.last_page,
                onTap: () => setState(() => _ply = _positions.length - 1),
              ),
              _ControlBtn(
                icon: Icons.swap_vert,
                onTap: () => setState(() => _flipped = !_flipped),
              ),
            ],
          ),
          const SizedBox(height: 6),
          MoveStrip(
            movesSan: _moves,
            currentPly: _ply,
            onSelectPly: (selected) => setState(() => _ply = selected),
          ),
          if (study != null) ...[
            _StudyCard(
              eyebrow: 'IMPORTÂNCIA DA POSIÇÃO',
              title: 'Por que aprender isso?',
              body: study.importance,
            ),
            const SizedBox(height: 12),
            _StudyCard(
              eyebrow: 'MOMENTO CERTO',
              title: 'Quando usar na partida?',
              body: study.whenToUse,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ChessLabColors.accentSoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ideia-chave para lembrar',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ChessLabColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    study.keyIdea,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ChessLabColors.ink,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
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
                Text(
                  widget.challenge.description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ChessLabColors.muted,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
                          backgroundColor: ChessLabColors.subtle,
                          color: ChessLabColors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${widget.challenge.progress}/${widget.challenge.target}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ChessLabColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (widget.challenge.status == 'active') ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: ChessLabColors.ink,
                  foregroundColor: ChessLabColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: widget.onImport,
                icon: const Icon(Icons.upload_file),
                label: const Text(
                  'Importar partida para pontuar',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ControlBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ControlBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: ChessLabColors.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: ChessLabColors.border),
        ),
        child: Icon(icon, color: ChessLabColors.ink, size: 20),
      ),
    );
  }
}

class _StudyCard extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String body;

  const _StudyCard({
    required this.eyebrow,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ChessLabColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ChessLabColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
              color: ChessLabColors.muted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: ChessLabColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              fontSize: 12,
              color: ChessLabColors.muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
