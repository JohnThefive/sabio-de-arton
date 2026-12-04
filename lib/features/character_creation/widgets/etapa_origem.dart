import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';
import 'seletores_t20_modals.dart';

/// Etapa 4 — Lista vertical de Origens que abre tela dedicada de detalhes ao tocar.
class EtapaOrigem extends StatelessWidget {
  const EtapaOrigem({super.key, required this.state, required this.cubit});

  final WizardState state;
  final WizardCubit cubit;

  @override
  Widget build(BuildContext context) {
    if (state.rascunho.racaId == 'golem') {
      final tokens = context.t20;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(T20Space.xl),
          child: T20SurfaceCard(
            enfase: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.smart_toy_outlined, size: 44, color: tokens.destaque),
                const SizedBox(height: T20Space.md),
                Text(
                  'Propósito de Criação (Golem)',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: T20Space.xs),
                Text(
                  'Golens não escolhem Origem — em vez disso, recebem 1 poder geral na etapa de Raça. Avance para a próxima etapa.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: tokens.textoSuave),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return ListView.separated(
      padding: const EdgeInsets.all(T20Space.lg),
      itemCount: state.origens.length,
      separatorBuilder: (_, _) => const SizedBox(height: T20Space.sm),
      itemBuilder: (context, i) {
        final origem = state.origens[i];
        final selected = state.rascunho.origemId == origem.id;

        return T20SurfaceCard(
          enfase: selected,
          padding: const EdgeInsets.symmetric(
            horizontal: T20Space.md,
            vertical: T20Space.md,
          ),
          onTap: () => _abrirDetalhesOrigem(context, origem),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            origem.name,
                            style: textTheme.titleMedium?.copyWith(
                              color: selected ? cs.primary : cs.onSurface,
                            ),
                          ),
                        ),
                        if (selected) ...[
                          const SizedBox(width: T20Space.xs),
                          const T20Badge(
                            texto: 'Escolhida',
                            tom: T20BadgeTom.sucesso,
                          ),
                        ],
                      ],
                    ),
                    if (origem.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        origem.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textoSuave,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: T20Space.sm),
              Icon(
                Icons.chevron_right,
                color: selected ? cs.primary : tokens.textoSuave,
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _abrirDetalhesOrigem(
    BuildContext context,
    OrigemEntry origem,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: _TelaDetalheOrigem(origem: origem),
        ),
      ),
    );
  }
}

class _TelaDetalheOrigem extends StatelessWidget {
  const _TelaDetalheOrigem({required this.origem});

  final OrigemEntry origem;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<WizardCubit, WizardState>(
      builder: (context, state) {
        final cubit = context.read<WizardCubit>();
        final selecionada = state.rascunho.origemId == origem.id;
        final isAmnesico = origem.id == 'amnesico';
        final totalBeneficios = selecionada
            ? state.rascunho.periciasOrigemIds.length +
                state.rascunho.poderesOrigemIds.length
            : 0;
        final limiteBeneficios = isAmnesico ? 3 : 2;

        Future<void> garantirOrigem() async {
          if (!selecionada) {
            await cubit.selecionarOrigem(origem.id);
          }
        }

        // Separa poderes fixos da origem dos slots abertos ("um poder de combate/Tormenta").
        final poderesFixos = <({String id, PoderEntry? poder, String label})>[];
        final idsVistos = <String>{};
        String? tipoSlotAberto; // 'poder_combate' ou 'poder_tormenta'

        void adicionarPoder(String raw) {
          final lower = raw.toLowerCase();
          if (lower.contains('poder da tormenta')) {
            tipoSlotAberto = 'poder_tormenta';
            return;
          }
          if (lower.contains('poder de combate')) {
            tipoSlotAberto = 'poder_combate';
            return;
          }
          final p = state.resolverPoderPorNomeOuId(raw);
          final id = p?.id ?? raw;
          if (idsVistos.add(id)) {
            poderesFixos.add((
              id: id,
              poder: p,
              label: p?.name ?? _formatarId(raw),
            ));
          }
        }

        if (origem.uniquePowerId != null && origem.uniquePowerId!.isNotEmpty) {
          adicionarPoder(origem.uniquePowerId!);
        }
        for (final raw in origem.benefitPowers) {
          adicionarPoder(raw);
        }

        // Poder escolhido no slot aberto (qualquer poder em poderesOrigemIds que não está nos fixos).
        final idsFixosSet = poderesFixos.map((e) => e.id).toSet();
        final poderAbertoId = selecionada
            ? state.rascunho.poderesOrigemIds
                .where((id) => !idsFixosSet.contains(id))
                .firstOrNull
            : null;
        final poderAberto =
            poderAbertoId == null ? null : state.resolverPoder(poderAbertoId);

        return Scaffold(
          appBar: AppBar(title: Text(origem.name)),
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
                                Expanded(
                                  child: Text(
                                    origem.name,
                                    style: textTheme.headlineMedium,
                                  ),
                                ),
                                T20Badge(
                                  texto: isAmnesico
                                      ? 'Benefícios $totalBeneficios / 3'
                                      : 'Benefícios $totalBeneficios / 2',
                                  tom: totalBeneficios == limiteBeneficios
                                      ? T20BadgeTom.sucesso
                                      : T20BadgeTom.aviso,
                                ),
                              ],
                            ),
                            if (origem.description.isNotEmpty) ...[
                              const SizedBox(height: T20Space.sm),
                              Text(
                                origem.description,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: tokens.textoSuave,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (origem.items.isNotEmpty) ...[
                        const SizedBox(height: T20Space.lg),
                        T20Secao(
                          titulo: 'Itens iniciais da origem',
                          child: Wrap(
                            spacing: T20Space.xs,
                            runSpacing: T20Space.xs,
                            children: origem.items
                                .map(_formatarItemOrigem)
                                .where((s) => s.isNotEmpty)
                                .map((s) => T20Badge(texto: s))
                                .toList(),
                          ),
                        ),
                      ],
                      if (origem.specialBenefit != null &&
                          origem.specialBenefit!.isNotEmpty) ...[
                        const SizedBox(height: T20Space.lg),
                        T20Secao(
                          titulo: 'Benefício especial',
                          child: T20SurfaceCard(
                            child: Text(
                              origem.specialBenefit!,
                              style: textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      ],
                      if (isAmnesico) ...[
                        const SizedBox(height: T20Space.lg),
                        _buildSlotsAmnesico(
                          context,
                          state,
                          cubit,
                          selecionada: selecionada,
                          poderAbertoId: poderAbertoId,
                          poderAberto: poderAberto,
                          garantirOrigem: garantirOrigem,
                        ),
                      ],
                      if (origem.benefitSkills.isNotEmpty) ...[
                        const SizedBox(height: T20Space.lg),
                        T20Secao(
                          titulo:
                              'Perícias disponíveis (até 2 benefícios no total)',
                          child: Column(
                            children: origem.benefitSkills.map((raw) {
                              final pid = state.periciaIdPorNome(raw) ?? raw;
                              final pericia = state.resolverPericia(pid);
                              final calc = state.calculada?.pericias[pid];
                              final nome = raw.contains('(')
                                  ? raw
                                  : (pericia?.name ?? raw);
                              final titulo = calc == null
                                  ? nome
                                  : '$nome (${calc.totalFormatado})';
                              final sel = selecionada &&
                                  state.rascunho.periciasOrigemIds.contains(pid);
                              final jaTreinadaOutraFonte = !sel &&
                                  (state.periciasFixasClasseIds.contains(pid) ||
                                      state.rascunho.periciaObrigatoriaEscolha ==
                                          pid ||
                                      state.periciasEscolhidasClasseIds
                                          .contains(pid) ||
                                      state.rascunho.periciasInteligenciaIds
                                          .contains(pid));
                              final podeTocar = !selecionada ||
                                  sel ||
                                  totalBeneficios < limiteBeneficios;

                              return T20PericiaDetalheCard(
                                titulo: titulo,
                                atributo: pericia?.atributo.toUpperCase(),
                                trainedOnly: pericia?.trainedOnly ?? false,
                                armorPenalty: pericia?.armorPenalty ?? false,
                                jaTreinadaOutraFonte: jaTreinadaOutraFonte,
                                descricao: pericia?.description,
                                selecionada: sel,
                                podeSelecionar: podeTocar,
                                onTap: podeTocar
                                    ? () async {
                                        await garantirOrigem();
                                        await cubit
                                            .alternarBeneficioPericiaOrigem(
                                          pid,
                                        );
                                      }
                                    : null,
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                      if (poderesFixos.isNotEmpty || tipoSlotAberto != null) ...[
                        const SizedBox(height: T20Space.lg),
                        T20Secao(
                          titulo: 'Poderes disponíveis',
                          child: Column(
                            children: [
                              ...poderesFixos.map((item) {
                                final poder = item.poder;
                                final sel = selecionada &&
                                    state.rascunho.poderesOrigemIds
                                        .contains(item.id);
                                final isUnico = item.id == origem.uniquePowerId;
                                final podeTocar = !selecionada ||
                                    sel ||
                                    totalBeneficios < limiteBeneficios;

                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: T20Space.sm,
                                  ),
                                  child: T20SurfaceCard(
                                    enfase: sel,
                                    onTap: podeTocar
                                        ? () async {
                                            await garantirOrigem();
                                            await cubit
                                                .alternarBeneficioPoderOrigem(
                                              item.id,
                                            );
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
                                                item.label,
                                                style: textTheme.titleSmall
                                                    ?.copyWith(
                                                  color: sel
                                                      ? cs.primary
                                                      : tokens.destaque,
                                                ),
                                              ),
                                            ),
                                            if (isUnico)
                                              const T20Badge(
                                                texto: 'Único',
                                                tom: T20BadgeTom.destaque,
                                              ),
                                            const SizedBox(width: T20Space.xs),
                                            Icon(
                                              sel
                                                  ? Icons.check_box
                                                  : Icons
                                                      .check_box_outline_blank,
                                              size: 20,
                                              color: sel
                                                  ? cs.primary
                                                  : tokens.textoSuave,
                                            ),
                                          ],
                                        ),
                                        if (poder != null &&
                                            poder.description.isNotEmpty) ...[
                                          const SizedBox(height: T20Space.xs),
                                          Text(
                                            poder.description,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: tokens.textoSuave,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              }),
                              if (tipoSlotAberto != null)
                                _buildSlotPoderAberto(
                                  context,
                                  state,
                                  cubit,
                                  tipoSlotAberto: tipoSlotAberto!,
                                  poderAbertoId: poderAbertoId,
                                  poderAberto: poderAberto,
                                  habilitado: !selecionada ||
                                      poderAbertoId != null ||
                                      totalBeneficios < limiteBeneficios,
                                  garantirOrigem: garantirOrigem,
                                ),
                            ],
                          ),
                        ),
                      ],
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
                    onPressed: () async {
                      await garantirOrigem();
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: Icon(
                      selecionada ? Icons.check_circle : Icons.check,
                      size: 18,
                    ),
                    label: Text(
                      selecionada
                          ? 'Manter ${origem.name}'
                          : 'Escolher ${origem.name}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSlotPoderAberto(
    BuildContext context,
    WizardState state,
    WizardCubit cubit, {
    required String tipoSlotAberto,
    required String? poderAbertoId,
    required PoderEntry? poderAberto,
    required bool habilitado,
    required Future<void> Function() garantirOrigem,
  }) {
    final isTormenta = tipoSlotAberto == 'poder_tormenta';
    final lista = isTormenta
        ? state.poderesTormenta
        : state.poderesGerais
            .where((p) => p.type == 'poder_combate')
            .toList(growable: false);

    return Opacity(
      opacity: habilitado ? 1 : 0.6,
      child: T20SlotEscolhaCard(
        rotulo: isTormenta
            ? 'Um poder da Tormenta à escolha'
            : 'Um poder de combate à escolha',
        titulo: poderAberto?.name ??
            (isTormenta
                ? 'Toque para escolher um poder da Tormenta'
                : 'Toque para escolher um poder de combate'),
        badgeTexto:
            poderAberto == null ? null : rotuloCategoriaPoderT20(poderAberto.type),
        descricao: poderAberto?.description,
        selecionado: poderAberto != null,
        onTap: habilitado
            ? () async {
                final escolhido = await abrirSeletorPoderT20(
                  context,
                  state: state,
                  poderes: lista,
                  atualId: poderAbertoId,
                  titulo: isTormenta
                      ? 'Escolher poder da Tormenta'
                      : 'Escolher poder de combate',
                  mostrarCategorias: false,
                );
                if (escolhido != null) {
                  await garantirOrigem();
                  await cubit.substituirBeneficioPoderOrigem(
                    poderAbertoId,
                    escolhido,
                  );
                }
              }
            : () {},
      ),
    );
  }

  Widget _buildSlotsAmnesico(
    BuildContext context,
    WizardState state,
    WizardCubit cubit, {
    required bool selecionada,
    required String? poderAbertoId,
    required PoderEntry? poderAberto,
    required Future<void> Function() garantirOrigem,
  }) {
    final pId = selecionada && state.rascunho.periciasOrigemIds.isNotEmpty
        ? state.rascunho.periciasOrigemIds.first
        : null;
    final pericia = pId == null ? null : state.resolverPericia(pId);

    return T20Secao(
      titulo: 'Escolhas definidas pelo mestre (Amnésico)',
      child: Column(
        children: [
          T20SlotEscolhaCard(
            rotulo: '1 Perícia escolhida pelo mestre',
            titulo: pericia?.name ?? 'Toque para escolher uma perícia',
            badgeTexto: pericia?.atributo.toUpperCase(),
            descricao: pericia?.description,
            selecionado: pericia != null,
            onTap: () async {
              final escolhida = await abrirSeletorPericiaT20(
                context,
                pericias: state.pericias,
                atualId: pId,
              );
              if (escolhida != null) {
                await garantirOrigem();
                if (pId != null && pId != escolhida) {
                  await cubit.alternarBeneficioPericiaOrigem(pId);
                }
                if (pId != escolhida) {
                  await cubit.alternarBeneficioPericiaOrigem(escolhida);
                }
              }
            },
          ),
          const SizedBox(height: T20Space.sm),
          T20SlotEscolhaCard(
            rotulo: '1 Poder Geral escolhido pelo mestre',
            titulo: poderAberto?.name ?? 'Toque para escolher um poder geral',
            badgeTexto: poderAberto == null
                ? null
                : rotuloCategoriaPoderT20(poderAberto.type),
            descricao: poderAberto?.description,
            selecionado: poderAberto != null,
            onTap: () async {
              final todos = [
                ...state.poderesGerais,
                ...state.poderesTormenta,
              ]..sort((a, b) => a.name.compareTo(b.name));
              final escolhido = await abrirSeletorPoderT20(
                context,
                state: state,
                poderes: todos,
                atualId: poderAbertoId,
              );
              if (escolhido != null) {
                await garantirOrigem();
                await cubit.substituirBeneficioPoderOrigem(
                  poderAbertoId,
                  escolhido,
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

String _formatarItemOrigem(dynamic item) {
  if (item is String) return item;
  if (item is Map) {
    final texto = (item['text'] ??
            item['name'] ??
            item['item'] ??
            item['id'] ??
            '')
        .toString();
    final opcoes = (item['options'] as List?)
        ?.whereType<Map>()
        .map((o) => o['text']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
    if (opcoes != null && opcoes.isNotEmpty && texto.isNotEmpty) {
      return '$texto (${opcoes.join(', ')})';
    }
    return texto;
  }
  return item.toString();
}

String _formatarId(String id) {
  return id
      .split('_')
      .where((s) => s.isNotEmpty)
      .map((s) => s[0].toUpperCase() + s.substring(1))
      .join(' ');
}
