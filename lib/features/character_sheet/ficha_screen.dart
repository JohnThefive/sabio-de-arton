import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/rules/models/calculo_models.dart';
import '../../core/rules/regras_atributos.dart';
import '../../data/compendium/models/compendium_models.dart';
import '../../design/components/t20_components.dart';
import '../../design/theme/t20_theme.dart';
import '../../design/theme/t20_tokens.dart';
import 'ficha_cubit.dart';

class FichaScreen extends StatefulWidget {
  const FichaScreen({super.key});

  @override
  State<FichaScreen> createState() => _FichaScreenState();
}

class _FichaScreenState extends State<FichaScreen> {
  int _abaAtual = 0;
  String _buscaPericia = '';
  final _random = Random();

  void _mostrarBreakdown(
    BuildContext context, {
    required String titulo,
    required ValorCalculado valor,
  }) {
    final tt = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(T20Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(titulo, style: tt.headlineSmall),
                  Text(
                    '${valor.total}',
                    style: tt.displaySmall?.copyWith(color: ctx.t20.destaque),
                  ),
                ],
              ),
              const SizedBox(height: T20Space.md),
              const Divider(),
              const SizedBox(height: T20Space.sm),
              for (final parcela in valor.parcelas)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: T20Space.xs),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(parcela.rotulo, style: tt.bodyMedium),
                      Text(parcela.valorFormatado, style: tt.titleSmall),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _rolarPericia(BuildContext context, PericiaCalculada pericia) {
    final d20 = _random.nextInt(20) + 1;
    final total = d20 + pericia.total;
    final tt = Theme.of(context).textTheme;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(T20Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Teste de ${pericia.pericia.name}', style: tt.headlineSmall),
              const SizedBox(height: T20Space.md),
              T20SurfaceCard(
                enfase: true,
                superficieAlt: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('1d20 ($d20) ${pericia.totalFormatado}', style: tt.titleMedium),
                        if (d20 == 20)
                          const Padding(
                            padding: EdgeInsets.only(top: T20Space.xs),
                            child: T20Badge(
                              texto: '20 natural',
                              tom: T20BadgeTom.sucesso,
                            ),
                          ),
                        if (d20 == 1)
                          const Padding(
                            padding: EdgeInsets.only(top: T20Space.xs),
                            child: T20Badge(
                              texto: '1 natural',
                              tom: T20BadgeTom.erro,
                            ),
                          ),
                      ],
                    ),
                    Text(
                      '$total',
                      style: tt.displaySmall?.copyWith(color: ctx.t20.destaque),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: T20Space.md),
              for (final p in pericia.parcelas)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: T20Space.xs),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(p.rotulo, style: tt.bodyMedium),
                      Text(p.valorFormatado, style: tt.titleSmall),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _mostrarDetalhePoder(BuildContext context, PoderAvaliado item) {
    final tt = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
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
                  children: [
                    _badgeCamada(item.tier),
                    if (item.pmManualCost != null)
                      T20Badge(
                        texto: '${item.pmManualCost} PM',
                        tom: T20BadgeTom.magia,
                      ),
                  ],
                ),
                const SizedBox(height: T20Space.md),
                Text(item.poder.description, style: tt.bodyMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _abrirSeletorCondicoes(BuildContext context, FichaState state) {
    final cubit = context.read<FichaCubit>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (_, controller) => BlocProvider.value(
          value: cubit,
          child: BlocBuilder<FichaCubit, FichaState>(
            builder: (ctx2, liveState) {
              final ativas = liveState.ficha.condicoesAtivasIds.toSet();
              return ListView.separated(
                controller: controller,
                padding: const EdgeInsets.all(T20Space.lg),
                itemCount: liveState.todasCondicoes.length,
                separatorBuilder: (_, _) => const SizedBox(height: T20Space.sm),
                itemBuilder: (_, i) {
                  final cond = liveState.todasCondicoes[i];
                  final selecionada = ativas.contains(cond.id);
                  return T20SurfaceCard(
                    enfase: selecionada,
                    onTap: () => cubit.alternarCondicao(cond.id),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cond.name,
                                style: Theme.of(ctx2).textTheme.titleMedium,
                              ),
                              const SizedBox(height: T20Space.xs),
                              Text(
                                cond.description,
                                style: Theme.of(ctx2).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Checkbox(
                          value: selecionada,
                          onChanged: (_) => cubit.alternarCondicao(cond.id),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  T20Badge _badgeCamada(HookTier tier) {
    return switch (tier) {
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

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FichaCubit, FichaState>(
      listenWhen: (prev, curr) =>
          curr.mensagemFeedback != null &&
          curr.mensagemFeedback != prev.mensagemFeedback,
      listener: (context, state) {
        if (state.mensagemFeedback != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.mensagemFeedback!)),
          );
        }
      },
      builder: (context, state) {
        final calc = state.calculada;
        final cubit = context.read<FichaCubit>();

        return Scaffold(
          appBar: AppBar(
            title: Text(state.ficha.nome),
            actions: [
              IconButton(
                tooltip: 'Descanso completo (restaurar PV e PM)',
                onPressed: calc == null ? null : () => cubit.descansoCompleto(),
                icon: const Icon(Icons.hotel_outlined),
              ),
            ],
          ),
          body: SafeArea(
            child: state.carregando || calc == null
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      T20VitalBar(
                        pvAtual: state.pvAtual,
                        pvMax: calc.pvMax.total,
                        pmAtual: state.pmAtual,
                        pmMax: calc.pmMax.total,
                        defesa: calc.defesa.total,
                        onAjustarPv: cubit.ajustarPv,
                        onAjustarPm: cubit.ajustarPm,
                        onTapDefesa: () => _mostrarBreakdown(
                          context,
                          titulo: 'Defesa',
                          valor: calc.defesa,
                        ),
                        onTapPv: () => _mostrarBreakdown(
                          context,
                          titulo: 'PV máximo',
                          valor: calc.pvMax,
                        ),
                        onTapPm: () => _mostrarBreakdown(
                          context,
                          titulo: 'PM máximo',
                          valor: calc.pmMax,
                        ),
                      ),
                      Expanded(
                        child: switch (_abaAtual) {
                          0 => _buildAbaGeral(context, state, calc, cubit),
                          1 => _buildAbaPericias(context, calc),
                          2 => _buildAbaPoderes(context, calc, cubit),
                          _ => _buildAbaGrimorioEquipamento(context, state),
                        },
                      ),
                    ],
                  ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _abaAtual,
            onDestinationSelected: (i) => setState(() => _abaAtual = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Geral',
              ),
              NavigationDestination(
                icon: Icon(Icons.checklist_outlined),
                selectedIcon: Icon(Icons.checklist),
                label: 'Perícias',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome),
                label: 'Poderes',
              ),
              NavigationDestination(
                icon: Icon(Icons.backpack_outlined),
                selectedIcon: Icon(Icons.backpack),
                label: 'Magia e Itens',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAbaGeral(
    BuildContext context,
    FichaState state,
    FichaCalculada calc,
    FichaCubit cubit,
  ) {
    final tt = Theme.of(context).textTheme;
    final tokens = context.t20;
    final subtitulo = [
      if (state.raca != null) state.raca!.name,
      if (state.classesEntries.isNotEmpty)
        state.classesEntries.map((c) => c.name).join(' / '),
      'Nível ${state.ficha.nivelTotal}',
      if (state.origem != null) state.origem!.name,
      if (state.divindade != null) 'Devoto de ${state.divindade!.name}',
    ].join(' • ');

    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        Text(subtitulo, style: tt.bodySmall),
        const SizedBox(height: T20Space.md),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: T20Space.sm,
          crossAxisSpacing: T20Space.sm,
          childAspectRatio: 1.25,
          children: [
            for (final sigla in AtributosT20.siglas)
              T20SurfaceCard(
                padding: const EdgeInsets.all(T20Space.sm),
                onTap: () => _mostrarBreakdown(
                  context,
                  titulo: AtributosT20.nomes[sigla] ?? sigla,
                  valor: calc.atributos[sigla]!,
                ),
                semanticLabel:
                    '${AtributosT20.nomes[sigla]} ${calc.atributo(sigla)}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(sigla, style: tt.labelMedium),
                    Text(
                      calc.atributo(sigla) >= 0
                          ? '+${calc.atributo(sigla)}'
                          : '${calc.atributo(sigla)}',
                      style: tt.headlineSmall?.copyWith(color: tokens.destaque),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: T20Space.md),
        Wrap(
          spacing: T20Space.sm,
          runSpacing: T20Space.sm,
          children: [
            T20Badge(texto: 'Deslocamento ${calc.deslocamentoMetros.total}m'),
            T20Badge(texto: 'Carga máx. ${calc.cargaMaxima.total} esp.'),
            if (calc.rdPadrao.total > 0)
              T20Badge(
                texto: 'RD ${calc.rdPadrao.total}',
                tom: T20BadgeTom.sucesso,
              ),
            if (calc.penalidadeArmaduraTotal > 0)
              T20Badge(
                texto: 'Pen. armadura -${calc.penalidadeArmaduraTotal}',
                tom: T20BadgeTom.aviso,
              ),
          ],
        ),
        if (calc.togglesCombate.isNotEmpty) ...[
          const SizedBox(height: T20Space.lg),
          T20Secao(
            titulo: 'Poderes ativáveis em combate',
            child: Column(
              children: [
                for (final toggle in calc.togglesCombate)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(toggle.nome, style: tt.titleSmall),
                    subtitle: Text(
                      [
                        if (toggle.pmCost > 0) '${toggle.pmCost} PM',
                        if (toggle.attackBonus != 0)
                          'Ataque ${toggle.attackBonus > 0 ? "+${toggle.attackBonus}" : toggle.attackBonus}',
                        if (toggle.damageBonus != 0)
                          'Dano +${toggle.damageBonus}',
                        if (toggle.defenseBonus != 0)
                          'Defesa +${toggle.defenseBonus}',
                      ].join(' • '),
                      style: tt.bodySmall,
                    ),
                    value: toggle.ativo,
                    onChanged: (_) =>
                        cubit.alternarToggleCombate(toggle.poderId),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo: 'Condições ativas',
          subtitulo: state.ficha.condicoesAtivasIds.isEmpty
              ? 'Nenhuma condição ativa'
              : '${state.ficha.condicoesAtivasIds.length} ativa(s)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.ficha.condicoesAtivasIds.isNotEmpty)
                Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    for (final cId in state.ficha.condicoesAtivasIds)
                      InputChip(
                        label: Text(
                          state.todasCondicoes
                                  .where((c) => c.id == cId)
                                  .firstOrNull
                                  ?.name ??
                              cId,
                        ),
                        onDeleted: () => cubit.alternarCondicao(cId),
                      ),
                  ],
                ),
              const SizedBox(height: T20Space.sm),
              OutlinedButton.icon(
                onPressed: () => _abrirSeletorCondicoes(context, state),
                icon: const Icon(Icons.add),
                label: const Text('Gerenciar condições'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAbaPericias(BuildContext context, FichaCalculada calc) {
    final tt = Theme.of(context).textTheme;
    final lista = calc.pericias.values.where((p) {
      if (_buscaPericia.trim().isEmpty) return true;
      return p.pericia.name
          .toLowerCase()
          .contains(_buscaPericia.trim().toLowerCase());
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(T20Space.md),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar perícia...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _buscaPericia = v),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              T20Space.md,
              0,
              T20Space.md,
              T20Space.lg,
            ),
            itemCount: lista.length,
            separatorBuilder: (_, _) => const SizedBox(height: T20Space.xs),
            itemBuilder: (context, index) {
              final item = lista[index];
              return T20SurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: T20Space.md,
                  vertical: T20Space.sm,
                ),
                onTap: () => _rolarPericia(context, item),
                semanticLabel:
                    'Rolar ${item.pericia.name}, bônus ${item.totalFormatado}',
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(item.pericia.name, style: tt.titleSmall),
                              const SizedBox(width: T20Space.xs),
                              Text(
                                '(${item.pericia.atributo})',
                                style: tt.bodySmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: T20Space.xs),
                          Wrap(
                            spacing: T20Space.xs,
                            children: [
                              if (item.treinada)
                                const T20Badge(
                                  texto: 'Treinada',
                                  tom: T20BadgeTom.sucesso,
                                ),
                              if (item.bloqueadaSemTreino)
                                const T20Badge(
                                  texto: 'Somente treinada',
                                  tom: T20BadgeTom.aviso,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Text(
                      item.totalFormatado,
                      style: tt.titleLarge?.copyWith(
                        color: context.t20.destaque,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAbaPoderes(
    BuildContext context,
    FichaCalculada calc,
    FichaCubit cubit,
  ) {
    final tt = Theme.of(context).textTheme;
    if (calc.poderes.isEmpty) {
      return Center(
        child: Text(
          'Nenhum poder registrado na ficha.',
          style: tt.bodyMedium,
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(T20Space.lg),
      itemCount: calc.poderes.length,
      separatorBuilder: (_, _) => const SizedBox(height: T20Space.sm),
      itemBuilder: (context, index) {
        final item = calc.poderes[index];
        return T20SurfaceCard(
          onTap: () => _mostrarDetalhePoder(context, item),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.poder.name, style: tt.titleMedium),
                    const SizedBox(height: T20Space.xs),
                    Wrap(
                      spacing: T20Space.xs,
                      runSpacing: T20Space.xs,
                      children: [
                        _badgeCamada(item.tier),
                        if (item.pmManualCost != null)
                          T20Badge(
                            texto: '${item.pmManualCost} PM',
                            tom: T20BadgeTom.magia,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (item.pmManualCost != null)
                OutlinedButton(
                  onPressed: () => cubit.gastarPmManual(
                    item.poder.name,
                    item.pmManualCost!,
                  ),
                  child: Text('Gastar ${item.pmManualCost} PM'),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAbaGrimorioEquipamento(BuildContext context, FichaState state) {
    final tt = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        T20Secao(
          titulo: 'Equipamento',
          subtitulo: 'T\$ ${state.ficha.tibares}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (state.armaduraEquipada != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(state.armaduraEquipada!.name),
                  subtitle: Text(
                    'Defesa +${state.armaduraEquipada!.defenseBonus} • Pen. ${state.armaduraEquipada!.armorPenalty}',
                  ),
                ),
              if (state.escudoEquipado != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(state.escudoEquipado!.name),
                  subtitle: Text(
                    'Defesa +${state.escudoEquipado!.defenseBonus} • Pen. ${state.escudoEquipado!.armorPenalty}',
                  ),
                ),
              for (final arma in state.armasEquipadas)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(arma.name),
                  subtitle: Text(
                    '${arma.damage ?? "-"} (${arma.critical ?? "x2"}) • ${arma.damageType ?? ""}',
                  ),
                ),
              if (state.armaduraEquipada == null &&
                  state.escudoEquipado == null &&
                  state.armasEquipadas.isEmpty)
                Text('Nenhum equipamento equipado.', style: tt.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: T20Space.lg),
        T20Tema(
          contexto: T20Contexto.magia,
          child: Builder(
            builder: (magiaCtx) => T20SurfaceCard(
              enfase: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Grimório',
                    style: Theme.of(magiaCtx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: T20Space.sm),
                  if (state.magiasConhecidas.isEmpty)
                    Text(
                      'Nenhuma magia conhecida.',
                      style: Theme.of(magiaCtx).textTheme.bodySmall,
                    )
                  else
                    for (final magia in state.magiasConhecidas)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          magia.name,
                          style: Theme.of(magiaCtx).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          '${magia.circle}º círculo • ${magia.school} • ${magia.execution} • ${magia.range}',
                          style: Theme.of(magiaCtx).textTheme.bodySmall,
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
