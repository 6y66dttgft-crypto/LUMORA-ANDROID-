import 'package:flutter/material.dart';

/// Royal LUMORA monogram in black, champagne gold and turquoise.
class LumoraBrandMark extends StatelessWidget {
  final double size;
  const LumoraBrandMark({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF173D3B), Color(0xFF05090D), Color(0xFF111820)],
        ),
        border: Border.all(color: const Color(0xFFE3C47D), width: size * .035),
        boxShadow: [
          BoxShadow(color: const Color(0xFF20D8C5).withValues(alpha: .22), blurRadius: size * .24),
          BoxShadow(color: const Color(0xFFE3C47D).withValues(alpha: .18), blurRadius: size * .30),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.diamond_rounded, size: size * .73, color: const Color(0xFF20D8C5).withValues(alpha: .18)),
          Text('L', style: TextStyle(
            fontSize: size * .63,
            height: 1,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            color: const Color(0xFFE3C47D),
            shadows: const [Shadow(color: Color(0xFF20D8C5), blurRadius: 12)],
          )),
          Positioned(
            top: size * .055,
            child: Icon(Icons.workspace_premium_rounded, size: size * .30, color: const Color(0xFFFFE5A6)),
          ),
        ],
      ),
    ),
  );
}
