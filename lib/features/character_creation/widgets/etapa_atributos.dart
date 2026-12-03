import 'package:flutter/material.dart';

import '../../../core/rules/regras_atributos.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';

/// Etapa 3 — Atributos (compra de 10 pontos ou rolagem 4d6 com banco de valores e dropdown Escolher).
class EtapaAtributos extends StatelessWidget {
  const EtapaAtributos({super.key, required this.state, required this.cubit});

  final WizardState state;
  final WizardCubit cubit;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final compra = state.metodoAtributos == MetodoGeracaoAtributos.compraPontos;
    final calcAttrs = state.calculada?.atributos;
    final rolou = state.valoresRolados.length == 6;

    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        SegmentedButton<MetodoGeracaoAtributos>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: MetodoGeracaoAtributos.compraPontos,
              label: Text('Compra (10 pts)'),
            ),
            ButtonSegment(
              value: MetodoGeracaoAtributos.rolagemDados,
              label: Text('Rolagem (4d6)'),
            ),
          ],
          selected: {state.metodoAtributos},
          onSelectionChanged: (sel) =>
              cubit.selecionarMetodoAtributos(sel.first),
        ),
        const SizedBox(height: T20Space.md),
        T20SurfaceCard(
          superficieAlt: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Como funciona (T20 JdA)', style: textTheme.titleSmall),
              const SizedBox(height: T20Space.xs),
              Text(
                compra
                    ? 'Você começa com 0 em todos os atributos e tem 10 pontos para distribuir (de -1 a +4 antes da raça). Reduzir um atributo para -1 devolve 1 ponto.'
                    : 'Role 4d6, descarte o menor dado e some os outros três (6 vezes), convertendo cada soma em modificador. Se os 6 valores não somarem pelo menos 6, o menor é rerrolado automaticamente até atingir 6 ou mais.',
                style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
              ),
            ],
          ),
        ),
        const SizedBox(height: T20Space.md),
        if (!compra && !rolou)
          _buildEstadoInicialRolagem(context)
        else ...[
          if (compra)
            T20SurfaceCard(
              enfase: true,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pontos disponíveis', style: textTheme.titleSmall),
                        Text(
                          'Faixa permitida: -1 a +4 antes dos bônus raciais.',
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textoSuave,
                          ),
                        ),
                      ],
                    ),
                  ),
                  T20Badge(
                    texto: '${state.pontosRestantesCompra} / 10',
                    tom: state.pontosRestantesCompra == 0
                        ? T20BadgeTom.sucesso
                        : T20BadgeTom.destaque,
                  ),
                ],
              ),
            )
          else
            _buildBancoValoresRolados(context),
          const SizedBox(height: T20Space.md),
          ...AtributosT20.siglas.map((sigla) {
            final base = state.rascunho.atributosBase[sigla] ?? 0;
            final total = calcAttrs?[sigla]?.total ?? base;
            final bonusRaca = total - base;

            return Padding(
              padding: const EdgeInsets.only(bottom: T20Space.sm),
              child: T20SurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: T20Space.md,
                  vertical: T20Space.sm,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      child: Text(sigla, style: textTheme.titleMedium),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AtributosT20.nomes[sigla] ?? sigla,
                            style: textTheme.bodyMedium,
                          ),
                          if (bonusRaca != 0)
                            Text(
                              'Raça: ${bonusRaca > 0 ? '+$bonusRaca' : bonusRaca} → Final: ${total >= 0 ? '+$total' : total}',
                              style: textTheme.bodySmall?.copyWith(
                                color:
                                    bonusRaca > 0 ? tokens.sucesso : cs.error,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (compra) ...[
                      IconButton(
                        tooltip: 'Diminuir $sigla',
                        onPressed: () => cubit.alterarAtributoCompra(sigla, -1),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      SizedBox(
                        width: 36,
                        child: Text(
                          base >= 0 ? '+$base' : '$base',
                          textAlign: TextAlign.center,
                          style: textTheme.titleMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Aumentar $sigla',
                        onPressed: () => cubit.alterarAtributoCompra(sigla, 1),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ] else
                      _buildDropdownRolagem(context, sigla),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildEstadoInicialRolagem(BuildContext context) {
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return T20SurfaceCard(
      enfase: true,
      padding: const EdgeInsets.all(T20Space.xl),
      child: Column(
        children: [
          Icon(Icons.casino_outlined, size: 48, color: tokens.destaque),
          const SizedBox(height: T20Space.md),
          Text(
            'Role 4d6 e descarte o menor',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: T20Space.xs),
          Text(
            'Os 6 modificadores gerados sempre somam 6 ou mais. Depois de rolar, '
            'você escolhe livremente em qual atributo colocar cada valor.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
          ),
          const SizedBox(height: T20Space.lg),
          FilledButton.icon(
            onPressed: () => cubit.rolarAtributos4d6(),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Rolar dados'),
          ),
        ],
      ),
    );
  }

  Widget _buildBancoValoresRolados(BuildContext context) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final usados = state.atribuicaoRolagem.values.toSet();

    return T20SurfaceCard(
      enfase: true,
      superficieAlt: true,
      child: Column(
        children: [
          Text('Valores disponíveis', style: textTheme.titleSmall),
          const SizedBox(height: T20Space.sm),
          Wrap(
            spacing: T20Space.xs,
            runSpacing: T20Space.xs,
            alignment: WrapAlignment.center,
            children: List.generate(state.valoresRolados.length, (idx) {
              final v = state.valoresRolados[idx];
              final usado = usados.contains(idx);
              final texto = v >= 0 ? '+$v' : '$v';
              return Opacity(
                opacity: usado ? 0.38 : 1,
                child: Container(
                  width: 44,
                  padding: const EdgeInsets.symmetric(vertical: T20Space.sm),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(T20Radius.medio),
                    border: Border.all(
                      color: usado ? tokens.bordaSutil : tokens.bordaEnfase,
                      width: T20Stroke.sutil,
                    ),
                  ),
                  child: Text(
                    texto,
                    style: textTheme.titleSmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: T20Space.sm),
          TextButton.icon(
            onPressed: () => cubit.rolarAtributos4d6(),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Não gostou? Rolar novamente'),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownRolagem(BuildContext context, String sigla) {
    final indiceAtual = state.atribuicaoRolagem[sigla];
    final usadosPorOutros = state.atribuicaoRolagem.entries
        .where((e) => e.key != sigla)
        .map((e) => e.value)
        .toSet();

    final itens = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('Escolher')),
      for (var i = 0; i < state.valoresRolados.length; i++)
        if (!usadosPorOutros.contains(i))
          DropdownMenuItem<int?>(
            value: i,
            child: Text(
              state.valoresRolados[i] >= 0
                  ? '+${state.valoresRolados[i]}'
                  : '${state.valoresRolados[i]}',
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
    ];

    return DropdownButtonHideUnderline(
      child: DropdownButton<int?>(
        value: indiceAtual,
        items: itens,
        onChanged: (idx) => cubit.atribuirIndiceRolagem(sigla, idx),
      ),
    );
  }
}
