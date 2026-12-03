import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/rules/validador_divindade.dart';
import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';
import 'seletores_t20_modals.dart';

/// Etapa 5 — Lista vertical de divindades (com Modo Estrito/Livre e tela dedicada de detalhes).
class EtapaDivindade extends StatelessWidget {
  const EtapaDivindade({super.key, required this.state, required this.cubit});

  final WizardState state;
  final WizardCubit cubit;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final selecionada = state.divindadeSelecionada;
    final obrigatoria = state.devocaoObrigatoria;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: T20Space.lg,
            vertical: T20Space.xs,
          ),
          decoration: BoxDecoration(
            color: tokens.superficieAlt,
            border: Border(
              bottom: BorderSide(color: tokens.bordaSutil, width: T20Stroke.sutil),
            ),
          ),
          child: Row(
            children: [
              Switch(
                value: state.modoEstritoDevocao,
                onChanged: cubit.alternarModoEstritoDevocao,
              ),
              const SizedBox(width: T20Space.xs),
              Expanded(
                child: Text(
                  state.modoEstritoDevocao
                      ? 'Modo estrito (regras oficiais T20)'
                      : 'Modo livre (homebrew)',
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(T20Space.lg),
            itemCount: state.divindades.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: T20Space.sm),
            itemBuilder: (context, i) {
              if (i == 0) {
                final semDeus = selecionada == null;
                return Opacity(
                  opacity: obrigatoria ? 0.55 : 1,
                  child: T20SurfaceCard(
                    enfase: semDeus && !obrigatoria,
                    onTap: obrigatoria
                        ? null
                        : () => cubit.selecionarDivindade(null),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: tokens.superficieAlt,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: tokens.bordaSutil,
                              width: T20Stroke.sutil,
                            ),
                          ),
                          child: Icon(
                            obrigatoria
                                ? Icons.lock_outline
                                : Icons.block_outlined,
                            size: 20,
                            color: obrigatoria ? cs.error : tokens.textoSuave,
                          ),
                        ),
                        const SizedBox(width: T20Space.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Não devoto',
                                    style: textTheme.titleMedium,
                                  ),
                                  if (semDeus && !obrigatoria) ...[
                                    const SizedBox(width: T20Space.xs),
                                    const T20Badge(
                                      texto: 'Selecionado',
                                      tom: T20BadgeTom.sucesso,
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                obrigatoria
                                    ? '${state.classeSelecionada?.name ?? 'Sua classe'} exige devoção no modo estrito.'
                                    : 'Opcional — você pode avançar sem seguir um deus.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: obrigatoria
                                      ? cs.error
                                      : tokens.textoSuave,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final deus = state.divindades[i - 1];
              final selected = selecionada?.id == deus.id;
              final motivo = ValidadorDivindade.motivoBloqueio(
                divindade: deus,
                racaId: state.rascunho.racaId,
                classeId: state.classeSelecionada?.id,
                modoEstrito: state.modoEstritoDevocao,
              );
              final permitido = motivo == null;

              return Opacity(
                opacity: permitido ? 1 : 0.65,
                child: T20SurfaceCard(
                  enfase: selected,
                  superficieAlt: !permitido,
                  onTap: () => _abrirDetalhesDivindade(context, deus),
                  child: Row(
                    children: [
                      T20DeityImage(
                        divindadeId: deus.id,
                        size: 44,
                        destaque: selected,
                      ),
                      const SizedBox(width: T20Space.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    deus.name,
                                    style: textTheme.titleMedium?.copyWith(
                                      color: selected
                                          ? cs.primary
                                          : (!permitido
                                              ? tokens.textoSuave
                                              : cs.onSurface),
                                    ),
                                  ),
                                ),
                                if (selected) ...[
                                  const SizedBox(width: T20Space.xs),
                                  const T20Badge(
                                    texto: 'Devoto',
                                    tom: T20BadgeTom.sucesso,
                                  ),
                                ],
                              ],
                            ),
                            if (deus.title.isNotEmpty)
                              Text(
                                deus.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textoSuave,
                                ),
                              ),
                            if (!permitido)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  motivo,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: cs.error,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: T20Space.xs),
                      Icon(
                        permitido ? Icons.chevron_right : Icons.lock_outline,
                        size: permitido ? 22 : 18,
                        color: permitido ? tokens.textoSuave : cs.error,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _abrirDetalhesDivindade(
    BuildContext context,
    DivindadeEntry deus,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: _TelaDetalheDivindade(deus: deus),
        ),
      ),
    );
  }
}

class _TelaDetalheDivindade extends StatelessWidget {
  const _TelaDetalheDivindade({required this.deus});

  final DivindadeEntry deus;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<WizardCubit, WizardState>(
      builder: (context, state) {
        final cubit = context.read<WizardCubit>();
        final selecionada = state.rascunho.divindadeId == deus.id;
        final limite = state.limitePoderesConcedidos;
        final escolhidos =
            selecionada ? state.rascunho.poderesConcedidosIds : const <String>[];

        final motivo = ValidadorDivindade.motivoBloqueio(
          divindade: deus,
          racaId: state.rascunho.racaId,
          classeId: state.classeSelecionada?.id,
          modoEstrito: state.modoEstritoDevocao,
        );
        final permitido = motivo == null;

        final devRaces = (deus.devotees['races'] as List?)
                ?.map((e) => e.toString())
                .where((s) => s.isNotEmpty)
                .toList() ??
            const <String>[];
        final devClasses = (deus.devotees['classes'] as List?)
                ?.map((e) => e.toString())
                .where((s) => s.isNotEmpty)
                .toList() ??
            const <String>[];

        final temPoder = escolhidos.isNotEmpty;
        final podeConfirmar = permitido && temPoder;

        return PopScope(
          canPop: !selecionada || temPoder,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final sairSemDevocao = await showDialog<bool>(
              context: context,
              builder: (dialogCtx) => AlertDialog(
                title: const Text('Poder concedido obrigatório'),
                content: Text(
                  'Ao seguir ${deus.name}, você precisa escolher ao menos 1 poder concedido. Deseja escolher um poder agora ou remover a devoção?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(true),
                    child: const Text('Trocar / Não devoto'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(false),
                    child: const Text('Escolher poder'),
                  ),
                ],
              ),
            );
            if (sairSemDevocao == true && context.mounted) {
              await cubit.selecionarDivindade(null);
              if (context.mounted) Navigator.of(context).pop();
            }
          },
          child: Scaffold(
            appBar: AppBar(title: Text(deus.name)),
            body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(T20Space.lg),
                    children: [
                      T20SurfaceCard(
                        enfase: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                T20DeityImage(
                                  divindadeId: deus.id,
                                  size: 56,
                                  destaque: true,
                                ),
                                const SizedBox(width: T20Space.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        deus.name,
                                        style: textTheme.headlineMedium,
                                      ),
                                      if (deus.title.isNotEmpty)
                                        Text(
                                          deus.title,
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: tokens.textoSuave,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: T20Space.md),
                            Wrap(
                              spacing: T20Space.xs,
                              runSpacing: T20Space.xs,
                              children: [
                                T20Badge(texto: 'Energia: ${deus.energy}'),
                                if (deus.preferredWeapon != null &&
                                    deus.preferredWeapon!.isNotEmpty)
                                  T20Badge(
                                    texto: 'Arma: ${deus.preferredWeapon}',
                                  ),
                              ],
                            ),
                            if (deus.description.isNotEmpty) ...[
                              const SizedBox(height: T20Space.md),
                              Text(
                                deus.description,
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!permitido) ...[
                        const SizedBox(height: T20Space.lg),
                        T20SurfaceCard(
                          superficieAlt: true,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.lock_outline, color: cs.error),
                              const SizedBox(width: T20Space.sm),
                              Expanded(
                                child: Text(
                                  motivo,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: cs.error,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (devRaces.isNotEmpty || devClasses.isNotEmpty) ...[
                        const SizedBox(height: T20Space.lg),
                        T20Secao(
                          titulo: 'Devotos permitidos',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (devRaces.isNotEmpty)
                                Text(
                                  'Raças: ${devRaces.map(_cap).join(', ')}',
                                  style: textTheme.bodySmall,
                                ),
                              if (devClasses.isNotEmpty) ...[
                                const SizedBox(height: T20Space.xs),
                                Text(
                                  'Classes: ${devClasses.map(_cap).join(', ')}',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: T20Space.xs),
                              Text(
                                'Exceção T20: Humanos e Clérigos podem ser devotos de qualquer divindade.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textoSuave,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (deus.obligationsRestrictions.isNotEmpty) ...[
                        const SizedBox(height: T20Space.lg),
                        T20Secao(
                          titulo: 'Obrigações e restrições',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                deus.obligationsRestrictions,
                                style: textTheme.bodyMedium,
                              ),
                              const SizedBox(height: T20Space.sm),
                              Text(
                                'Se violar as obrigações, você perde todos os seus PM até o próximo dia (ou até fazer penitência em caso de reincidência).',
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textoSuave,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: T20Space.lg),
                      T20Secao(
                        titulo:
                            'Poderes concedidos (${escolhidos.length}/$limite)',
                        child: Column(
                          children: deus.grantedPowers.map((pid) {
                            final poder = state.resolverPoder(pid);
                            final sel = escolhidos.contains(pid);
                            final classeId = state.classeSelecionada?.id;
                            final restricaoClasse = switch (pid) {
                              'dom_da_imortalidade'
                                  when state.modoEstritoDevocao &&
                                      classeId != 'paladino' =>
                                'Apenas Paladinos podem escolher este poder.',
                              'dom_da_ressurreicao'
                                  when state.modoEstritoDevocao &&
                                      classeId != 'clerigo' =>
                                'Apenas Clérigos podem escolher este poder.',
                              _ => null,
                            };
                            final podeTocar = permitido &&
                                restricaoClasse == null &&
                                (!selecionada ||
                                    sel ||
                                    escolhidos.length < limite);

                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: T20Space.sm,
                              ),
                              child: Column(
                                children: [
                                  Opacity(
                                    opacity: restricaoClasse == null ? 1 : 0.62,
                                    child: T20SurfaceCard(
                                      enfase: sel,
                                      superficieAlt: restricaoClasse != null,
                                      onTap: podeTocar
                                          ? () async {
                                              if (!selecionada) {
                                                await cubit.selecionarDivindade(
                                                  deus.id,
                                                );
                                              }
                                              await cubit
                                                  .alternarPoderConcedido(pid);
                                            }
                                          : null,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  poder?.name ??
                                                      _formatarId(pid),
                                                  style: textTheme.titleSmall
                                                      ?.copyWith(
                                                    color: restricaoClasse !=
                                                            null
                                                        ? tokens.textoSuave
                                                        : (sel
                                                            ? cs.primary
                                                            : tokens.destaque),
                                                  ),
                                                ),
                                              ),
                                              Icon(
                                                restricaoClasse != null
                                                    ? Icons.lock_outline
                                                    : (sel
                                                        ? Icons.check_box
                                                        : Icons
                                                            .check_box_outline_blank),
                                                size: 20,
                                                color: restricaoClasse != null
                                                    ? cs.error
                                                    : (sel
                                                        ? cs.primary
                                                        : tokens.textoSuave),
                                              ),
                                            ],
                                          ),
                                          if (restricaoClasse != null) ...[
                                            const SizedBox(
                                              height: T20Space.xs,
                                            ),
                                            Text(
                                              restricaoClasse,
                                              style: textTheme.bodySmall
                                                  ?.copyWith(color: cs.error),
                                            ),
                                          ],
                                          if (poder != null &&
                                              poder.description.isNotEmpty) ...[
                                            const SizedBox(
                                              height: T20Space.xs,
                                            ),
                                            Text(
                                              poder.description,
                                              style: textTheme.bodySmall
                                                  ?.copyWith(
                                                color: tokens.textoSuave,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (sel &&
                                      pid == 'conhecimento_enciclopedico')
                                    _buildGavetaSubEscolha(
                                      context,
                                      child:
                                          _buildSlotsConhecimentoEnciclopedico(
                                        context,
                                        state,
                                        cubit,
                                      ),
                                    ),
                                  if (sel && pid == 'centelha_magica')
                                    _buildGavetaSubEscolha(
                                      context,
                                      child: _buildSlotCentelhaMagica(
                                        context,
                                        state,
                                        cubit,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(T20Space.lg),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    border: Border(
                      top: BorderSide(
                        color: tokens.bordaSutil,
                        width: T20Stroke.sutil,
                      ),
                    ),
                  ),
                  child: FilledButton.icon(
                    onPressed: !podeConfirmar
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: Icon(
                      !permitido
                          ? Icons.lock_outline
                          : (!temPoder
                              ? Icons.touch_app_outlined
                              : Icons.check_circle),
                      size: 18,
                    ),
                    label: Text(
                      !permitido
                          ? 'Incompatível no modo estrito'
                          : (!temPoder
                              ? 'Escolha ao menos 1 poder concedido'
                              : 'Confirmar ${deus.name}'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        );
      },
    );
  }
  Widget _buildSlotsConhecimentoEnciclopedico(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final periciasInt = state.pericias
        .where((p) => p.atributo.toUpperCase() == 'INT')
        .toList(growable: false);
    final p1Id =
        state.rascunho.escolhasHooks['conhecimento_enciclopedico_1'] as String?;
    final p2Id =
        state.rascunho.escolhasHooks['conhecimento_enciclopedico_2'] as String?;
    final p1 = p1Id == null ? null : state.resolverPericia(p1Id);
    final p2 = p2Id == null ? null : state.resolverPericia(p2Id);

    return Column(
      children: [
        T20SlotEscolhaCard(
          rotulo: '1ª Perícia de Inteligência (Conhecimento Enciclopédico)',
          titulo: p1?.name ?? 'Toque para escolher uma perícia de INT',
          badgeTexto: p1?.atributo.toUpperCase(),
          descricao: p1?.description,
          selecionado: p1 != null,
          onTap: () async {
            final escolhida = await abrirSeletorPericiaT20(
              context,
              pericias: periciasInt,
              atualId: p1Id,
              excluidaId: p2Id,
            );
            if (escolhida != null) {
              await cubit.definirEscolhaHook(
                'conhecimento_enciclopedico_1',
                escolhida,
              );
            }
          },
        ),
        const SizedBox(height: T20Space.xs),
        T20SlotEscolhaCard(
          rotulo: '2ª Perícia de Inteligência (Conhecimento Enciclopédico)',
          titulo: p2?.name ?? 'Toque para escolher a 2ª perícia de INT',
          badgeTexto: p2?.atributo.toUpperCase(),
          descricao: p2?.description,
          selecionado: p2 != null,
          onTap: () async {
            final escolhida = await abrirSeletorPericiaT20(
              context,
              pericias: periciasInt,
              atualId: p2Id,
              excluidaId: p1Id,
            );
            if (escolhida != null) {
              await cubit.definirEscolhaHook(
                'conhecimento_enciclopedico_2',
                escolhida,
              );
            }
          },
        ),
      ],
    );
  }

  Widget _buildSlotCentelhaMagica(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final magiaId = state.rascunho.escolhasHooks['centelha_magica'] as String?;
    final magia = magiaId == null
        ? null
        : state.magiasPrimeiroCirculo
            .where((m) => m.id == magiaId)
            .firstOrNull;

    return T20SlotEscolhaCard(
      rotulo: 'Magia de 1º círculo (Centelha Mágica)',
      titulo: magia?.name ?? 'Toque para escolher uma magia de 1º círculo',
      badgeTexto: magia?.type,
      descricao: magia?.description,
      selecionado: magia != null,
      onTap: () async {
        final escolhida = await abrirSeletorMagiaT20(
          context,
          magias: state.magiasPrimeiroCirculo,
          atualId: magiaId,
          titulo: 'Centelha Mágica (1º círculo)',
        );
        if (escolhida != null) {
          await cubit.definirEscolhaHook('centelha_magica', escolhida);
        }
      },
    );
  }

  Widget _buildGavetaSubEscolha(
    BuildContext context, {
    required Widget child,
  }) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.t20;

    return Padding(
      padding: const EdgeInsets.only(
        left: T20Space.md,
        right: T20Space.xs,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(T20Radius.medio),
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(T20Space.sm),
          decoration: BoxDecoration(
            color: tokens.superficieAlt,
            border: Border(
              left: BorderSide(
                color: cs.primary,
                width: T20Stroke.enfase,
              ),
              right: BorderSide(
                color: tokens.bordaSutil,
                width: T20Stroke.sutil,
              ),
              bottom: BorderSide(
                color: tokens.bordaSutil,
                width: T20Stroke.sutil,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.subdirectory_arrow_right,
                    size: 14,
                    color: cs.primary,
                  ),
                  const SizedBox(width: T20Space.xs),
                  Text(
                    'Escolha concedida por este poder',
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.textoSuave,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: T20Space.xs),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

String _cap(String raw) {
  final t = raw.replaceAll('-', ' ');
  if (t.isEmpty) return t;
  return t[0].toUpperCase() + t.substring(1);
}

String _formatarId(String id) {
  return id
      .split('_')
      .where((s) => s.isNotEmpty)
      .map((s) => s[0].toUpperCase() + s.substring(1))
      .join(' ');
}
