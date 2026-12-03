import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/rules/regras_atributos.dart';
import '../../design/theme/t20_tokens.dart';
import 'widgets/etapa_atributos.dart';
import 'widgets/etapa_classe.dart';
import 'widgets/etapa_divindade.dart';
import 'widgets/etapa_equipamento.dart';
import 'widgets/etapa_magias.dart';
import 'widgets/etapa_origem.dart';
import 'widgets/etapa_pericias.dart';
import 'widgets/etapa_personalizacao.dart';
import 'widgets/etapa_raca.dart';
import 'wizard_cubit.dart';

/// Wizard v2 bidirecional de criação de personagem (9 etapas T20 JdA).
/// Espera um `BlocProvider<WizardCubit>` acima na árvore (como em `HomeScreen`).
class WizardScreen extends StatelessWidget {
  const WizardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return BlocBuilder<WizardCubit, WizardState>(
      builder: (context, state) {
        final cubit = context.read<WizardCubit>();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Criar personagem'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: T20Space.lg),
                child: Center(
                  child: Text(
                    '${state.etapaAtual + 1}/${WizardState.totalEtapas}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: cs.onPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(44),
              child: SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: T20Space.lg,
                    vertical: T20Space.xs,
                  ),
                  itemCount: WizardState.totalEtapas,
                  separatorBuilder: (_, _) => const SizedBox(width: T20Space.xs),
                  itemBuilder: (context, i) {
                    final ativa = i == state.etapaAtual;
                    return ChoiceChip(
                      label: Text('${i + 1}. ${WizardState.titulosEtapas[i]}'),
                      selected: ativa,
                      onSelected: (_) => cubit.irParaEtapa(i),
                    );
                  },
                ),
              ),
            ),
          ),
          body: SafeArea(
            child: state.carregando
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      _BarraAtributosWizard(state: state),
                      if (state.erro != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: T20Space.lg,
                            vertical: T20Space.sm,
                          ),
                          color: cs.errorContainer,
                          child: Text(
                            state.erro!,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: cs.onErrorContainer),
                          ),
                        ),
                      Expanded(child: _buildEtapaAtual(state, cubit)),
                      _buildBarraInferior(context, state, cubit),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildEtapaAtual(WizardState state, WizardCubit cubit) {
    return switch (state.etapaAtual) {
      0 => EtapaRaca(state: state, cubit: cubit),
      1 => EtapaClasse(state: state, cubit: cubit),
      2 => EtapaAtributos(state: state, cubit: cubit),
      3 => EtapaOrigem(state: state, cubit: cubit),
      4 => EtapaDivindade(state: state, cubit: cubit),
      5 => EtapaPericias(state: state, cubit: cubit),
      6 => EtapaEquipamento(state: state, cubit: cubit),
      7 => EtapaMagias(state: state, cubit: cubit),
      _ => EtapaPersonalizacao(state: state, cubit: cubit),
    };
  }

  Widget _buildBarraInferior(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final tokens = context.t20;
    final ultima = state.etapaAtual == WizardState.totalEtapas - 1;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: T20Space.lg,
        vertical: T20Space.md,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(color: tokens.bordaSutil, width: T20Stroke.sutil),
        ),
      ),
      child: Row(
        children: [
          if (state.etapaAtual > 0)
            OutlinedButton.icon(
              onPressed: cubit.voltar,
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Voltar'),
            )
          else
            const SizedBox.shrink(),
          const Spacer(),
          if (ultima)
            FilledButton.icon(
              onPressed: state.salvando
                  ? null
                  : () async {
                      final salva = await cubit.salvarPersonagem();
                      if (salva != null && context.mounted) {
                        Navigator.of(context).pop(true);
                      }
                    },
              icon: const Icon(Icons.check, size: 18),
              label: Text(state.salvando ? 'Salvando...' : 'Criar personagem'),
            )
          else
            FilledButton.icon(
              onPressed: cubit.avancar,
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: const Text('Avançar'),
            ),
        ],
      ),
    );
  }
}

class _BarraAtributosWizard extends StatelessWidget {
  const _BarraAtributosWizard({required this.state});

  final WizardState state;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final calcAttrs = state.calculada?.atributos;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: T20Space.sm,
        vertical: T20Space.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.superficieAlt,
        border: Border(
          bottom: BorderSide(color: tokens.bordaSutil, width: T20Stroke.sutil),
        ),
      ),
      child: Row(
        children: AtributosT20.siglas.map((sigla) {
          final base = state.rascunho.atributosBase[sigla] ?? 0;
          final total = calcAttrs?[sigla]?.total ?? base;
          final bonus = total - base;
          final corValor = bonus > 0
              ? tokens.sucesso
              : (bonus < 0 ? cs.error : cs.onSurface);
          final textoValor = total >= 0 ? '+$total' : '$total';

          return Expanded(
            child: Semantics(
              label: '$sigla $textoValor',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    sigla,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.textoSuave,
                    ),
                  ),
                  Text(
                    textoValor,
                    style: textTheme.titleSmall?.copyWith(
                      color: corValor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
