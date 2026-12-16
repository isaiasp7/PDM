import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/models/models.dart';
import 'ledger_screen.dart';

class SettingsScreen extends StatefulWidget {
  final String username;
  final int engineDepth;
  final int credits;
  final List<CreditEntry> ledger;
  final ValueChanged<String> onUpdateUsername;
  final ValueChanged<int> onUpdateDepth;

  const SettingsScreen({
    super.key,
    required this.username,
    required this.engineDepth,
    required this.credits,
    required this.ledger,
    required this.onUpdateUsername,
    required this.onUpdateDepth,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _editing = false;
  bool _showAbout = false;
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.username);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initials = (widget.username.isEmpty ? 'CL' : widget.username)
        .substring(0, widget.username.length >= 2 ? 2 : 1)
        .toUpperCase();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChessLabColors.background,
        elevation: 0,
        toolbarHeight: 78,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PREFERÊNCIAS',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: ChessLabColors.muted,
              ),
            ),
            Text(
              'Ajustes',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.8,
                color: ChessLabColors.ink,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: ChessLabColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ChessLabColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ChessLabColors.accent,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: ChessLabColors.surface,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'chess.com',
                        style: TextStyle(
                          fontSize: 10,
                          color: ChessLabColors.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (_editing)
                        TextField(
                          controller: _controller,
                          autofocus: true,
                          style: const TextStyle(fontSize: 13),
                          decoration: const InputDecoration(
                            isDense: true,
                            hintText: 'seu_usuario',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            border: OutlineInputBorder(),
                          ),
                        )
                      else
                        Text(
                          widget.username.isEmpty
                              ? 'Definir usuário do chess.com'
                              : widget.username,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () {
                    if (_editing) {
                      widget.onUpdateUsername(_controller.text.trim());
                    }
                    setState(() => _editing = !_editing);
                  },
                  icon: Icon(_editing ? Icons.check : Icons.person_outline),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'ANÁLISE',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
              color: ChessLabColors.muted,
            ),
          ),
          const SizedBox(height: 10),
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
                  'Profundidade da análise',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Mais profundidade leva mais tempo.',
                  style: TextStyle(fontSize: 11, color: ChessLabColors.muted),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: ChessLabColors.subtle,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [10, 12, 14, 16].map((d) {
                      final active = widget.engineDepth == d;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => widget.onUpdateDepth(d),
                          child: Container(
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: active
                                  ? ChessLabColors.ink
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Text(
                              '$d',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: active
                                    ? ChessLabColors.surface
                                    : ChessLabColors.muted,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'CRÉDITOS E INFORMAÇÕES',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.3,
              color: ChessLabColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: ChessLabColors.accentSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.receipt_long_outlined,
                  color: ChessLabColors.ink),
            ),
            title: const Text(
              'Extrato de créditos',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Ganhos e análises',
              style: TextStyle(fontSize: 11, color: ChessLabColors.muted),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => LedgerScreen(
                  credits: widget.credits,
                  entries: widget.ledger,
                ),
              ),
            ),
          ),
          const Divider(color: ChessLabColors.border),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: ChessLabColors.accentSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.info_outline, color: ChessLabColors.ink),
            ),
            title: const Text(
              'Sobre o ChessLab',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Análise local e desafios mensais',
              style: TextStyle(fontSize: 11, color: ChessLabColors.muted),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => setState(() => _showAbout = !_showAbout),
          ),
          if (_showAbout)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ChessLabColors.accentSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'ChessLab v1.0 · Paleta Bege Clássico. Importe arquivos PGN do chess.com, revise seus lances offline e ganhe créditos cumprindo desafios de abertura.',
                style: TextStyle(fontSize: 11, color: ChessLabColors.muted),
              ),
            ),
          const SizedBox(height: 24),
          const Text(
            'O ChessLab é uma ferramenta independente e não possui vínculo com o chess.com.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: ChessLabColors.muted),
          ),
        ],
      ),
    );
  }
}
