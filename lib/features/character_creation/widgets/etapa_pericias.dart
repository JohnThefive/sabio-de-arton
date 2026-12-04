import 'package:flutter/material.dart';

import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';
import 'seletores_t20_modals.dart';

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

    Widget buildCardPericia(
      String id, {
      required bool selecionada,
      required bool podeSelecionar,
      required VoidCallback? onTap,
      bool jaTreinadaOutraFonte = false,
      bool escolhaUnica = false,
      bool obrigatoria = false,
      String? badgeFixaTexto,
    }) {
      final entry = state.resolverPericia(id);
      final calc = calcPorId[id];
      final nome = entry?.name ?? id;
      final titulo = calc == null ? nome : '$nome (${calc.totalFormatado})';

      return T20PericiaDetalheCard(
        titulo: titulo,
        atributo: entry?.atributo.toUpperCase(),
        trainedOnly: entry?.trainedOnly ?? false,
        armorPenalty: entry?.armorPenalty ?? false,
        jaTreinadaOutraFonte: jaTreinadaOutraFonte,
        obrigatoria: obrigatoria,
        badgeFixaTexto: badgeFixaTexto,
        escolhaUnica: escolhaUnica,
        descricao: entry?.description,
        selecionada: selecionada,
        podeSelecionar: podeSelecionar,
        onTap: onTap,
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
              ...fixas.map((id) {
                return buildCardPericia(
                  id,
                  selecionada: true,
                  podeSelecionar: false,
                  obrigatoria: true,
                  onTap: null,
                );
              }),
              if (opcoesObrig.isNotEmpty) ...[
                if (fixas.isNotEmpty) const SizedBox(height: T20Space.sm),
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
            child: Column(
              children: extrasRacaOrigem.map((id) {
                return buildCardPericia(
                  id,
                  selecionada: true,
                  podeSelecionar: false,
                  obrigatoria: true,
                  badgeFixaTexto: 'Concedida',
                  onTap: null,
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }
}
