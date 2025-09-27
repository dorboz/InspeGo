import 'package:flutter/material.dart';

/// Logo circulaire, avec halo doux pour rester lisible sur les fonds animés.
/// - [size] = diamètre extérieur total.
/// - [padding] = marge intérieure autour de l’image.
/// - [showRing] = anneau fin décoratif.
class BrandLogo extends StatelessWidget {
  final double size;
  final double padding;
  final bool showRing;

  const BrandLogo({
    super.key,
    this.size = 140,
    this.padding = 12,
    this.showRing = true,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // halo lisible
        boxShadow: [
          BoxShadow(
            color: cs.surface.withOpacity(0.35),
            blurRadius: 22,
            spreadRadius: 4,
          ),
          BoxShadow(
            color: cs.secondary.withOpacity(0.20),
            blurRadius: 36,
            spreadRadius: 8,
          ),
        ],
        // anneau fin
        border: showRing
            ? Border.all(
                width: 2,
                color: cs.secondary.withOpacity(0.65),
              )
            : null,
        // fond semi-transparent pour contraster
        color: cs.surface.withOpacity(0.55),
      ),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: ClipOval(
          child: Image.asset(
            'assets/logo_go.png',
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
