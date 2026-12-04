import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/rules/prerequisite_validator.dart';
import '../../../core/rules/regras_atributos.dart';
import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';
import 'seletores_t20_modals.dart';

/// Item agrupado na lista vertical de raças (agrupa `aggelus` e `sulfure` sob `Suraggel`).
class _ItemRacaLista {
  final String chave;
  final String titulo;
  final String iconeId;
  final RacaEntry racaPadrao;
  final bool isSuraggel;

  const _ItemRacaLista({
    required this.chave,
    required this.titulo,
    required this.iconeId,
    required this.racaPadrao,
    this.isSuraggel = false,
  });
}

/// Etapa 1 — Lista vertical de raças que abre tela dedicada de detalhes ao tocar.
class EtapaRaca extends StatelessWidget {
  const EtapaRaca({super.key, required this.state, required this.cubit});

  final WizardState state;
  final WizardCubit cubit;

  List<_ItemRacaLista> _agruparRacas() {
    final itens = <_ItemRacaLista>[];
    RacaEntry? aggelus;
    RacaEntry? sulfure;

    for (final r in state.racas) {
      if (r.id == 'aggelus') {
        aggelus = r;
      } else if (r.id == 'sulfure') {
        sulfure = r;
      } else {
        itens.add(
          _ItemRacaLista(
            chave: r.id,
            titulo: r.name,
            iconeId: r.id,
            racaPadrao: r,
          ),
        );
      }
    }

    if (aggelus != null || sulfure != null) {
      final padrao = state.rascunho.racaId == 'sulfure'
          ? (sulfure ?? aggelus!)
          : (aggelus ?? sulfure!);
      itens.add(
        _ItemRacaLista(
          chave: 'suraggel',
          titulo: 'Suraggel',
          iconeId: padrao.id,
          racaPadrao: padrao,
          isSuraggel: true,
        ),
      );
    }

    itens.sort((a, b) => a.titulo.compareTo(b.titulo));
    return itens;
  }

  bool _estaSelecionado(_ItemRacaLista item) {
    final atual = state.rascunho.racaId;
    if (item.isSuraggel) {
      return atual == 'aggelus' || atual == 'sulfure';
    }
    return atual == item.chave;
  }

  String _resumoAtributos(_ItemRacaLista item) {
    if (item.isSuraggel) {
      return 'Aggelus (SAB +2, CAR +1) ou Sulfure (DES +2, INT +1)';
    }
    final r = item.racaPadrao;
    final partes = <String>[
      ...r.attributeBonuses.entries.map((e) {
        final sinal = e.value >= 0 ? '+${e.value}' : '${e.value}';
        return '${_siglaAtributo(e.key)} $sinal';
      }),
    ];
    if (r.id == 'humano' ||
        r.id == 'lefou' ||
        r.id == 'osteon' ||
        r.id == 'sereia_tritao') {
      partes.add('+1 em 3 atributos');
    }
    partes.add('${r.movement}m');
    return partes.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final itens = _agruparRacas();
    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return ListView.separated(
      padding: const EdgeInsets.all(T20Space.lg),
      itemCount: itens.length,
      separatorBuilder: (_, _) => const SizedBox(height: T20Space.sm),
      itemBuilder: (context, i) {
        final item = itens[i];
        final selected = _estaSelecionado(item);
        final sublabel = item.isSuraggel && selected
            ? (state.rascunho.racaId == 'sulfure'
                ? 'Suraggel (Sulfure)'
                : 'Suraggel (Aggelus)')
            : item.titulo;

        return T20SurfaceCard(
          enfase: selected,
          padding: const EdgeInsets.symmetric(
            horizontal: T20Space.md,
            vertical: T20Space.md,
          ),
          onTap: () => _abrirDetalhesRaca(context, item),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cs.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: T20SvgIcon(
                  assetPath: T20AssetResolver.racaSvgPath(item.iconeId),
                  size: 24,
                  color: cs.onPrimary,
                ),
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
                            sublabel,
                            style: textTheme.titleMedium?.copyWith(
                              color: selected ? cs.primary : cs.onSurface,
                            ),
                          ),
                        ),
                        if (selected) ...[
                          const SizedBox(width: T20Space.xs),
                          T20Badge(
                            texto: state.validarEtapa(0) != null
                                ? 'Pendência'
                                : 'Escolhida',
                            tom: state.validarEtapa(0) != null
                                ? T20BadgeTom.aviso
                                : T20BadgeTom.sucesso,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _resumoAtributos(item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textoSuave,
                      ),
                    ),
                  ],
                ),
              ),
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

  Future<void> _abrirDetalhesRaca(
    BuildContext context,
    _ItemRacaLista item,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: _TelaDetalheRaca(
            racaInicialId: item.racaPadrao.id,
            isSuraggel: item.isSuraggel,
          ),
        ),
      ),
    );
  }
}

class _TelaDetalheRaca extends StatefulWidget {
  const _TelaDetalheRaca({
    required this.racaInicialId,
    required this.isSuraggel,
  });

  final String racaInicialId;
  final bool isSuraggel;

  @override
  State<_TelaDetalheRaca> createState() => _TelaDetalheRacaState();
}

class _TelaDetalheRacaState extends State<_TelaDetalheRaca> {
  late String _racaExibidaId;
  bool? _versatilUsarPoder;
  bool? _deformidadeUsarPoder;
  String? _osteonModo;

  @override
  void initState() {
    super.initState();
    _racaExibidaId = widget.racaInicialId;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<WizardCubit, WizardState>(
      builder: (context, state) {
        final cubit = context.read<WizardCubit>();
        final raca = state.racas
                .where((r) => r.id == _racaExibidaId)
                .firstOrNull ??
            state.racas.first;
        final selecionada = state.rascunho.racaId == raca.id;
        final qtdVariaveis = _qtdVariaveisPara(raca);
        final excluidos = _excluidosPara(raca.id);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.isSuraggel ? 'Suraggel (${raca.name})' : raca.name,
            ),
          ),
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
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: cs.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: T20SvgIcon(
                                    assetPath:
                                        T20AssetResolver.racaSvgPath(raca.id),
                                    size: 26,
                                    color: cs.onPrimary,
                                  ),
                                ),
                                const SizedBox(width: T20Space.md),
                                Expanded(
                                  child: Wrap(
                                    spacing: T20Space.xs,
                                    runSpacing: T20Space.xs,
                                    children: [
                                      T20Badge(texto: 'Tamanho ${raca.size}'),
                                      T20Badge(
                                        texto: 'Deslocamento ${raca.movement}m',
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (raca.description.isNotEmpty) ...[
                              const SizedBox(height: T20Space.md),
                              Text(
                                raca.description,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: tokens.textoSuave,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (widget.isSuraggel) ...[
                        const SizedBox(height: T20Space.lg),
                        T20Secao(
                          titulo: 'Herança Suraggel (sub-raça)',
                          child: SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(
                                value: 'aggelus',
                                label: Text('Aggelus'),
                                icon: Icon(Icons.wb_sunny_outlined, size: 18),
                              ),
                              ButtonSegment(
                                value: 'sulfure',
                                label: Text('Sulfure'),
                                icon: Icon(Icons.whatshot_outlined, size: 18),
                              ),
                            ],
                            selected: {raca.id},
                            onSelectionChanged: (sel) async {
                              setState(() => _racaExibidaId = sel.first);
                              if (state.rascunho.racaId == 'aggelus' ||
                                  state.rascunho.racaId == 'sulfure') {
                                await cubit.selecionarRaca(sel.first);
                              }
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: T20Space.lg),
                      T20Secao(
                        titulo: 'Modificadores de atributos',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (raca.attributeBonuses.isNotEmpty)
                              Wrap(
                                spacing: T20Space.sm,
                                runSpacing: T20Space.sm,
                                children: raca.attributeBonuses.entries.map((e) {
                                  final sinal =
                                      e.value >= 0 ? '+${e.value}' : '${e.value}';
                                  return T20Badge(
                                    texto: '${_siglaAtributo(e.key)} $sinal',
                                    tom: e.value >= 0
                                        ? T20BadgeTom.sucesso
                                        : T20BadgeTom.erro,
                                  );
                                }).toList(),
                              ),
                            if (qtdVariaveis > 0) ...[
                              if (raca.attributeBonuses.isNotEmpty)
                                const SizedBox(height: T20Space.md),
                              Text(
                                'Escolha $qtdVariaveis atributos diferentes para receber +1 '
                                '(${selecionada ? state.rascunho.atributosVariaveisRaca.length : 0}/$qtdVariaveis):',
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textoSuave,
                                ),
                              ),
                              const SizedBox(height: T20Space.sm),
                              Wrap(
                                spacing: T20Space.sm,
                                runSpacing: T20Space.sm,
                                children: AtributosT20.siglas.map((sigla) {
                                  final excluido = excluidos.contains(sigla);
                                  final selChip = selecionada &&
                                      state.rascunho.atributosVariaveisRaca
                                          .contains(sigla);
                                  return FilterChip(
                                    label: Text('$sigla +1'),
                                    selected: selChip,
                                    onSelected: excluido
                                        ? null
                                        : (_) async {
                                            if (!selecionada) {
                                              await cubit.selecionarRaca(raca.id);
                                            }
                                            await cubit
                                                .alternarAtributoVariavelRaca(
                                              sigla,
                                            );
                                          },
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (raca.id == 'lefou') ...[
                        const SizedBox(height: T20Space.lg),
                        _buildDeformidadeLefou(context, state, cubit),
                      ],
                      if (raca.id == 'humano') ...[
                        const SizedBox(height: T20Space.lg),
                        _buildVersatilHumano(context, state, cubit),
                      ],
                      if (raca.id == 'osteon') ...[
                        const SizedBox(height: T20Space.lg),
                        _buildMemoriaPostumaOsteon(context, state, cubit),
                      ],
                      if (raca.id == 'kliren') ...[
                        const SizedBox(height: T20Space.lg),
                        _buildHibridoKliren(context, state, cubit),
                      ],
                      if (raca.id == 'golem') ...[
                        const SizedBox(height: T20Space.lg),
                        _buildEscolhasGolem(context, state, cubit),
                      ],
                      if (raca.id == 'qareen') ...[
                        const SizedBox(height: T20Space.lg),
                        _buildEscolhasQareen(context, state, cubit),
                      ],
                      if (raca.id == 'silfide') ...[
                        const SizedBox(height: T20Space.lg),
                        _buildSeletorMagiasRaca(
                          context,
                          state,
                          cubit,
                          racaId: 'silfide',
                          hookChave: 'silfide_magias',
                          titulo: 'Magia das Fadas',
                          opcoesIds: const ['criar_ilusao', 'enfeiticar', 'luz', 'sono'],
                        ),
                      ],
                      if (raca.id == 'sereia_tritao') ...[
                        const SizedBox(height: T20Space.lg),
                        _buildSeletorMagiasRaca(
                          context,
                          state,
                          cubit,
                          racaId: 'sereia_tritao',
                          hookChave: 'sereia_magias',
                          titulo: 'Canção dos Mares',
                          opcoesIds: const [
                            'amedrontar',
                            'comando',
                            'despedacar',
                            'enfeiticar',
                            'hipnotismo',
                            'sono',
                          ],
                        ),
                      ],
                      if (raca.racialAbilities.isNotEmpty) ...[
                        const SizedBox(height: T20Space.lg),
                        T20Secao(
                          titulo:
                              'Habilidades raciais (${raca.racialAbilities.length})',
                          child: Column(
                            children: raca.racialAbilities.map((habId) {
                              final poder = state.resolverPoder(habId);
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: T20Space.sm,
                                ),
                                child: T20SurfaceCard(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        poder?.name ?? _formatarIdFallback(habId),
                                        style: textTheme.titleSmall?.copyWith(
                                          color: tokens.destaque,
                                        ),
                                      ),
                                      if (poder != null &&
                                          poder.description.isNotEmpty) ...[
                                        const SizedBox(height: T20Space.xs),
                                        Text(
                                          poder.description,
                                          style: textTheme.bodyMedium,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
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
                      if (!selecionada) {
                        await cubit.selecionarRaca(raca.id);
                      }
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: Icon(
                      selecionada ? Icons.check_circle : Icons.check,
                      size: 18,
                    ),
                    label: Text(
                      selecionada
                          ? 'Manter ${raca.name}'
                          : 'Escolher ${raca.name}',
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

  int _qtdVariaveisPara(RacaEntry r) {
    if (r.id == 'humano' ||
        r.id == 'lefou' ||
        r.id == 'osteon' ||
        r.id == 'sereia_tritao') {
      return 3;
    }
    final chosen = r.chosenAttributeBonus;
    if (chosen != null && chosen['count'] is num) {
      return (chosen['count'] as num).toInt();
    }
    return 0;
  }

  Set<String> _excluidosPara(String id) {
    if (id == 'lefou') return const {'CAR'};
    if (id == 'osteon') return const {'CON'};
    return const {};
  }

  Future<void> _garantirRaca(
    WizardState state,
    WizardCubit cubit,
    String racaId,
  ) async {
    if (state.rascunho.racaId != racaId) {
      await cubit.selecionarRaca(racaId);
    }
  }

  Widget _buildDeformidadeLefou(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final escolhidas =
        (state.rascunho.escolhasHooks['deformidade_pericias'] as List?)
                ?.cast<String>() ??
            const <String>[];
    final p1Id = escolhidas.isNotEmpty ? escolhidas[0] : null;
    final p2Id = escolhidas.length > 1 ? escolhidas[1] : null;
    final poderId =
        state.rascunho.escolhasHooks['deformidade_poder_tormenta'] as String?;
    final usarPoder =
        _deformidadeUsarPoder ?? (poderId != null && poderId.isNotEmpty);

    final p1 = p1Id == null ? null : state.resolverPericia(p1Id);
    final p2 = p2Id == null ? null : state.resolverPericia(p2Id);
    final poder = poderId == null ? null : state.resolverPoder(poderId);
    final textTheme = Theme.of(context).textTheme;

    return T20Secao(
      titulo: 'Deformidade (Lefou)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
            ),
            segments: const [
              ButtonSegment(value: false, label: Text('+2 em 2 Perícias')),
              ButtonSegment(
                value: true,
                label: Text('+2 em 1 Perícia + 1 Poder'),
              ),
            ],
            selected: {usarPoder},
            onSelectionChanged: (sel) async {
              final modoPoder = sel.first;
              setState(() => _deformidadeUsarPoder = modoPoder);
              await _garantirRaca(state, cubit, 'lefou');
              if (modoPoder) {
                if (escolhidas.length > 1) {
                  await cubit.definirEscolhaHook(
                    'deformidade_pericias',
                    [escolhidas.first],
                  );
                }
              } else {
                await cubit.definirEscolhaHook(
                  'deformidade_poder_tormenta',
                  null,
                );
              }
            },
          ),
          const SizedBox(height: T20Space.md),
          T20SlotEscolhaCard(
            rotulo: '1ª Perícia (+2 de Deformidade)',
            titulo: p1?.name ?? 'Toque para escolher uma perícia',
            badgeTexto: p1?.atributo.toUpperCase(),
            descricao: p1?.description,
            selecionado: p1 != null,
            onTap: () async {
              final escolhida = await abrirSeletorPericiaT20(
                context,
                pericias: state.pericias,
                atualId: p1Id,
                excluidaId: p2Id,
              );
              if (escolhida != null) {
                await _garantirRaca(state, cubit, 'lefou');
                final nova = [escolhida, if (!usarPoder && p2Id != null) p2Id];
                await cubit.definirEscolhaHook('deformidade_pericias', nova);
              }
            },
          ),
          const SizedBox(height: T20Space.sm),
          if (!usarPoder)
            T20SlotEscolhaCard(
              rotulo: '2ª Perícia (+2 de Deformidade)',
              titulo: p2?.name ?? 'Toque para escolher a 2ª perícia',
              badgeTexto: p2?.atributo.toUpperCase(),
              descricao: p2?.description,
              selecionado: p2 != null,
              onTap: () async {
                final escolhida = await abrirSeletorPericiaT20(
                  context,
                  pericias: state.pericias,
                  atualId: p2Id,
                  excluidaId: p1Id,
                );
                if (escolhida != null) {
                  await _garantirRaca(state, cubit, 'lefou');
                  final nova = [?p1Id, escolhida];
                  await cubit.definirEscolhaHook('deformidade_pericias', nova);
                }
              },
            )
          else
            T20SlotEscolhaCard(
              rotulo: 'Poder da Tormenta (sem perda de Carisma)',
              titulo: poder?.name ?? 'Toque para escolher um poder da Tormenta',
              badgeTexto: poder == null ? null : 'Tormenta',
              descricao: poder?.description,
              selecionado: poder != null,
              onTap: () async {
                final escolhido = await abrirSeletorPoderT20(
                  context,
                  state: state,
                  poderes: state.poderesTormenta,
                  atualId: poderId,
                  titulo: 'Escolher poder da Tormenta',
                  mostrarCategorias: false,
                  bloquearPorRequisitos: false,
                );
                if (escolhido != null) {
                  await _garantirRaca(state, cubit, 'lefou');
                  await cubit.definirEscolhaHook(
                    'deformidade_poder_tormenta',
                    escolhido,
                  );
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _buildMemoriaPostumaOsteon(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final pId =
        state.rascunho.escolhasHooks['memoria_postuma_pericia'] as String?;
    final poderId =
        state.rascunho.escolhasHooks['memoria_postuma_poder'] as String?;
    final habId =
        state.rascunho.escolhasHooks['memoria_postuma_habilidade'] as String?;

    final modo = _osteonModo ??
        (habId != null && habId.isNotEmpty
            ? 'habilidade'
            : (poderId != null && poderId.isNotEmpty ? 'poder' : 'pericia'));

    final pericia = pId == null ? null : state.resolverPericia(pId);
    final poder = poderId == null ? null : state.resolverPoder(poderId);
    final hab = habId == null ? null : state.resolverPoder(habId);
    final textTheme = Theme.of(context).textTheme;

    // Habilidades raciais de raças humanoides disponíveis para Osteon.
    const naoHumanoides = {
      'osteon',
      'golem',
      'lefou',
      'aggelus',
      'sulfure',
      'qareen',
      'silfide',
      'sereia_tritao',
    };
    final habilidadesAntigas = <PoderEntry>[];
    final vistos = <String>{};
    for (final r in state.racas) {
      if (naoHumanoides.contains(r.id)) continue;
      for (final id in r.racialAbilities) {
        if (vistos.add(id)) {
          final entry = state.resolverPoder(id);
          if (entry != null) habilidadesAntigas.add(entry);
        }
      }
    }
    habilidadesAntigas.sort((a, b) => a.name.compareTo(b.name));

    return T20Secao(
      titulo: 'Memória Póstuma (Osteon)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<String>(
            showSelectedIcon: false,
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: T20Space.xs),
              ),
              textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
            ),
            segments: const [
              ButtonSegment(value: 'pericia', label: Text('Perícia')),
              ButtonSegment(value: 'poder', label: Text('Poder Geral')),
              ButtonSegment(value: 'habilidade', label: Text('Habilidade')),
            ],
            selected: {modo},
            onSelectionChanged: (sel) async {
              final novo = sel.first;
              setState(() => _osteonModo = novo);
              await _garantirRaca(state, cubit, 'osteon');
              if (novo != 'pericia') {
                await cubit.definirEscolhaHook('memoria_postuma_pericia', null);
              }
              if (novo != 'poder') {
                await cubit.definirEscolhaHook('memoria_postuma_poder', null);
              }
              if (novo != 'habilidade') {
                await cubit.definirEscolhaHook(
                  'memoria_postuma_habilidade',
                  null,
                );
              }
            },
          ),
          const SizedBox(height: T20Space.md),
          if (modo == 'pericia')
            T20SlotEscolhaCard(
              rotulo: 'Perícia treinada (Memória Póstuma)',
              titulo: pericia?.name ?? 'Toque para escolher uma perícia',
              badgeTexto: pericia?.atributo.toUpperCase(),
              descricao: pericia?.description,
              selecionado: pericia != null,
              onTap: () async {
                final escolhida = await abrirSeletorPericiaT20(
                  context,
                  pericias: state.pericias,
                  atualId: pId,
                  excluidaId: null,
                );
                if (escolhida != null) {
                  await _garantirRaca(state, cubit, 'osteon');
                  await cubit.definirEscolhaHook(
                    'memoria_postuma_pericia',
                    escolhida,
                  );
                }
              },
            )
          else if (modo == 'poder')
            T20SlotEscolhaCard(
              rotulo: 'Poder Geral (Memória Póstuma)',
              titulo: poder?.name ?? 'Toque para escolher um poder geral',
              badgeTexto: poder == null ? null : rotuloCategoriaPoderT20(poder.type),
              descricao: poder?.description,
              selecionado: poder != null,
              onTap: () async {
                final todos = [
                  ...state.poderesGerais,
                  ...state.poderesTormenta,
                ]..sort((a, b) => a.name.compareTo(b.name));
                final escolhido = await abrirSeletorPoderT20(
                  context,
                  state: state,
                  poderes: todos,
                  atualId: poderId,
                  bloquearPorRequisitos: false,
                );
                if (escolhido != null) {
                  await _garantirRaca(state, cubit, 'osteon');
                  await cubit.definirEscolhaHook(
                    'memoria_postuma_poder',
                    escolhido,
                  );
                }
              },
            )
          else
            T20SlotEscolhaCard(
              rotulo: 'Habilidade racial antiga (Memória Póstuma)',
              titulo: hab?.name ?? 'Toque para escolher uma habilidade racial',
              badgeTexto: hab == null ? null : 'Racial',
              descricao: hab?.description,
              selecionado: hab != null,
              onTap: () async {
                final escolhida = await abrirSeletorPoderT20(
                  context,
                  state: state,
                  poderes: habilidadesAntigas,
                  atualId: habId,
                  titulo: 'Escolher habilidade racial antiga',
                  mostrarCategorias: false,
                  validarRequisitos: false,
                );
                if (escolhida != null) {
                  await _garantirRaca(state, cubit, 'osteon');
                  await cubit.definirEscolhaHook(
                    'memoria_postuma_habilidade',
                    escolhida,
                  );
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _buildHibridoKliren(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final pId = state.rascunho.escolhasHooks['hibrido_pericia'] as String?;
    final pericia = pId == null ? null : state.resolverPericia(pId);

    return T20Secao(
      titulo: 'Híbrido (Kliren)',
      child: T20SlotEscolhaCard(
        rotulo: 'Perícia treinada extra',
        titulo: pericia?.name ?? 'Toque para escolher uma perícia',
        badgeTexto: pericia?.atributo.toUpperCase(),
        descricao: pericia?.description,
        selecionado: pericia != null,
        onTap: () async {
          final escolhida = await abrirSeletorPericiaT20(
            context,
            pericias: state.pericias,
            atualId: pId,
            excluidaId: null,
          );
          if (escolhida != null) {
            await _garantirRaca(state, cubit, 'kliren');
            await cubit.definirEscolhaHook('hibrido_pericia', escolhida);
          }
        },
      ),
    );
  }

  Widget _buildEscolhasGolem(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final fonte =
        state.rascunho.escolhasHooks['golem_fonte_elemental'] as String?;
    final poderId =
        state.rascunho.escolhasHooks['golem_proposito_poder'] as String?;
    final poder = poderId == null ? null : state.resolverPoder(poderId);
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        T20Secao(
          titulo: 'Fonte Elemental (Golem)',
          child: Wrap(
            spacing: T20Space.xs,
            runSpacing: T20Space.xs,
            children: const [
              ('agua', 'Água (Frio)'),
              ('ar', 'Ar (Eletricidade)'),
              ('fogo', 'Fogo (Fogo)'),
              ('terra', 'Terra (Ácido)'),
            ].map((pair) {
              return ChoiceChip(
                visualDensity: VisualDensity.compact,
                labelStyle: textTheme.labelMedium,
                label: Text(pair.$2),
                selected: fonte == pair.$1,
                onSelected: (_) async {
                  await _garantirRaca(state, cubit, 'golem');
                  await cubit.definirEscolhaHook(
                    'golem_fonte_elemental',
                    pair.$1,
                  );
                },
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo: 'Propósito de Criação (Golem)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Golens não escolhem Origem — em troca, recebem 1 poder geral à escolha.',
                style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
              ),
              const SizedBox(height: T20Space.sm),
              T20SlotEscolhaCard(
                rotulo: 'Poder Geral (Propósito de Criação)',
                titulo: poder?.name ?? 'Toque para escolher um poder geral',
                badgeTexto:
                    poder == null ? null : rotuloCategoriaPoderT20(poder.type),
                descricao: poder?.description,
                selecionado: poder != null,
                onTap: () async {
                  final todos = [
                    ...state.poderesGerais,
                    ...state.poderesTormenta,
                  ]..sort((a, b) => a.name.compareTo(b.name));
                  final escolhido = await abrirSeletorPoderT20(
                    context,
                    state: state,
                    poderes: todos,
                    atualId: poderId,
                    bloquearPorRequisitos: false,
                  );
                  if (escolhido != null) {
                    await _garantirRaca(state, cubit, 'golem');
                    await cubit.definirEscolhaHook(
                      'golem_proposito_poder',
                      escolhido,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEscolhasQareen(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final elem = state.rascunho.escolhasHooks['qareen_elemento'] as String?;
    final magiaId =
        state.rascunho.escolhasHooks['qareen_tatuagem_magia'] as String?;
    final magia = magiaId == null
        ? null
        : state.magiasPrimeiroCirculo
            .where((m) => m.id == magiaId)
            .firstOrNull;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        T20Secao(
          titulo: 'Resistência Elemental — RD 10 (Qareen)',
          child: Wrap(
            spacing: T20Space.xs,
            runSpacing: T20Space.xs,
            children: const [
              ('frio', 'Água (Frio)'),
              ('eletricidade', 'Ar (Eletricidade)'),
              ('fogo', 'Fogo'),
              ('acido', 'Terra (Ácido)'),
              ('luz', 'Luz'),
              ('trevas', 'Trevas'),
            ].map((pair) {
              return ChoiceChip(
                visualDensity: VisualDensity.compact,
                labelStyle: textTheme.labelMedium,
                label: Text(pair.$2),
                selected: elem == pair.$1,
                onSelected: (_) async {
                  await _garantirRaca(state, cubit, 'qareen');
                  await cubit.definirEscolhaHook('qareen_elemento', pair.$1);
                },
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo: 'Tatuagem Mística (Qareen)',
          child: T20SlotEscolhaCard(
            rotulo: 'Magia de 1º círculo (atributo-chave Carisma)',
            titulo: magia?.name ?? 'Toque para escolher 1 magia de 1º círculo',
            badgeTexto: magia == null ? null : '1º círculo',
            descricao: magia?.description,
            selecionado: magia != null,
            onTap: () async {
              final escolhida = await abrirSeletorMagiaT20(
                context,
                magias: state.magiasPrimeiroCirculo,
                atualId: magiaId,
              );
              if (escolhida != null) {
                await _garantirRaca(state, cubit, 'qareen');
                await cubit.definirEscolhaHook(
                  'qareen_tatuagem_magia',
                  escolhida,
                );
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSeletorMagiasRaca(
    BuildContext context,
    WizardState state,
    WizardCubit cubit, {
    required String racaId,
    required String hookChave,
    required String titulo,
    required List<String> opcoesIds,
  }) {
    final escolhidas =
        (state.rascunho.escolhasHooks[hookChave] as List?)
                ?.cast<String>() ??
            const <String>[];
    final magiasOpcoes = state.magiasPrimeiroCirculo
        .where((m) => opcoesIds.contains(m.id))
        .toList(growable: false);
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return T20Secao(
      titulo: '$titulo (${escolhidas.length}/2)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Escolha 2 magias de 1º círculo (atributo-chave Carisma):',
            style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
          ),
          const SizedBox(height: T20Space.sm),
          ...magiasOpcoes.map((m) {
            final sel = escolhidas.contains(m.id);
            final podeTocar = sel || escolhidas.length < 2;
            return Padding(
              padding: const EdgeInsets.only(bottom: T20Space.xs),
              child: T20SurfaceCard(
                enfase: sel,
                onTap: podeTocar
                    ? () async {
                        await _garantirRaca(state, cubit, racaId);
                        final nova = List<String>.from(escolhidas);
                        if (sel) {
                          nova.remove(m.id);
                        } else if (nova.length < 2) {
                          nova.add(m.id);
                        }
                        await cubit.definirEscolhaHook(hookChave, nova);
                      }
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            m.name,
                            style: textTheme.titleSmall?.copyWith(
                              color: sel
                                  ? Theme.of(context).colorScheme.primary
                                  : tokens.destaque,
                            ),
                          ),
                        ),
                        Icon(
                          sel ? Icons.check_box : Icons.check_box_outline_blank,
                          size: 20,
                          color: sel
                              ? Theme.of(context).colorScheme.primary
                              : tokens.textoSuave,
                        ),
                      ],
                    ),
                    if (m.description.isNotEmpty) ...[
                      const SizedBox(height: T20Space.xs),
                      Text(
                        m.description,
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
            );
          }),
        ],
      ),
    );
  }

  Widget _buildVersatilHumano(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final p1Id = state.rascunho.escolhasHooks['versatil_pericia_1'] as String?;
    final p2Id = state.rascunho.escolhasHooks['versatil_pericia_2'] as String?;
    final poderId = state.rascunho.escolhasHooks['versatil_poder'] as String?;
    final usarPoder = _versatilUsarPoder ?? (poderId != null && poderId.isNotEmpty);

    final p1 = p1Id == null ? null : state.resolverPericia(p1Id);
    final p2 = p2Id == null ? null : state.resolverPericia(p2Id);
    final poder = poderId == null ? null : state.resolverPoder(poderId);
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    Future<void> garantirHumano() async {
      if (state.rascunho.racaId != 'humano') {
        await cubit.selecionarRaca('humano');
      }
    }

    return T20Secao(
      titulo: 'Versátil (Humano)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
            ),
            segments: const [
              ButtonSegment(value: false, label: Text('2 Perícias')),
              ButtonSegment(value: true, label: Text('1 Perícia + 1 Poder')),
            ],
            selected: {usarPoder},
            onSelectionChanged: (sel) async {
              final modoPoder = sel.first;
              setState(() => _versatilUsarPoder = modoPoder);
              await garantirHumano();
              if (modoPoder) {
                await cubit.definirEscolhaHook('versatil_pericia_2', null);
              } else {
                await cubit.definirEscolhaHook('versatil_poder', null);
              }
            },
          ),
          const SizedBox(height: T20Space.md),
          T20SlotEscolhaCard(
            rotulo: '1ª Perícia (Versátil)',
            titulo: p1?.name ?? 'Toque para escolher uma perícia',
            badgeTexto: p1?.atributo.toUpperCase(),
            descricao: p1?.description,
            selecionado: p1 != null,
            onTap: () async {
              final escolhida = await abrirSeletorPericiaT20(
                context,
                pericias: state.pericias,
                atualId: p1Id,
                excluidaId: p2Id,
              );
              if (escolhida != null) {
                await garantirHumano();
                await cubit.definirEscolhaHook('versatil_pericia_1', escolhida);
              }
            },
          ),
          const SizedBox(height: T20Space.sm),
          if (!usarPoder)
            T20SlotEscolhaCard(
              rotulo: '2ª Perícia (Versátil)',
              titulo: p2?.name ?? 'Toque para escolher a 2ª perícia',
              badgeTexto: p2?.atributo.toUpperCase(),
              descricao: p2?.description,
              selecionado: p2 != null,
              onTap: () async {
                final escolhida = await abrirSeletorPericiaT20(
                  context,
                  pericias: state.pericias,
                  atualId: p2Id,
                  excluidaId: p1Id,
                );
                if (escolhida != null) {
                  await garantirHumano();
                  await cubit.definirEscolhaHook('versatil_pericia_2', escolhida);
                }
              },
            )
          else
            T20SlotEscolhaCard(
              rotulo: 'Poder Geral (Versátil)',
              titulo: poder?.name ?? 'Toque para escolher um poder geral',
              badgeTexto: poder == null ? null : rotuloCategoriaPoderT20(poder.type),
              subtitulo:
                  poder == null ? null : _resumoPrerequisitos(state, poder),
              descricao: poder?.description,
              selecionado: poder != null,
              onTap: () async {
                final todosGerais = [
                  ...state.poderesGerais,
                  ...state.poderesTormenta,
                ]..sort((a, b) => a.name.compareTo(b.name));
                final escolhido = await abrirSeletorPoderT20(
                  context,
                  state: state,
                  poderes: todosGerais,
                  atualId: poderId,
                  bloquearPorRequisitos: false,
                );
                if (escolhido != null) {
                  await garantirHumano();
                  await cubit.definirEscolhaHook('versatil_poder', escolhido);
                }
              },
            ),
          if (usarPoder) ...[
            const SizedBox(height: T20Space.xs),
            Text(
              'Dica: verifique os pré-requisitos do poder ao distribuir seus atributos na etapa 3.',
              style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
            ),
          ],
        ],
      ),
    );
  }
}

String _resumoPrerequisitos(WizardState state, PoderEntry poder) {
  final calc = state.calculada;
  if (calc == null) return '';
  final eleg = const PrerequisiteValidator().validar(
    ficha: state.rascunho,
    calculada: calc,
    poder: poder,
    classe: state.classeSelecionada,
    poderesPorId: state.poderesPorId,
  );
  if (eleg.pendencias.isEmpty) return '';
  return 'Pendente: ${eleg.pendencias.map((r) => r.descricao).join(', ')}';
}

String _siglaAtributo(String chave) {
  return switch (chave.toLowerCase()) {
    'for' || 'forca' || 'força' => 'FOR',
    'des' || 'destreza' => 'DES',
    'con' || 'constituicao' || 'constituição' => 'CON',
    'int' || 'inteligencia' || 'inteligência' => 'INT',
    'sab' || 'sabedoria' => 'SAB',
    'car' || 'carisma' => 'CAR',
    _ => chave.toUpperCase(),
  };
}

String _formatarIdFallback(String id) {
  return id
      .split('_')
      .where((s) => s.isNotEmpty)
      .map((s) => s[0].toUpperCase() + s.substring(1))
      .join(' ');
}
