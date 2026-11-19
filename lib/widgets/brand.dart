import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Logo SKKW: perisai navy di kotak amber
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: SkkwColors.amber500,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(Icons.shield_outlined, color: SkkwColors.navy900, size: size * 0.58),
    );
  }
}
