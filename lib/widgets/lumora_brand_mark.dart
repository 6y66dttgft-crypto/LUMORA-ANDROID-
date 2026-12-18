import 'package:flutter/material.dart';

/// Compact LUMORA identity mark: a crowned silhouette framed by teal and gold.
class LumoraBrandMark extends StatelessWidget {
  final double size;
  const LumoraBrandMark({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size * .88,
          height: size * .88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF173D3B), Color(0xFF090F13)],
            ),
            border: Border.all(color: const Color(0xFFD8B765), width: size * .025),
            boxShadow: [
              BoxShadow(color: const Color(0xFF27D7C2).withValues(alpha: .18), blurRadius: size * .22),
              BoxShadow(color: const Color(0xFFD8B765).withValues(alpha: .14), blurRadius: size * .28),
            ],
          ),
        ),
        Icon(Icons.face_3_rounded, size: size * .58, color: const Color(0xFF27D7C2)),
        Positioned(
          top: size * .035,
          child: Icon(Icons.workspace_premium_rounded, size: size * .34, color: const Color(0xFFFFD98A)),
        ),
      ],
    ),
  );
}
