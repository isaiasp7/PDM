import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/models/models.dart';

/// Faixa horizontal deslizante de lances com auto-scroll para o lance ativo
/// e espaçamento vertical para o contorno nunca ser cortado.
class MoveStrip extends StatefulWidget {
  final List<String> movesSan;
  final int currentPly;
  final MoveClassification Function(int index)? getClassification;
  final ValueChanged<int> onSelectPly;

  const MoveStrip({
    super.key,
    required this.movesSan,
    required this.currentPly,
    this.getClassification,
    required this.onSelectPly,
  });

  @override
  State<MoveStrip> createState() => _MoveStripState();
}

class _MoveStripState extends State<MoveStrip> {
  final Map<int, GlobalKey> _keys = {};

  @override
  void didUpdateWidget(covariant MoveStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentPly != widget.currentPly && widget.currentPly > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToActive());
    }
  }

  void _scrollToActive() {
    final key = _keys[widget.currentPly];
    final ctx = key?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        alignment: 0.5,
      );
    }
  }

  (Color bg, Color fg) _colorsFor(MoveClassification cls) {
    switch (cls) {
      case MoveClassification.brilliant:
        return (const Color(0xFF6EDDD4), const Color(0xFF07645F));
      case MoveClassification.best:
      case MoveClassification.great:
        return (const Color(0xFF7ACB91), const Color(0xFF185E35));
      case MoveClassification.good:
        return (const Color(0xFFA6B66D), const Color(0xFF415A24));
      case MoveClassification.book:
        return (ChessLabColors.accentSoft, ChessLabColors.ink);
      case MoveClassification.inaccuracy:
        return (const Color(0xFFF0D65A), const Color(0xFF5A4C00));
      case MoveClassification.error:
        return (const Color(0xFFEF984E), const Color(0xFF6C300B));
      case MoveClassification.blunder:
        return (const Color(0xFFD64B42), Colors.white);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: List.generate(widget.movesSan.length, (index) {
            final ply = index + 1;
            final san = widget.movesSan[index];
            final cls = widget.getClassification?.call(index) ??
                MoveClassification.book;
            final (bg, fg) = _colorsFor(cls);
            final isCurrent = widget.currentPly == ply;
            final key = _keys.putIfAbsent(ply, () => GlobalKey());

            return Padding(
              padding: const EdgeInsets.only(right: 7),
              child: GestureDetector(
                key: key,
                onTap: () => widget.onSelectPly(ply),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 56),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(13),
                    border: isCurrent
                        ? Border.all(color: ChessLabColors.ink, width: 2)
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(index ~/ 2) + 1}${index.isEven ? '.' : '…'} ',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: fg.withValues(alpha: 0.7),
                        ),
                      ),
                      Text(
                        san,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
