import 'package:flutter/material.dart';

import '../theme/t20_tokens.dart';

/// Layout mestre-detalhe responsivo sem cor literal:
/// - `< 600dp`: barra horizontal de seleção no topo + detalhe rolável abaixo.
/// - `>= 600dp`: lista lateral fixa (240dp) + detalhe rolável à direita.
class T20MestreDetalhe extends StatelessWidget {
  const T20MestreDetalhe({
    super.key,
    required this.listaVertical,
    required this.listaHorizontal,
    required this.detalhe,
    this.cabecalho,
  });

  final Widget listaVertical;
  final Widget listaHorizontal;
  final Widget detalhe;
  final Widget? cabecalho;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 600;
        if (wide) {
          return Column(
            children: [
              ?cabecalho,
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 248, child: listaVertical),
                    VerticalDivider(
                      width: 1,
                      thickness: T20Stroke.sutil,
                      color: tokens.bordaSutil,
                    ),
                    Expanded(child: detalhe),
                  ],
                ),
              ),
            ],
          );
        }

        return Column(
          children: [
            ?cabecalho,
            SizedBox(height: 84, child: listaHorizontal),
            Divider(
              height: 1,
              thickness: T20Stroke.sutil,
              color: tokens.bordaSutil,
            ),
            Expanded(child: detalhe),
          ],
        );
      },
    );
  }
}
