import 'package:flutter/material.dart';

import '../theme/t20_tokens.dart';

/// Card base do Sábio de Arton: zero sombra, hierarquia por borda (1px sutil ou 1,5px ênfase).
class T20SurfaceCard extends StatelessWidget {
  const T20SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(T20Space.md),
    this.enfase = false,
    this.superficieAlt = false,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool enfase;
  final bool superficieAlt;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final bg = superficieAlt ? tokens.superficieAlt : scheme.surface;
    final borderColor = enfase ? tokens.bordaEnfase : tokens.bordaSutil;
    final borderWidth = enfase ? T20Stroke.enfase : T20Stroke.sutil;

    final content = Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(T20Radius.medio),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                borderRadius: BorderRadius.circular(T20Radius.medio),
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );

    if (semanticLabel == null) return content;
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: content,
    );
  }
}
