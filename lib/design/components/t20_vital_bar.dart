import 'package:flutter/material.dart';

import '../theme/t20_tokens.dart';

/// Barra fixa de Vitais (PV, PM e Defesa) — ponto focal memorável da Ficha Viva.
/// Componente burro: recebe valores e callbacks de ajuste rápido.
class T20VitalBar extends StatelessWidget {
  const T20VitalBar({
    super.key,
    required this.pvAtual,
    required this.pvMax,
    required this.pmAtual,
    required this.pmMax,
    required this.defesa,
    required this.onAjustarPv,
    required this.onAjustarPm,
    required this.onTapDefesa,
    this.onTapPv,
    this.onTapPm,
  });

  final int pvAtual;
  final int pvMax;
  final int pmAtual;
  final int pmMax;
  final int defesa;
  final ValueChanged<int> onAjustarPv;
  final ValueChanged<int> onAjustarPm;
  final VoidCallback onTapDefesa;
  final VoidCallback? onTapPv;
  final VoidCallback? onTapPm;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(T20Space.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          bottom: BorderSide(
            color: tokens.bordaEnfase,
            width: T20Stroke.enfase,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: _VitalRecurso(
              sigla: 'PV',
              atual: pvAtual,
              maximo: pvMax,
              corBarra: tokens.vitalPv,
              onMenos: () => onAjustarPv(-1),
              onMais: () => onAjustarPv(1),
              onTap: onTapPv,
            ),
          ),
          const SizedBox(width: T20Space.sm),
          Expanded(
            flex: 4,
            child: _VitalRecurso(
              sigla: 'PM',
              atual: pmAtual,
              maximo: pmMax,
              corBarra: tokens.vitalPm,
              onMenos: () => onAjustarPm(-1),
              onMais: () => onAjustarPm(1),
              onTap: onTapPm,
            ),
          ),
          const SizedBox(width: T20Space.sm),
          Expanded(
            flex: 3,
            child: Semantics(
              button: true,
              label: 'Defesa $defesa. Toque para ver composição.',
              child: InkWell(
                borderRadius: BorderRadius.circular(T20Radius.medio),
                onTap: onTapDefesa,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 68),
                  padding: const EdgeInsets.symmetric(
                    horizontal: T20Space.sm,
                    vertical: T20Space.xs,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.superficieAlt,
                    borderRadius: BorderRadius.circular(T20Radius.medio),
                    border: Border.all(
                      color: tokens.bordaEnfase,
                      width: T20Stroke.enfase,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Defesa', style: Theme.of(context).textTheme.labelMedium),
                      Text(
                        '$defesa',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: tokens.destaque,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VitalRecurso extends StatelessWidget {
  const _VitalRecurso({
    required this.sigla,
    required this.atual,
    required this.maximo,
    required this.corBarra,
    required this.onMenos,
    required this.onMais,
    this.onTap,
  });

  final String sigla;
  final int atual;
  final int maximo;
  final Color corBarra;
  final VoidCallback onMenos;
  final VoidCallback onMais;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final tt = Theme.of(context).textTheme;
    final progresso = maximo <= 0 ? 0.0 : (atual / maximo).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: T20Space.sm,
        vertical: T20Space.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.superficieAlt,
        borderRadius: BorderRadius.circular(T20Radius.medio),
        border: Border.all(color: tokens.bordaSutil, width: T20Stroke.sutil),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _MicroBotao(
                icone: Icons.remove,
                tooltip: 'Reduzir $sigla',
                onPressed: onMenos,
              ),
              Expanded(
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(T20Radius.pequeno),
                  child: Column(
                    children: [
                      Text(sigla, style: tt.labelSmall),
                      Text(
                        '$atual/$maximo',
                        style: tt.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              _MicroBotao(
                icone: Icons.add,
                tooltip: 'Aumentar $sigla',
                onPressed: onMais,
              ),
            ],
          ),
          const SizedBox(height: T20Space.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(T20Radius.pequeno),
            child: LinearProgressIndicator(
              value: progresso,
              minHeight: 5,
              color: corBarra,
              backgroundColor: Theme.of(context).colorScheme.surface,
            ),
          ),
        ],
      ),
    );
  }
}

class _MicroBotao extends StatelessWidget {
  const _MicroBotao({
    required this.icone,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icone;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 48,
      child: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 18,
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icone),
      ),
    );
  }
}
