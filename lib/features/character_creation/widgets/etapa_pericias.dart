import 'package:flutter/material.dart';

import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';

/// Etapa 6 — Perícias (respeita obrigatórias da classe, limite da classe, extras de INT e extras de Raça/Origem).
class EtapaPericias extends StatelessWidget {
  const EtapaPericias({super.key, required this.state, required this.cubit});

  final WizardState state;
  final WizardCubit cubit;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;
    final classe = state.classeSelecionada;

    if (classe == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(T20Space.xl),
          child: Text(
            'Escolha uma classe na etapa 2 para liberar a lista de perícias permitidas.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: tokens.textoSuave),
          ),
        ),
      );
    }

    final fixas = state.periciasFixasClasseIds;
    final opcoesObrig = state.periciasEscolhaObrigatoriaOpcoes;
    final escolhidaObrig = state.rascunho.periciaObrigatoriaEscolha;
    final permitidasClasse = state.periciasPermitidasClasseIds
        .where((id) => !fixas.contains(id) && id != escolhidaObrig)
        .toList(growable: false);
    final escolhidasClasse = state.periciasEscolhidasClasseIds;
    final limiteClasse = state.limitePericiasClasse;
    final limiteInt = state.limitePericiasInteligencia;
    final escolhidasInt = state.rascunho.periciasInteligenciaIds;
    final extrasRacaOrigem = state.periciasExtrasRacaOrigemIds;

    final calcPorId = state.calculada?.pericias ?? const {};

    String labelBadgePericia(String id) {
      final entry = state.resolverPericia(id);
      final calc = calcPorId[id];
      final nome = entry?.name ?? id;
      final atr = entry?.atributo.toUpperCase();
      final base = atr == null ? nome : '$nome · $atr';
      if (calc == null) return base;
      return '$base (${calc.totalFormatado})';
    }

    Widget buildCardPericia(
      String id, {
      required bool selecionada,
      required bool podeSelecionar,
      required VoidCallback? onTap,
      bool jaTreinadaOutraFonte = false,
      bool escolhaUnica = false,
    }) {
      final cs = Theme.of(context).colorScheme;
      final entry = state.resolverPericia(id);
      final calc = calcPorId[id];
      final nome = entry?.name ?? id;
      final titulo = calc == null ? nome : '$nome (${calc.totalFormatado})';
      final atr = entry?.atributo.toUpperCase();

      return Padding(
        padding: const EdgeInsets.only(bottom: T20Space.sm),
        child: Opacity(
          opacity: podeSelecionar ? 1 : 0.55,
          child: T20SurfaceCard(
            enfase: selecionada,
            superficieAlt: !podeSelecionar,
            onTap: podeSelecionar ? onTap : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        titulo,
                        style: textTheme.titleSmall?.copyWith(
                          color: selecionada ? cs.primary : tokens.destaque,
                        ),
                      ),
                    ),
                    const SizedBox(width: T20Space.xs),
                    Icon(
                      escolhaUnica
                          ? (selecionada
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked)
                          : (selecionada
                              ? Icons.check_box
                              : Icons.check_box_outline_blank),
                      size: 20,
                      color: selecionada ? cs.primary : tokens.textoSuave,
                    ),
                  ],
                ),
                const SizedBox(height: T20Space.xs),
                Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    if (atr != null)
                      T20Badge(texto: atr, tom: T20BadgeTom.destaque),
                    if (entry?.trainedOnly ?? false)
                      const T20Badge(
                        texto: 'Somente treinada',
                        tom: T20BadgeTom.aviso,
                      ),
                    if (entry?.armorPenalty ?? false)
                      const T20Badge(
                        texto: 'Pen. armadura',
                        tom: T20BadgeTom.neutro,
                      ),
                    if (jaTreinadaOutraFonte)
                      const T20Badge(
                        texto: 'Já treinada',
                        tom: T20BadgeTom.sucesso,
                      ),
                  ],
                ),
                if (entry != null && entry.description.isNotEmpty) ...[
                  const SizedBox(height: T20Space.xs),
                  Text(
                    entry.description,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textoSuave,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        T20Secao(
          titulo: '1. Obrigatórias de ${classe.name}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: T20Space.sm,
                runSpacing: T20Space.sm,
                children: fixas.map((id) {
                  return T20Badge(
                    texto: labelBadgePericia(id),
                    tom: T20BadgeTom.sucesso,
                  );
                }).toList(),
              ),
              if (opcoesObrig.isNotEmpty) ...[
                const SizedBox(height: T20Space.md),
                Text(
                  escolhidaObrig == null
                      ? 'Escolha 1 perícia obrigatória:'
                      : 'Perícia obrigatória escolhida (1/1):',
                  style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
                ),
                const SizedBox(height: T20Space.sm),
                ...opcoesObrig.map((id) {
                  return buildCardPericia(
                    id,
                    selecionada: escolhidaObrig == id,
                    podeSelecionar: true,
                    escolhaUnica: true,
                    onTap: () => cubit.selecionarPericiaObrigatoriaClasse(id),
                  );
                }),
              ],
            ],
          ),
        ),
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo:
              '2. Escolhas da classe (${escolhidasClasse.length}/$limiteClasse)',
          child: Column(
            children: permitidasClasse.map((id) {
              final sel = escolhidasClasse.contains(id);
              final jaEmOutraFonte = extrasRacaOrigem.contains(id);
              final podeSelecionar = sel ||
                  (!jaEmOutraFonte && escolhidasClasse.length < limiteClasse);

              return buildCardPericia(
                id,
                selecionada: sel,
                podeSelecionar: podeSelecionar,
                jaTreinadaOutraFonte: jaEmOutraFonte,
                onTap: () => cubit.alternarPericiaClasse(id),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo:
              '3. Extras por Inteligência (${escolhidasInt.length}/$limiteInt)',
          child: limiteInt <= 0
              ? Text(
                  'Seu modificador de Inteligência atual não concede perícias extras.',
                  style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
                )
              : Column(
                  children: state.pericias.map((p) {
                    final sel = escolhidasInt.contains(p.id);
                    final jaTreinadaPorOutraFonte = !sel &&
                        state.todasPericiasTreinadasSet.contains(p.id);
                    final podeSelecionar = sel ||
                        (!jaTreinadaPorOutraFonte &&
                            escolhidasInt.length < limiteInt);

                    return buildCardPericia(
                      p.id,
                      selecionada: sel,
                      podeSelecionar: podeSelecionar,
                      jaTreinadaOutraFonte: jaTreinadaPorOutraFonte,
                      onTap: () => cubit.alternarPericiaInteligencia(p.id),
                    );
                  }).toList(),
                ),
        ),
        if (extrasRacaOrigem.isNotEmpty) ...[
          const SizedBox(height: T20Space.lg),
          T20Secao(
            titulo: '4. Concedidas por Raça, Origem e Poderes',
            child: Wrap(
              spacing: T20Space.sm,
              runSpacing: T20Space.sm,
              children: extrasRacaOrigem.map((id) {
                return T20Badge(
                  texto: labelBadgePericia(id),
                  tom: T20BadgeTom.destaque,
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }
}
