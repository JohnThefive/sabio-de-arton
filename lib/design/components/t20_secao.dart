import 'package:flutter/material.dart';

import '../theme/t20_tokens.dart';

/// Seção recolhível para telas de alta densidade (Ficha, Wizard, Modo Mestre).
class T20Secao extends StatelessWidget {
  const T20Secao({
    super.key,
    required this.titulo,
    required this.child,
    this.subtitulo,
    this.trailing,
    this.inicialmenteExpandida = true,
  });

  final String titulo;
  final String? subtitulo;
  final Widget? trailing;
  final Widget child;
  final bool inicialmenteExpandida;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final tt = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(T20Radius.medio),
        border: Border.all(color: tokens.bordaSutil, width: T20Stroke.sutil),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: inicialmenteExpandida,
        collapsedBackgroundColor: tokens.superficieAlt,
        backgroundColor: Theme.of(context).colorScheme.surface,
        tilePadding: const EdgeInsets.symmetric(
          horizontal: T20Space.md,
          vertical: T20Space.xs,
        ),
        childrenPadding: const EdgeInsets.all(T20Space.md),
        title: Text(titulo, style: tt.titleMedium),
        subtitle: subtitulo == null
            ? null
            : Text(subtitulo!, style: tt.bodySmall),
        trailing: trailing,
        children: [child],
      ),
    );
  }
}
