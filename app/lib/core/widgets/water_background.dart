import 'package:flutter/material.dart';

import '../theme.dart';

class WaterBackground extends StatelessWidget {
  const WaterBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.bgTop,
            Color(0xFF140808),
            AppColors.bgBottom,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -50,
            child: _Blob(
              color: AppColors.primary.withValues(alpha: 0.18),
              size: 240,
            ),
          ),
          Positioned(
            bottom: -70,
            left: -60,
            child: _Blob(
              color: AppColors.primaryDark.withValues(alpha: 0.22),
              size: 280,
            ),
          ),
          Positioned(
            top: 120,
            left: -30,
            child: _Blob(
              color: Colors.white.withValues(alpha: 0.03),
              size: 160,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}
