import 'package:flutter/material.dart';

import '../theme/t20_tokens.dart';

enum T20BadgeTom { neutro, destaque, sucesso, aviso, erro, magia }

/// Selo compacto com raio 4 (`T20Radius.pequeno`) e cores 100% vindas de `context.t20`.
class T20Badge extends StatelessWidget {
  const T20Badge({
    super.key,
    required this.texto,
    this.tom = T20BadgeTom.neutro,
    this.icone,
  });

  final String texto;
  final T20BadgeTom tom;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final tt = Theme.of(context).textTheme;

    final Color cor = switch (tom) {
      T20BadgeTom.neutro => tokens.textoSuave,
      T20BadgeTom.destaque => tokens.destaque,
      T20BadgeTom.sucesso => tokens.sucesso,
      T20BadgeTom.aviso => tokens.aviso,
      T20BadgeTom.erro => scheme.error,
      T20BadgeTom.magia => tokens.magia,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: T20Space.sm,
        vertical: T20Space.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.superficieAlt,
        borderRadius: BorderRadius.circular(T20Radius.pequeno),
        border: Border.all(color: cor, width: T20Stroke.sutil),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 14, color: cor),
            const SizedBox(width: T20Space.xs),
          ],
          Flexible(
            child: Text(
              texto,
              softWrap: true,
              style: tt.labelSmall?.copyWith(color: cor),
            ),
          ),
        ],
      ),
    );
  }
}
