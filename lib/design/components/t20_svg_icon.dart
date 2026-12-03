import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Renderiza um SVG vetorial dos assets (`assets/branding/` ou `assets/icons/...`)
/// com fallback elegante para ícone Material se o arquivo não existir.
class T20SvgIcon extends StatelessWidget {
  const T20SvgIcon({
    super.key,
    required this.assetPath,
    this.size = 24,
    this.color,
    this.fallbackIcon = Icons.shield_outlined,
  });

  final String assetPath;
  final double size;
  final Color? color;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.onSurface;
    return SvgPicture.asset(
      assetPath,
      width: size,
      height: size,
      colorFilter: color == null
          ? null
          : ColorFilter.mode(effectiveColor, BlendMode.srcIn),
      errorBuilder: (context, error, stackTrace) => Icon(
        fallbackIcon,
        size: size,
        color: effectiveColor,
      ),
    );
  }
}
