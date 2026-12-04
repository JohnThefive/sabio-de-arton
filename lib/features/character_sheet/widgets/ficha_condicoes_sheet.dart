import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/rules/condition_engine.dart';
import '../../../core/rules/models/calculo_models.dart';
import '../../../core/rules/models/personagem_ficha.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../ficha_cubit.dart';
import 'ficha_vitais_modals.dart';

/// Faixa fixa abaixo da T20VitalBar que exibe condições, efeitos da mesa e avisos situacionais.
class FaixaCondicoesEEfeitosAtivos extends StatelessWidget {
  const FaixaCondicoesEEfeitosAtivos({
    super.key,
    required this.state,
    required this.calc,
    required this.cubit,
  });

  final FichaState state;
  final FichaCalculada calc;
  final FichaCubit cubit;

  @override
  Widget build(BuildContext context) {
    final efeitosAtivos = state.ficha.efeitosTemporarios
        .where((e) => e.ativo)
        .toList(growable: false);
    final temCondicoes = state.ficha.condicoesAtivasIds.isNotEmpty;
    final temEfeitos = efeitosAtivos.isNotEmpty;
    final temAvisos = calc.avisosAtivos.isNotEmpty;

    if (!state.punicaoDivinaAtiva && !temCondicoes && !temEfeitos && !temAvisos) {
      return const SizedBox.shrink();
    }

    final tokens = context.t20;
    final tt = Theme.of(context).textTheme;
    final catalogo = {for (final c in state.todasCondicoes) c.id: c};

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: T20Space.md,
        vertical: T20Space.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.superficieAlt,
        border: Border(
          bottom: BorderSide(
            color: tokens.bordaSutil,
            width: T20Stroke.sutil,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (state.punicaoDivinaAtiva || temCondicoes || temEfeitos)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (state.punicaoDivinaAtiva) ...[
                    _ChipFaixa(
                      semanticLabel: 'Detalhes da Punição Divina',
                      onTap: () => mostrarDialogoPunicaoDivina(
                        context,
                        nomeDivindade:
                            state.divindade?.name ?? 'sua divindade',
                        punicaoAtiva: true,
                        onConfirmar: cubit.alternarPunicaoDivina,
                      ),
                      child: const T20Badge(
                        icone: Icons.gavel,
                        texto: 'Punição Divina: PM bloqueado',
                        tom: T20BadgeTom.erro,
                      ),
                    ),
                    if (temCondicoes || temEfeitos)
                      const SizedBox(width: T20Space.xs),
                  ],
                  for (final cId in state.ficha.condicoesAtivasIds) ...[
                    _ChipFaixa(
                      semanticLabel:
                          'Condição ativa: ${ConditionEngine.nomeCondicao(cId, catalogo: catalogo)}',
                      onTap: () => mostrarDetalheCondicaoAtiva(
                        context,
                        cubit: cubit,
                        condicaoId: cId,
                      ),
                      child: T20Badge(
                        texto: ConditionEngine.nomeCondicao(
                          cId,
                          catalogo: catalogo,
                        ),
                        tom: T20BadgeTom.aviso,
                      ),
                    ),
                    const SizedBox(width: T20Space.xs),
                  ],
                  for (final efeito in efeitosAtivos) ...[
                    _ChipFaixa(
                      semanticLabel: 'Efeito ativo: ${efeito.nome}',
                      onTap: () => mostrarDetalheEfeitoAtivo(
                        context,
                        cubit: cubit,
                        efeito: efeito,
                      ),
                      child: T20Badge(
                        texto: efeito.possuiModificadorNumerico
                            ? '${efeito.nome} (${efeito.resumoModificadores})'
                            : efeito.nome,
                        tom: switch (efeito.tipo) {
                          TipoEfeitoTemporario.buff => T20BadgeTom.sucesso,
                          TipoEfeitoTemporario.debuff => T20BadgeTom.aviso,
                          TipoEfeitoTemporario.nota => T20BadgeTom.destaque,
                        },
                      ),
                    ),
                    const SizedBox(width: T20Space.xs),
                  ],
                ],
              ),
            ),
          if (temAvisos) ...[
            if (state.punicaoDivinaAtiva || temCondicoes || temEfeitos)
              const SizedBox(height: T20Space.xs),
            for (final aviso in calc.avisosAtivos.take(2))
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 14,
                      color: tokens.aviso,
                    ),
                    const SizedBox(width: T20Space.xs),
                    Expanded(
                      child: Text(
                        _textoAvisoCompacto(aviso, calc),
                        style: tt.bodySmall?.copyWith(color: tokens.textoSuave),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            if (calc.avisosAtivos.length > 2)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () =>
                      _mostrarTodosAvisos(context, calc.avisosAtivos, calc),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: T20Space.xs,
                    ),
                  ),
                  child: Text(
                    'Ver todos os ${calc.avisosAtivos.length} lembretes',
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  static String _textoAvisoCompacto(
    AvisoSituacional aviso,
    FichaCalculada calc,
  ) {
    if (aviso.defesaCondicional.isNotEmpty) {
      final partesDef = <String>[
        for (final e in aviso.defesaCondicional.entries)
          '${calc.defesa.total + e.value} vs ${e.key == 'Corpo a corpo' ? 'CaC' : e.key.toLowerCase()}',
      ];
      final desl =
          ConditionEngine.formatarDeslocamento(calc.deslocamentoEfetivoMetros);
      return '${aviso.titulo}: Defesa ${partesDef.join(' · ')} · Desl. $desl';
    }
    return '${aviso.titulo}: ${aviso.resumo}';
  }
}

class _ChipFaixa extends StatelessWidget {
  const _ChipFaixa({
    required this.child,
    required this.onTap,
    required this.semanticLabel,
  });

  final Widget child;
  final VoidCallback onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(T20Radius.pequeno),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

void _mostrarTodosAvisos(
  BuildContext context,
  List<AvisoSituacional> avisos,
  FichaCalculada calc,
) {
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
            Text('Lembretes situacionais ativos', style: tt.headlineSmall),
            const SizedBox(height: T20Space.md),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: avisos.length,
                separatorBuilder: (_, _) => const SizedBox(height: T20Space.xs),
                itemBuilder: (_, i) {
                  final aviso = avisos[i];
                  return T20SurfaceCard(
                    superficieAlt: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(aviso.titulo, style: tt.titleSmall),
                        const SizedBox(height: T20Space.xs),
                        Text(
                          FaixaCondicoesEEfeitosAtivos._textoAvisoCompacto(
                            aviso,
                            calc,
                          ),
                          style: tt.bodySmall,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Abre o detalhe rápido de uma condição ativa na faixa, com opção de escalonar ou remover.
void mostrarDetalheCondicaoAtiva(
  BuildContext context, {
  required FichaCubit cubit,
  required String condicaoId,
}) {
  final state = cubit.state;
  final catalogo = {for (final c in state.todasCondicoes) c.id: c};
  final entry = catalogo[condicaoId];
  final nome = ConditionEngine.nomeCondicao(condicaoId, catalogo: catalogo);
  final resumo =
      ConditionEngine.resumoCurtoCondicao(condicaoId, catalogo: catalogo);
  final destinoId =
      ConditionEngine.escalonaPara(condicaoId, entry: entry);
  final nomeDestino = destinoId != null
      ? ConditionEngine.nomeCondicao(destinoId, catalogo: catalogo)
      : null;

  final tt = Theme.of(context).textTheme;
  showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(T20Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(nome, style: tt.headlineSmall),
            if (resumo.isNotEmpty) ...[
              const SizedBox(height: T20Space.sm),
              Wrap(
                spacing: T20Space.xs,
                runSpacing: T20Space.xs,
                children: [
                  for (final item in resumo)
                    T20Badge(texto: item, tom: T20BadgeTom.aviso),
                ],
              ),
            ],
            if (entry != null && entry.description.isNotEmpty) ...[
              const SizedBox(height: T20Space.md),
              T20SurfaceCard(
                superficieAlt: true,
                child: Text(entry.description, style: tt.bodyMedium),
              ),
            ],
            const SizedBox(height: T20Space.lg),
            if (destinoId != null && nomeDestino != null) ...[
              FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  cubit.escalonarCondicao(condicaoId, destinoId);
                },
                icon: const Icon(Icons.trending_up),
                label: Text('Escalonar para $nomeDestino'),
              ),
              const SizedBox(height: T20Space.sm),
            ],
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                cubit.alternarCondicao(condicaoId);
              },
              icon: const Icon(Icons.close),
              label: const Text('Remover condição'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Abre o detalhe rápido de um efeito temporário ativo da mesa.
void mostrarDetalheEfeitoAtivo(
  BuildContext context, {
  required FichaCubit cubit,
  required EfeitoTemporarioFicha efeito,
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
                Flexible(child: Text(efeito.nome, style: tt.headlineSmall)),
                T20Badge(
                  texto: efeito.tipo.rotulo,
                  tom: switch (efeito.tipo) {
                    TipoEfeitoTemporario.buff => T20BadgeTom.sucesso,
                    TipoEfeitoTemporario.debuff => T20BadgeTom.aviso,
                    TipoEfeitoTemporario.nota => T20BadgeTom.destaque,
                  },
                ),
              ],
            ),
            if (efeito.possuiModificadorNumerico) ...[
              const SizedBox(height: T20Space.sm),
              T20SurfaceCard(
                superficieAlt: true,
                child: Text(efeito.resumoModificadores, style: tt.titleSmall),
              ),
            ],
            if (efeito.descricao.isNotEmpty) ...[
              const SizedBox(height: T20Space.sm),
              Text(efeito.descricao, style: tt.bodyMedium),
            ],
            const SizedBox(height: T20Space.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _mostrarFormularioEfeitoTemporario(
                        context,
                        cubit: cubit,
                        existente: efeito,
                      );
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'),
                  ),
                ),
                const SizedBox(width: T20Space.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      cubit.alternarEfeitoTemporario(efeito.id);
                    },
                    icon: const Icon(Icons.pause_circle_outline),
                    label: Text(efeito.ativo ? 'Desativar' : 'Ativar'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: T20Space.sm),
            TextButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                cubit.removerEfeitoTemporario(efeito.id);
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remover efeito'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Modal unificado com 2 abas: Condições oficiais T20 e Efeitos temporários da mesa.
void mostrarModalCondicoesEEfeitos(
  BuildContext context,
  FichaCubit cubit, {
  int abaInicial = 0,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => BlocProvider.value(
      value: cubit,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        maxChildSize: 0.94,
        minChildSize: 0.5,
        builder: (_, scrollController) => DefaultTabController(
          length: 2,
          initialIndex: abaInicial,
          child: _ConteudoModalCondicoesEEfeitos(
            scrollController: scrollController,
          ),
        ),
      ),
    ),
  );
}

class _ConteudoModalCondicoesEEfeitos extends StatefulWidget {
  const _ConteudoModalCondicoesEEfeitos({required this.scrollController});

  final ScrollController scrollController;

  @override
  State<_ConteudoModalCondicoesEEfeitos> createState() =>
      _ConteudoModalCondicoesEEfeitosState();
}

class _ConteudoModalCondicoesEEfeitosState
    extends State<_ConteudoModalCondicoesEEfeitos> {
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final tokens = context.t20;

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              T20Space.lg,
              T20Space.md,
              T20Space.sm,
              T20Space.xs,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Condições e efeitos', style: tt.headlineSmall),
                IconButton(
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const TabBar(
            tabs: [
              Tab(text: 'Condições T20'),
              Tab(text: 'Efeitos da mesa'),
            ],
          ),
          Expanded(
            child: BlocBuilder<FichaCubit, FichaState>(
              builder: (ctx, state) {
                final cubit = ctx.read<FichaCubit>();
                return TabBarView(
                  children: [
                    _buildAbaCondicoes(ctx, state, cubit, tokens, tt),
                    _buildAbaEfeitosMesa(ctx, state, cubit, tokens, tt),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAbaCondicoes(
    BuildContext context,
    FichaState state,
    FichaCubit cubit,
    T20Tokens tokens,
    TextTheme tt,
  ) {
    final ativas = state.ficha.condicoesAtivasIds.toSet();
    final catalogo = {for (final c in state.todasCondicoes) c.id: c};
    final buscaNorm = ConditionEngine.normalizarBusca(_busca);

    final filtradas = state.todasCondicoes.where((c) {
      if (buscaNorm.isEmpty) return true;
      final nomeNorm = ConditionEngine.normalizarBusca(c.name);
      final descNorm = ConditionEngine.normalizarBusca(c.description);
      return nomeNorm.contains(buscaNorm) || descNorm.contains(buscaNorm);
    }).toList()
      ..sort((a, b) {
        final aAtiva = ativas.contains(a.id) ? 0 : 1;
        final bAtiva = ativas.contains(b.id) ? 0 : 1;
        if (aAtiva != bAtiva) return aAtiva.compareTo(bAtiva);
        return a.name.compareTo(b.name);
      });

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            T20Space.lg,
            T20Space.md,
            T20Space.lg,
            T20Space.sm,
          ),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar condição (ex.: Caído, Abalado)...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _busca = v),
          ),
        ),
        SwitchListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: T20Space.lg),
          title: const Text('Acumular penalidades iguais'),
          subtitle: const Text(
            'Desligado = regra oficial T20 (aplica apenas a mais severa)',
          ),
          value: state.ficha.acumularPenalidadesCondicoes,
          onChanged: cubit.alternarAcumularPenalidadesCondicoes,
        ),
        Expanded(
          child: ListView.separated(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(
              T20Space.lg,
              T20Space.xs,
              T20Space.lg,
              T20Space.lg,
            ),
            itemCount: filtradas.length,
            separatorBuilder: (_, _) => const SizedBox(height: T20Space.sm),
            itemBuilder: (_, i) {
              final cond = filtradas[i];
              final selecionada = ativas.contains(cond.id);
              final resumo = ConditionEngine.resumoCurtoCondicao(
                cond.id,
                catalogo: catalogo,
              );
              final escalonaPara = ConditionEngine.escalonaPara(
                cond.id,
                entry: cond,
              );
              final nomeDestino = escalonaPara != null
                  ? ConditionEngine.nomeCondicao(
                      escalonaPara,
                      catalogo: catalogo,
                    )
                  : null;

              return T20SurfaceCard(
                enfase: selecionada,
                onTap: () => cubit.alternarCondicao(cond.id),
                semanticLabel:
                    '${cond.name}, ${selecionada ? 'ativa' : 'inativa'}',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(cond.name, style: tt.titleMedium),
                        ),
                        Checkbox(
                          value: selecionada,
                          onChanged: (_) => cubit.alternarCondicao(cond.id),
                        ),
                      ],
                    ),
                    if (resumo.isNotEmpty) ...[
                      const SizedBox(height: T20Space.xs),
                      Wrap(
                        spacing: T20Space.xs,
                        runSpacing: T20Space.xs,
                        children: [
                          for (final r in resumo)
                            T20Badge(
                              texto: r,
                              tom: selecionada
                                  ? T20BadgeTom.aviso
                                  : T20BadgeTom.neutro,
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: T20Space.xs),
                    Text(
                      cond.description,
                      style: tt.bodySmall?.copyWith(color: tokens.textoSuave),
                    ),
                    if (selecionada &&
                        escalonaPara != null &&
                        nomeDestino != null) ...[
                      const SizedBox(height: T20Space.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () =>
                              cubit.escalonarCondicao(cond.id, escalonaPara),
                          icon: const Icon(Icons.trending_up, size: 18),
                          label: Text('Escalonar para $nomeDestino'),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAbaEfeitosMesa(
    BuildContext context,
    FichaState state,
    FichaCubit cubit,
    T20Tokens tokens,
    TextTheme tt,
  ) {
    final efeitos = state.ficha.efeitosTemporarios;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            T20Space.lg,
            T20Space.md,
            T20Space.lg,
            T20Space.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _mostrarFormularioEfeitoTemporario(
                    context,
                    cubit: cubit,
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Novo efeito'),
                ),
              ),
              if (efeitos.isNotEmpty) ...[
                const SizedBox(width: T20Space.sm),
                OutlinedButton(
                  onPressed: cubit.limparEfeitosTemporarios,
                  child: const Text('Limpar'),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: efeitos.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(T20Space.lg),
                    child: T20SurfaceCard(
                      superficieAlt: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_fix_high_outlined,
                            color: tokens.textoSuave,
                            size: 32,
                          ),
                          const SizedBox(height: T20Space.sm),
                          Text(
                            'Nenhum efeito temporário cadastrado.',
                            style: tt.titleSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: T20Space.xs),
                          Text(
                            'Crie buffs, debuffs ou notas rápidas da mesa (ex.: Bênção +1 Ataque e Dano, Cobertura +5 Defesa, Furtivo no mato).',
                            style: tt.bodySmall?.copyWith(
                              color: tokens.textoSuave,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    T20Space.lg,
                    T20Space.xs,
                    T20Space.lg,
                    T20Space.lg,
                  ),
                  itemCount: efeitos.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: T20Space.sm),
                  itemBuilder: (_, i) {
                    final efeito = efeitos[i];
                    return T20SurfaceCard(
                      enfase: efeito.ativo,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(efeito.nome, style: tt.titleMedium),
                                    const SizedBox(height: T20Space.xs),
                                    T20Badge(
                                      texto: efeito.tipo.rotulo,
                                      tom: switch (efeito.tipo) {
                                        TipoEfeitoTemporario.buff =>
                                          T20BadgeTom.sucesso,
                                        TipoEfeitoTemporario.debuff =>
                                          T20BadgeTom.aviso,
                                        TipoEfeitoTemporario.nota =>
                                          T20BadgeTom.destaque,
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: efeito.ativo,
                                onChanged: (_) =>
                                    cubit.alternarEfeitoTemporario(efeito.id),
                              ),
                            ],
                          ),
                          if (efeito.possuiModificadorNumerico) ...[
                            const SizedBox(height: T20Space.xs),
                            Text(
                              efeito.resumoModificadores,
                              style: tt.bodyMedium?.copyWith(
                                color: tokens.destaque,
                              ),
                            ),
                          ],
                          if (efeito.descricao.isNotEmpty) ...[
                            const SizedBox(height: T20Space.xs),
                            Text(
                              efeito.descricao,
                              style: tt.bodySmall?.copyWith(
                                color: tokens.textoSuave,
                              ),
                            ),
                          ],
                          const SizedBox(height: T20Space.xs),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                tooltip: 'Editar efeito',
                                onPressed: () =>
                                    _mostrarFormularioEfeitoTemporario(
                                  context,
                                  cubit: cubit,
                                  existente: efeito,
                                ),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Remover efeito',
                                onPressed: () =>
                                    cubit.removerEfeitoTemporario(efeito.id),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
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
}

void _mostrarFormularioEfeitoTemporario(
  BuildContext context, {
  required FichaCubit cubit,
  EfeitoTemporarioFicha? existente,
}) {
  final nomeCtrl = TextEditingController(text: existente?.nome ?? '');
  final descCtrl = TextEditingController(text: existente?.descricao ?? '');
  var tipo = existente?.tipo ?? TipoEfeitoTemporario.buff;
  var modDef = existente?.modDefesa ?? 0;
  var modAtk = existente?.modAtaque ?? 0;
  var modDano = existente?.modDano ?? 0;
  var modPer = existente?.modPericias ?? 0;
  var modRd = existente?.modRd ?? 0;
  var modDesl = existente?.modDeslocamento ?? 0;
  String? erroNome;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setSheetState) {
        final tt = Theme.of(ctx2).textTheme;
        final scheme = Theme.of(ctx2).colorScheme;

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx2).viewInsets.bottom),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(T20Space.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existente == null ? 'Novo efeito da mesa' : 'Editar efeito',
                    style: tt.headlineSmall,
                  ),
                  const SizedBox(height: T20Space.md),
                  TextField(
                    controller: nomeCtrl,
                    decoration: InputDecoration(
                      labelText: 'Nome do efeito',
                      hintText: 'Ex.: Bênção, Cobertura, Inspiração',
                      errorText: erroNome,
                    ),
                    onChanged: (_) {
                      if (erroNome != null) {
                        setSheetState(() => erroNome = null);
                      }
                    },
                  ),
                  const SizedBox(height: T20Space.md),
                  SegmentedButton<TipoEfeitoTemporario>(
                    segments: const [
                      ButtonSegment(
                        value: TipoEfeitoTemporario.buff,
                        label: Text('Buff'),
                      ),
                      ButtonSegment(
                        value: TipoEfeitoTemporario.debuff,
                        label: Text('Debuff'),
                      ),
                      ButtonSegment(
                        value: TipoEfeitoTemporario.nota,
                        label: Text('Nota'),
                      ),
                    ],
                    selected: {tipo},
                    onSelectionChanged: (sel) =>
                        setSheetState(() => tipo = sel.first),
                  ),
                  const SizedBox(height: T20Space.md),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Descrição ou lembrete (opcional)',
                      hintText: 'Ex.: Dura até o fim da cena',
                    ),
                  ),
                  if (tipo != TipoEfeitoTemporario.nota) ...[
                    const SizedBox(height: T20Space.md),
                    Text('Modificadores na ficha', style: tt.titleSmall),
                    const SizedBox(height: T20Space.xs),
                    _StepperEfeito(
                      rotulo: 'Defesa',
                      valor: modDef,
                      onChanged: (v) => setSheetState(() => modDef = v),
                    ),
                    _StepperEfeito(
                      rotulo: 'Ataque',
                      valor: modAtk,
                      onChanged: (v) => setSheetState(() => modAtk = v),
                    ),
                    _StepperEfeito(
                      rotulo: 'Dano',
                      valor: modDano,
                      onChanged: (v) => setSheetState(() => modDano = v),
                    ),
                    _StepperEfeito(
                      rotulo: 'Perícias',
                      valor: modPer,
                      onChanged: (v) => setSheetState(() => modPer = v),
                    ),
                    _StepperEfeito(
                      rotulo: 'RD',
                      valor: modRd,
                      onChanged: (v) => setSheetState(() => modRd = v),
                    ),
                    _StepperEfeito(
                      rotulo: 'Deslocamento (m)',
                      valor: modDesl,
                      onChanged: (v) => setSheetState(() => modDesl = v),
                    ),
                  ] else ...[
                    const SizedBox(height: T20Space.sm),
                    Text(
                      'Notas aparecem como lembrete na faixa superior sem alterar valores numéricos.',
                      style: tt.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: T20Space.lg),
                  FilledButton.icon(
                    onPressed: () {
                      final nome = nomeCtrl.text.trim();
                      if (nome.isEmpty) {
                        setSheetState(
                          () => erroNome = 'Informe o nome do efeito.',
                        );
                        return;
                      }
                      final ehNota = tipo == TipoEfeitoTemporario.nota;
                      final novo = EfeitoTemporarioFicha(
                        id: existente?.id ??
                            'ef_${DateTime.now().microsecondsSinceEpoch}',
                        nome: nome,
                        descricao: descCtrl.text.trim(),
                        tipo: tipo,
                        ativo: existente?.ativo ?? true,
                        modDefesa: ehNota ? 0 : modDef,
                        modAtaque: ehNota ? 0 : modAtk,
                        modDano: ehNota ? 0 : modDano,
                        modPericias: ehNota ? 0 : modPer,
                        modRd: ehNota ? 0 : modRd,
                        modDeslocamento: ehNota ? 0 : modDesl,
                      );
                      Navigator.of(ctx).pop();
                      if (existente == null) {
                        cubit.adicionarEfeitoTemporario(novo);
                      } else {
                        cubit.atualizarEfeitoTemporario(novo);
                      }
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Salvar efeito'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _StepperEfeito extends StatelessWidget {
  const _StepperEfeito({
    required this.rotulo,
    required this.valor,
    required this.onChanged,
  });

  final String rotulo;
  final int valor;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(rotulo, style: tt.bodyMedium),
        Row(
          children: [
            IconButton(
              tooltip: 'Diminuir $rotulo',
              onPressed: () => onChanged(valor - 1),
              icon: const Icon(Icons.remove_circle_outline),
            ),
            SizedBox(
              width: 36,
              child: Text(
                valor > 0 ? '+$valor' : '$valor',
                style: tt.titleSmall,
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: 'Aumentar $rotulo',
              onPressed: () => onChanged(valor + 1),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
      ],
    );
  }
}
