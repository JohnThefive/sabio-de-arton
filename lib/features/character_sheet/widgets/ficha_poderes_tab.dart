import 'package:flutter/material.dart';

import '../../../core/rules/condition_engine.dart';
import '../../../core/rules/models/calculo_models.dart';
import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../ficha_cubit.dart';

enum _FiltroPoder { todos, ativas, passivas }

/// Aba de Poderes, Habilidades, Escolhas Pendentes e Proficiências & Sentidos.
class AbaPoderesTab extends StatefulWidget {
  const AbaPoderesTab({
    super.key,
    required this.state,
    required this.calc,
    required this.cubit,
  });

  final FichaState state;
  final FichaCalculada calc;
  final FichaCubit cubit;

  @override
  State<AbaPoderesTab> createState() => _AbaPoderesTabState();
}

class _AbaPoderesTabState extends State<AbaPoderesTab> {
  String _busca = '';
  _FiltroPoder _filtro = _FiltroPoder.todos;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final tokens = context.t20;
    final calc = widget.calc;
    final state = widget.state;
    final cubit = widget.cubit;

    final pendentes =
        calc.escolhasPendentes.where((e) => !e.resolvida).toList();
    final buscaNorm = ConditionEngine.normalizarBusca(_busca);

    final filtrados = calc.poderes.where((p) {
      final ehAtiva = p.toggleCombate != null || p.pmManualCost != null;
      if (_filtro == _FiltroPoder.ativas && !ehAtiva) return false;
      if (_filtro == _FiltroPoder.passivas && ehAtiva) return false;
      if (buscaNorm.isNotEmpty) {
        final nome = ConditionEngine.normalizarBusca(p.poder.name);
        if (!nome.contains(buscaNorm)) return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        // 1. Busca, filtros e botão + Poder
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Buscar poder ou habilidade...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _busca = v),
              ),
            ),
            const SizedBox(width: T20Space.sm),
            OutlinedButton.icon(
              onPressed: () => _mostrarCatalogoPoderes(context, state, cubit),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Poder'),
            ),
          ],
        ),
        const SizedBox(height: T20Space.xs),
        Wrap(
          spacing: T20Space.xs,
          children: [
            ChoiceChip(
              label: Text('Todos (${calc.poderes.length})'),
              selected: _filtro == _FiltroPoder.todos,
              onSelected: (_) => setState(() => _filtro = _FiltroPoder.todos),
            ),
            ChoiceChip(
              label: const Text('Ativas'),
              selected: _filtro == _FiltroPoder.ativas,
              onSelected: (_) => setState(() => _filtro = _FiltroPoder.ativas),
            ),
            ChoiceChip(
              label: const Text('Passivas'),
              selected: _filtro == _FiltroPoder.passivas,
              onSelected: (_) =>
                  setState(() => _filtro = _FiltroPoder.passivas),
            ),
          ],
        ),
        const SizedBox(height: T20Space.md),

        // 2. Banner de Escolhas Pendentes clicável para resolver direto na ficha
        if (pendentes.isNotEmpty) ...[
          T20SurfaceCard(
            enfase: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Escolhas pendentes (${pendentes.length})',
                  style: tt.titleSmall?.copyWith(color: tokens.aviso),
                ),
                const SizedBox(height: T20Space.xs),
                for (final pend in pendentes)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(pend.titulo, style: tt.bodySmall),
                    trailing: Text(
                      'Resolver',
                      style: tt.labelLarge?.copyWith(color: tokens.destaque),
                    ),
                    onTap: () =>
                        _resolverEscolhaPendente(context, state, calc, cubit, pend),
                  ),
              ],
            ),
          ),
          const SizedBox(height: T20Space.md),
        ],

        if (calc.totalPoderesTormentaEscalonamento > 0) ...[
          Wrap(
            spacing: T20Space.xs,
            runSpacing: T20Space.xs,
            children: [
              T20Badge(
                texto:
                    'Poderes da Tormenta: ${calc.totalPoderesTormentaEscalonamento}',
                tom: T20BadgeTom.erro,
              ),
              if (calc.perdaCarismaTormenta > 0)
                T20Badge(
                  texto: 'Perda Tormenta: -${calc.perdaCarismaTormenta}',
                  tom: T20BadgeTom.aviso,
                ),
            ],
          ),
          const SizedBox(height: T20Space.md),
        ],

        // 3. Lista compacta (título + badge + chevron; descrição no bottom sheet)
        if (filtrados.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: T20Space.lg),
            child: Text(
              calc.poderes.isEmpty
                  ? 'Nenhum poder registrado na ficha.'
                  : 'Nenhum poder encontrado para esse filtro.',
              style: tt.bodyMedium?.copyWith(color: tokens.textoSuave),
              textAlign: TextAlign.center,
            ),
          )
        else
          for (final item in filtrados)
            Padding(
              padding: const EdgeInsets.only(bottom: T20Space.xs),
              child: T20SurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: T20Space.md,
                  vertical: T20Space.sm,
                ),
                onTap: () => _mostrarDetalhePoder(context, state, item, cubit),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.poder.name, style: tt.titleSmall),
                          const SizedBox(height: 4),
                          _badgeCamada(item),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: tokens.textoSuave),
                  ],
                ),
              ),
            ),

        const SizedBox(height: T20Space.md),

        // 4. Rodapé recolhível: Proficiências & Sentidos
        T20SurfaceCard(
          padding: EdgeInsets.zero,
          child: ExpansionTile(
            title: Text('Proficiências & Sentidos', style: tt.titleSmall),
            subtitle: Text(
              '${calc.proficiencias.length} proficiência(s) • ${calc.sentidos.join(", ")}',
              style: tt.bodySmall?.copyWith(color: tokens.textoSuave),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(
              T20Space.md,
              0,
              T20Space.md,
              T20Space.md,
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Sentidos', style: tt.labelLarge),
              ),
              const SizedBox(height: T20Space.xs),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    for (final s in calc.sentidos)
                      T20Badge(texto: s, tom: T20BadgeTom.destaque),
                  ],
                ),
              ),
              const SizedBox(height: T20Space.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Proficiências', style: tt.labelLarge),
                  TextButton.icon(
                    onPressed: () => _adicionarProficienciaDialog(context, cubit),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Adicionar'),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    for (final prof in calc.proficiencias)
                      state.ficha.proficienciasExtras.contains(prof)
                          ? InputChip(
                              label: Text(prof),
                              onDeleted: () =>
                                  cubit.removerProficienciaExtra(prof),
                            )
                          : T20Badge(texto: prof),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

T20Badge _badgeCamada(PoderAvaliado item) {
  if (item.pmManualCost != null) {
    return T20Badge(
      texto: 'Ação manual · ${item.pmManualCost} PM',
      tom: T20BadgeTom.magia,
    );
  }
  return switch (item.tier) {
    HookTier.declarative => const T20Badge(
        texto: 'Automático',
        tom: T20BadgeTom.sucesso,
      ),
    HookTier.customHandler => const T20Badge(
        texto: 'Subsistema',
        tom: T20BadgeTom.destaque,
      ),
    HookTier.manualOnly => const T20Badge(
        texto: 'Manual',
        tom: T20BadgeTom.neutro,
      ),
  };
}

String _explicacaoHook(PoderAvaliado item) {
  if (item.toggleCombate != null) {
    return 'Poder ativável em combate: ative o interruptor na aba Geral para aplicar os bônus em tempo real.';
  }
  if (item.tier == HookTier.declarative) {
    return 'Aplicado automaticamente nos cálculos da ficha.';
  }
  if (item.tier == HookTier.customHandler) {
    return 'Gerenciado por subsistema da ficha; confira se há opções ou lembretes situacionais.';
  }
  if (item.pmManualCost != null) {
    return 'Ação manual: o app desconta ${item.pmManualCost} PM quando você ativar, mas os efeitos situacionais são controlados na mesa.';
  }
  return 'Controle manual: este poder depende do contexto da cena e não é somado automaticamente nos números da ficha.';
}

void _mostrarDetalhePoder(
  BuildContext context,
  FichaState state,
  PoderAvaliado item,
  FichaCubit cubit,
) {
  final tt = Theme.of(context).textTheme;
  final extraPm = state.calculada?.bonusCustoPmCondicoes ?? 0;
  final custoTotal =
      item.pmManualCost != null ? item.pmManualCost! + extraPm : null;
  final mencionaPm = item.ehManual &&
      item.pmManualCost == null &&
      RegExp(r'\bPM\b|pontos? de mana', caseSensitive: false)
          .hasMatch(item.poder.description);
  final ehExtra = state.ficha.poderesExtrasIds.contains(item.poder.id);
  var pmVariavel = 1;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setSheetState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(T20Space.lg),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.poder.name, style: tt.headlineSmall),
                const SizedBox(height: T20Space.sm),
                Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    _badgeCamada(item),
                    if (item.pmManualCost != null)
                      T20Badge(
                        texto: extraPm > 0
                            ? '$custoTotal PM (+$extraPm Alquebrado)'
                            : '${item.pmManualCost} PM',
                        tom: T20BadgeTom.magia,
                      ),
                  ],
                ),
                const SizedBox(height: T20Space.md),
                T20SurfaceCard(
                  superficieAlt: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        item.ehManual
                            ? Icons.info_outline
                            : Icons.verified_outlined,
                        size: 18,
                        color: item.ehManual
                            ? ctx2.t20.aviso
                            : ctx2.t20.sucesso,
                      ),
                      const SizedBox(width: T20Space.sm),
                      Expanded(
                        child: Text(
                          _explicacaoHook(item),
                          style: tt.bodySmall?.copyWith(
                            color: ctx2.t20.textoSuave,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: T20Space.md),
                Text(item.poder.description, style: tt.bodyMedium),
                if (item.pmManualCost != null) ...[
                  const SizedBox(height: T20Space.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        cubit.gastarPmManual(
                          item.poder.name,
                          item.pmManualCost!,
                        );
                      },
                      icon: const Icon(Icons.bolt),
                      label: Text('Ativar (-$custoTotal PM)'),
                    ),
                  ),
                ] else if (mencionaPm) ...[
                  const SizedBox(height: T20Space.md),
                  const Divider(),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Diminuir PM',
                        onPressed: pmVariavel > 1
                            ? () => setSheetState(() => pmVariavel--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('$pmVariavel PM', style: tt.titleSmall),
                      IconButton(
                        tooltip: 'Aumentar PM',
                        onPressed: () => setSheetState(() => pmVariavel++),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                      const SizedBox(width: T20Space.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            cubit.gastarPmManual(item.poder.name, pmVariavel);
                          },
                          icon: const Icon(Icons.bolt, size: 18),
                          label: Text(
                            'Gastar ${pmVariavel + extraPm} PM',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (ehExtra) ...[
                  const SizedBox(height: T20Space.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        cubit.removerPoderExtra(item.poder.id);
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remover poder extra'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void _resolverEscolhaPendente(
  BuildContext context,
  FichaState state,
  FichaCalculada calc,
  FichaCubit cubit,
  PendingChoice pend,
) {
  final tt = Theme.of(context).textTheme;

  if (pend.tipo == 'attribute') {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(T20Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(pend.titulo, style: tt.headlineSmall),
              const SizedBox(height: T20Space.md),
              Wrap(
                spacing: T20Space.sm,
                runSpacing: T20Space.sm,
                children: [
                  for (final s in const ['FOR', 'DES', 'CON', 'INT', 'SAB', 'CAR'])
                    ActionChip(
                      label: Text('+1 $s'),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        cubit.resolverEscolhaHook(pend.sourcePoderId, [s]);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return;
  }

  final pericias = calc.pericias.values.toList()
    ..sort((a, b) => a.pericia.name.compareTo(b.pericia.name));
  final poderesFiltrados = pend.tipo == 'skill_or_tormenta_power'
      ? state.todosPoderesCatalogo
          .where((p) => p.type == 'poder_tormenta')
          .toList()
      : state.todosPoderesCatalogo
          .where((p) => p.type != 'habilidade_classe' && p.type != 'habilidade_de_raca')
          .toList();
  var modoPoder = false;
  var busca = '';

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setSheetState) {
        final buscaNorm = ConditionEngine.normalizarBusca(busca);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          maxChildSize: 0.92,
          builder: (_, ctrl) => SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    T20Space.lg,
                    T20Space.lg,
                    T20Space.lg,
                    T20Space.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(pend.titulo, style: tt.titleLarge),
                      if (pend.tipo != 'skill') ...[
                        const SizedBox(height: T20Space.sm),
                        SegmentedButton<bool>(
                          segments: [
                            const ButtonSegment(
                              value: false,
                              label: Text('Perícia'),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text(
                                pend.tipo == 'skill_or_tormenta_power'
                                    ? 'Poder Tormenta'
                                    : 'Poder',
                              ),
                            ),
                          ],
                          selected: {modoPoder},
                          onSelectionChanged: (s) =>
                              setSheetState(() => modoPoder = s.first),
                        ),
                      ],
                      const SizedBox(height: T20Space.sm),
                      TextField(
                        decoration: const InputDecoration(
                          hintText: 'Filtrar opção...',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (v) => setSheetState(() => busca = v),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: modoPoder
                      ? ListView(
                          controller: ctrl,
                          padding: const EdgeInsets.symmetric(
                            horizontal: T20Space.lg,
                          ),
                          children: [
                            for (final p in poderesFiltrados.where(
                              (p) =>
                                  buscaNorm.isEmpty ||
                                  ConditionEngine.normalizarBusca(p.name)
                                      .contains(buscaNorm),
                            ))
                              ListTile(
                                title: Text(p.name),
                                subtitle: Text(p.description, maxLines: 1),
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  if (pend.id == 'deformidade_slot_2') {
                                    cubit.resolverEscolhaHook(
                                      'deformidade_poder_tormenta',
                                      p.id,
                                    );
                                  } else if (pend.id == 'versatil_slot_2') {
                                    cubit.resolverEscolhaHook('versatil_poder', p.id);
                                  } else if (pend.id == 'memoria_postuma_slot') {
                                    cubit.resolverEscolhaHook(
                                      'memoria_postuma_poder',
                                      p.id,
                                    );
                                  }
                                },
                              ),
                          ],
                        )
                      : ListView(
                          controller: ctrl,
                          padding: const EdgeInsets.symmetric(
                            horizontal: T20Space.lg,
                          ),
                          children: [
                            for (final per in pericias.where(
                              (per) =>
                                  buscaNorm.isEmpty ||
                                  ConditionEngine.normalizarBusca(per.pericia.name)
                                      .contains(buscaNorm),
                            ))
                              ListTile(
                                title: Text(per.pericia.name),
                                subtitle: Text(per.pericia.atributo),
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  final pid = per.pericia.id;
                                  if (pend.id == 'deformidade_slot_1' ||
                                      pend.id == 'deformidade_slot_2') {
                                    final atuais = (state.ficha.escolhasHooks[
                                                'deformidade_pericias'] as List?)
                                            ?.map((e) => e.toString())
                                            .toList() ??
                                        <String>[];
                                    if (!atuais.contains(pid)) atuais.add(pid);
                                    cubit.resolverEscolhaHook(
                                      'deformidade_pericias',
                                      atuais,
                                    );
                                  } else if (pend.id == 'versatil_slot_1') {
                                    cubit.resolverEscolhaHook(
                                      'versatil_pericia_1',
                                      pid,
                                    );
                                  } else if (pend.id == 'versatil_slot_2') {
                                    cubit.resolverEscolhaHook(
                                      'versatil_pericia_2',
                                      pid,
                                    );
                                  } else if (pend.id == 'memoria_postuma_slot') {
                                    cubit.resolverEscolhaHook(
                                      'memoria_postuma_pericia',
                                      pid,
                                    );
                                  }
                                },
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

void _mostrarCatalogoPoderes(
  BuildContext context,
  FichaState state,
  FichaCubit cubit,
) {
  var busca = '';
  final atuaisIds = state.calculada?.poderes.map((p) => p.poder.id).toSet() ?? {};

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setSheetState) {
        final buscaNorm = ConditionEngine.normalizarBusca(busca);
        final poderes = state.todosPoderesCatalogo.where((p) {
          if (buscaNorm.isEmpty) return true;
          return ConditionEngine.normalizarBusca(p.name).contains(buscaNorm);
        }).toList();
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          maxChildSize: 0.92,
          builder: (_, ctrl) => SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(T20Space.lg),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar poder no compêndio...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setSheetState(() => busca = v),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: ctrl,
                    padding: const EdgeInsets.symmetric(horizontal: T20Space.lg),
                    itemCount: poderes.length,
                    itemBuilder: (_, i) {
                      final p = poderes[i];
                      final jaTem = atuaisIds.contains(p.id);
                      return ListTile(
                        title: Text(p.name),
                        subtitle: Text(p.description, maxLines: 1),
                        trailing: jaTem
                            ? const T20Badge(
                                texto: 'Na ficha',
                                tom: T20BadgeTom.sucesso,
                              )
                            : const Icon(Icons.add_circle_outline),
                        onTap: jaTem
                            ? null
                            : () {
                                Navigator.of(ctx).pop();
                                cubit.adicionarPoderExtra(p.id);
                              },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

void _adicionarProficienciaDialog(BuildContext context, FichaCubit cubit) {
  final ctrl = TextEditingController();
  const sugestoes = [
    'Armas Marciais',
    'Armas Exóticas',
    'Armas de Fogo',
    'Armaduras Pesadas',
    'Escudos',
  ];

  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Adicionar proficiência'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: T20Space.xs,
            runSpacing: T20Space.xs,
            children: [
              for (final s in sugestoes)
                ActionChip(
                  label: Text(s),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    cubit.adicionarProficienciaExtra(s);
                  },
                ),
            ],
          ),
          const SizedBox(height: T20Space.md),
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Ou digite uma proficiência',
              hintText: 'Ex.: Espada Bastarda, Idioma Élfico',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final texto = ctrl.text.trim();
            Navigator.of(ctx).pop();
            if (texto.isNotEmpty) {
              cubit.adicionarProficienciaExtra(texto);
            }
          },
          child: const Text('Salvar'),
        ),
      ],
    ),
  );
}
