import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/rules/aprendizado_magia_service.dart';
import '../../../core/rules/condition_engine.dart';
import '../../../core/rules/models/calculo_models.dart';
import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_theme.dart';
import '../../../design/theme/t20_tokens.dart';
import '../ficha_cubit.dart';

/// Seção completa do Grimório na aba Magia e Itens (T20Contexto.magia).
class SecaoGrimorio extends StatefulWidget {
  const SecaoGrimorio({
    super.key,
    required this.state,
    required this.calc,
    required this.cubit,
  });

  final FichaState state;
  final FichaCalculada calc;
  final FichaCubit cubit;

  @override
  State<SecaoGrimorio> createState() => _SecaoGrimorioState();
}

class _SecaoGrimorioState extends State<SecaoGrimorio> {
  String _busca = '';
  int? _circuloFiltro;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final concedidas = state.ficha.magiasConcedidasIds;
    final magias = state.magiasConhecidas;
    final mostrarFiltros = magias.length >= 4;
    final buscaNorm = ConditionEngine.normalizarBusca(_busca);

    final filtradas = magias.where((m) {
      if (mostrarFiltros && _circuloFiltro != null && m.circleNumber != _circuloFiltro) {
        return false;
      }
      if (mostrarFiltros && buscaNorm.isNotEmpty) {
        final nomeNorm = ConditionEngine.normalizarBusca(m.name);
        final escolaNorm = ConditionEngine.normalizarBusca(m.escolaFormatada);
        if (!nomeNorm.contains(buscaNorm) && !escolaNorm.contains(buscaNorm)) {
          return false;
        }
      }
      return true;
    }).toList();

    final cdPrincipal = state.cdMagias.values.firstOrNull?.total;

    return T20Tema(
      contexto: T20Contexto.magia,
      child: Builder(
        builder: (magiaCtx) {
          final mTt = Theme.of(magiaCtx).textTheme;
          final mTokens = magiaCtx.t20;

          return T20SurfaceCard(
            enfase: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Grimório (${magias.length})', style: mTt.titleLarge),
                    OutlinedButton.icon(
                      onPressed: () =>
                          _mostrarCatalogoMagias(magiaCtx, widget.cubit),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Adicionar'),
                    ),
                  ],
                ),
                const SizedBox(height: T20Space.sm),
                Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    for (final cd in state.cdMagias.entries)
                      ActionChip(
                        avatar: const Icon(Icons.info_outline, size: 16),
                        label: Text('CD ${cd.value.total} (${cd.key})'),
                        onPressed: () => _mostrarBreakdownCd(
                          magiaCtx,
                          rotuloAtrib: cd.key,
                          cd: cd.value,
                          cubit: widget.cubit,
                          manualInicial: state.ficha.bonusManualCdMagia,
                        ),
                      ),
                    if (state.cdMagias.isEmpty)
                      ActionChip(
                        avatar: const Icon(Icons.info_outline, size: 16),
                        label: const Text('Ajustar CD'),
                        onPressed: () => _mostrarBreakdownCd(
                          magiaCtx,
                          rotuloAtrib: 'Geral',
                          cd: ValorCalculado(
                            total: 10 +
                                (state.ficha.nivelTotal ~/ 2) +
                                state.ficha.bonusManualCdMagia,
                            parcelas: [
                              const ParcelaCalculo(rotulo: 'Base', valor: 10),
                              ParcelaCalculo(
                                rotulo: '½ Nível',
                                valor: state.ficha.nivelTotal ~/ 2,
                              ),
                              if (state.ficha.bonusManualCdMagia != 0)
                                ParcelaCalculo(
                                  rotulo: 'Manual',
                                  valor: state.ficha.bonusManualCdMagia,
                                ),
                            ],
                          ),
                          cubit: widget.cubit,
                          manualInicial: state.ficha.bonusManualCdMagia,
                        ),
                      ),
                    T20Badge(
                      texto: 'Limite ${state.limitePmMagia} PM',
                      tom: T20BadgeTom.neutro,
                    ),
                  ],
                ),
                if (mostrarFiltros) ...[
                  const SizedBox(height: T20Space.md),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar magia no grimório...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setState(() => _busca = v),
                  ),
                  const SizedBox(height: T20Space.xs),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Todos'),
                          selected: _circuloFiltro == null,
                          onSelected: (_) =>
                              setState(() => _circuloFiltro = null),
                        ),
                        const SizedBox(width: T20Space.xs),
                        for (final c in const [1, 2, 3, 4, 5]) ...[
                          ChoiceChip(
                            label: Text('$cº'),
                            selected: _circuloFiltro == c,
                            onSelected: (_) =>
                                setState(() => _circuloFiltro = c),
                          ),
                          const SizedBox(width: T20Space.xs),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: T20Space.sm),
                if (filtradas.isEmpty)
                  Text(
                    magias.isEmpty
                        ? 'Nenhuma magia conhecida. Toque em Adicionar para montar seu grimório.'
                        : 'Nenhuma magia encontrada para esse filtro.',
                    style: mTt.bodySmall?.copyWith(color: mTokens.textoSuave),
                  )
                else
                  for (final magia in filtradas)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: () => mostrarSheetLancamentoMagia(
                        magiaCtx,
                        magia: magia,
                        cubit: widget.cubit,
                        concedida: concedidas.contains(magia.id),
                        cdPrincipal: cdPrincipal,
                      ),
                      title: Text(magia.name, style: mTt.titleSmall),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              '${magia.circle}º círculo',
                              magia.escolaFormatada,
                              magia.execucaoFormatada,
                              magia.alcanceFormatado,
                              if (magia.resistenceSkill != null &&
                                  magia.resistenceSkill!.isNotEmpty)
                                '${magia.resistenceSkill}${cdPrincipal != null ? ' (CD $cdPrincipal)' : ''}',
                            ].join(' • '),
                            style: mTt.bodySmall,
                          ),
                          if (magia.description.isNotEmpty)
                            Text(
                              magia.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: mTt.bodySmall?.copyWith(
                                color: mTokens.textoSuave,
                              ),
                            ),
                        ],
                      ),
                      trailing: concedidas.contains(magia.id)
                          ? const T20Badge(
                              texto: 'Concedida',
                              tom: T20BadgeTom.sucesso,
                            )
                          : const Icon(Icons.chevron_right),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

void _mostrarBreakdownCd(
  BuildContext context, {
  required String rotuloAtrib,
  required ValorCalculado cd,
  required FichaCubit cubit,
  required int manualInicial,
}) {
  var manual = manualInicial;
  final baseSemManual = cd.total - manualInicial;

  showModalBottomSheet<void>(
    context: context,
    builder: (sheetCtx) => T20Tema(
      contexto: T20Contexto.magia,
      child: StatefulBuilder(
        builder: (ctx, setSheetState) {
          final tt = Theme.of(ctx).textTheme;
          final tokens = ctx.t20;
          final totalAtual = baseSemManual + manual;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(T20Space.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'CD de Magias ($rotuloAtrib)',
                          style: tt.headlineSmall,
                        ),
                      ),
                      Text(
                        '$totalAtual',
                        style: tt.displaySmall?.copyWith(color: tokens.magia),
                      ),
                    ],
                  ),
                  const SizedBox(height: T20Space.md),
                  const Divider(),
                  for (final p in cd.parcelas)
                    if (p.rotulo != 'Manual')
                      Padding(
                        padding:
                            const EdgeInsets.symmetric(vertical: T20Space.xs),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(p.rotulo, style: tt.bodyMedium),
                            Text(p.valorFormatado, style: tt.titleSmall),
                          ],
                        ),
                      ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Ajuste manual de CD', style: tt.titleSmall),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Diminuir ajuste manual de CD',
                            onPressed: () {
                              setSheetState(() => manual -= 1);
                              cubit.ajustarBonusManualCdMagia(manual);
                            },
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          SizedBox(
                            width: 36,
                            child: Text(
                              manual >= 0 ? '+$manual' : '$manual',
                              style: tt.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Aumentar ajuste manual de CD',
                            onPressed: () {
                              setSheetState(() => manual += 1);
                              cubit.ajustarBonusManualCdMagia(manual);
                            },
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// Bottom sheet completo de lançamento de magia com aprimoramentos interativos e Truque.
void mostrarSheetLancamentoMagia(
  BuildContext context, {
  required MagiaEntry magia,
  required FichaCubit cubit,
  required bool concedida,
  int? cdPrincipal,
}) {
  final aprimoramentosQtd = <int, int>{};

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetCtx) => T20Tema(
      contexto: T20Contexto.magia,
      child: BlocProvider.value(
        value: cubit,
        child: BlocBuilder<FichaCubit, FichaState>(
          builder: (magiaCtx, liveState) {
            final tokens = magiaCtx.t20;
            final cs = Theme.of(magiaCtx).colorScheme;
            final tt = Theme.of(magiaCtx).textTheme;
            final extraCond =
                liveState.calculada?.bonusCustoPmCondicoes ?? 0;
            final reducaoEsot = AprendizadoMagiaService.reducaoCustoEsotericos(
              liveState.ficha,
              magia,
            );
            final pmDisponivel = liveState.pmAtual + liveState.pmTemporario;

            return StatefulBuilder(
              builder: (_, setSheetState) {
                final calculo = AprendizadoMagiaService.calcularCustoLancamento(
                  magia: magia,
                  aprimoramentosQtd: aprimoramentosQtd,
                  limitePmConjurador: liveState.limitePmMagia,
                  custoExtraCondicao: extraCond,
                  reducaoCustoPm: reducaoEsot,
                );
                final podeLancar = !liveState.punicaoDivinaAtiva &&
                    pmDisponivel >= calculo.custoFinal;

                return DraggableScrollableSheet(
                  expand: false,
                  initialChildSize: 0.78,
                  maxChildSize: 0.94,
                  builder: (_, controller) => SafeArea(
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView(
                            controller: controller,
                            padding: const EdgeInsets.all(T20Space.lg),
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      magia.name,
                                      style: tt.headlineMedium?.copyWith(
                                        color: cs.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (!concedida &&
                                      liveState.ficha.magiasConhecidasIds
                                          .contains(magia.id))
                                    IconButton(
                                      tooltip: 'Remover do grimório',
                                      onPressed: () async {
                                        final confirmar =
                                            await showDialog<bool>(
                                          context: magiaCtx,
                                          builder: (dlgCtx) => AlertDialog(
                                            title: const Text(
                                              'Remover magia?',
                                            ),
                                            content: Text(
                                              'Deseja remover "${magia.name}" do grimório?',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.of(dlgCtx)
                                                        .pop(false),
                                                child: const Text('Cancelar'),
                                              ),
                                              FilledButton(
                                                onPressed: () =>
                                                    Navigator.of(dlgCtx)
                                                        .pop(true),
                                                child: const Text('Remover'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirmar == true) {
                                          if (sheetCtx.mounted) {
                                            Navigator.of(sheetCtx).pop();
                                          }
                                          await cubit.removerMagia(magia.id);
                                        }
                                      },
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                ],
                              ),
                              const SizedBox(height: T20Space.sm),
                              Wrap(
                                spacing: T20Space.xs,
                                runSpacing: T20Space.xs,
                                children: [
                                  T20Badge(
                                    texto: '${magia.circle}º círculo',
                                    tom: T20BadgeTom.magia,
                                  ),
                                  T20Badge(
                                    texto: magia.escolaFormatada,
                                    tom: T20BadgeTom.destaque,
                                  ),
                                  T20Badge(texto: magia.tipoFormatado),
                                  if (concedida)
                                    const T20Badge(
                                      texto: 'Concedida',
                                      tom: T20BadgeTom.sucesso,
                                    ),
                                ],
                              ),
                              const SizedBox(height: T20Space.md),
                              Text(
                                'Execução: ${magia.execucaoFormatada} • Alcance: ${magia.alcanceFormatado} • Duração: ${magia.duracaoFormatada}',
                                style: tt.bodySmall?.copyWith(
                                  color: tokens.textoSuave,
                                ),
                              ),
                              if (magia.resistenceEffect != null &&
                                  magia.resistenceEffect!.isNotEmpty) ...[
                                const SizedBox(height: T20Space.xs),
                                Text(
                                  'Resistência: ${magia.resistenceSkill ?? ''}${cdPrincipal != null ? ' (CD $cdPrincipal)' : ''} (${magia.resistenceEffect})',
                                  style: tt.bodySmall?.copyWith(
                                    color: tokens.magia,
                                  ),
                                ),
                              ],
                              const SizedBox(height: T20Space.md),
                              Text(
                                magia.description,
                                style: tt.bodyMedium?.copyWith(
                                  color: cs.onSurface,
                                ),
                              ),
                              if (magia.enhancements.isNotEmpty) ...[
                                const SizedBox(height: T20Space.lg),
                                Text(
                                  'Aprimoramentos',
                                  style: tt.titleSmall?.copyWith(
                                    color: tokens.magia,
                                  ),
                                ),
                                const SizedBox(height: T20Space.xs),
                                for (var i = 0;
                                    i < magia.enhancements.length;
                                    i++)
                                  _buildItemAprimoramento(
                                    magiaCtx,
                                    idx: i,
                                    enh: magia.enhancements[i],
                                    qtd: aprimoramentosQtd[i] ?? 0,
                                    onAtualizar: (novaQtd) {
                                      setSheetState(() {
                                        final ehTruque =
                                            AprendizadoMagiaService
                                                .aprimoramentoEhTruque(
                                          magia.enhancements[i],
                                        );
                                        if (novaQtd <= 0) {
                                          aprimoramentosQtd.remove(i);
                                        } else if (ehTruque) {
                                          aprimoramentosQtd
                                            ..clear()
                                            ..[i] = 1;
                                        } else {
                                          aprimoramentosQtd.removeWhere(
                                            (k, _) => AprendizadoMagiaService
                                                .aprimoramentoEhTruque(
                                              magia.enhancements[k],
                                            ),
                                          );
                                          aprimoramentosQtd[i] = novaQtd;
                                        }
                                      });
                                    },
                                  ),
                              ],
                            ],
                          ),
                        ),
                        Container(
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
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                spacing: T20Space.xs,
                                runSpacing: T20Space.xs,
                                children: [
                                  T20Badge(
                                    texto: calculo.ehTruque
                                        ? 'Truque: ${calculo.custoFinal} PM'
                                        : 'Custo: ${calculo.custoFinal} PM (base ${calculo.custoBase}${calculo.custoAprimoramentos > 0 ? ' +${calculo.custoAprimoramentos}' : ''})',
                                    tom: T20BadgeTom.magia,
                                  ),
                                  if (!calculo.ehTruque &&
                                      calculo.reducaoCustoPm > 0)
                                    T20Badge(
                                      texto:
                                          'Redução -${calculo.reducaoCustoPm} PM',
                                      tom: T20BadgeTom.sucesso,
                                    ),
                                  if (calculo.custoExtraCondicao > 0)
                                    T20Badge(
                                      texto:
                                          'Alquebrado +${calculo.custoExtraCondicao} PM',
                                      tom: T20BadgeTom.aviso,
                                    ),
                                  if (calculo.excedeLimitePm)
                                    T20Badge(
                                      texto:
                                          'Excede limite (${calculo.limitePm} PM)',
                                      tom: T20BadgeTom.erro,
                                    ),
                                ],
                              ),
                              const SizedBox(height: T20Space.sm),
                              FilledButton.icon(
                                onPressed: podeLancar
                                    ? () {
                                        Navigator.of(sheetCtx).pop();
                                        cubit.lancarMagia(
                                          magia,
                                          calculo.custoFinal,
                                        );
                                      }
                                    : null,
                                icon: const Icon(Icons.auto_fix_high),
                                label: Text(
                                  liveState.punicaoDivinaAtiva
                                      ? 'Bloqueado (Punição Divina)'
                                      : pmDisponivel < calculo.custoFinal
                                          ? 'PM insuficiente ($pmDisponivel/${calculo.custoFinal})'
                                          : calculo.ehTruque
                                              ? (calculo.custoFinal > 0
                                                  ? 'Lançar Truque (-${calculo.custoFinal} PM)'
                                                  : 'Lançar Truque (0 PM)')
                                              : 'Lançar (-${calculo.custoFinal} PM)',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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

Widget _buildItemAprimoramento(
  BuildContext context, {
  required int idx,
  required Map<String, dynamic> enh,
  required int qtd,
  required ValueChanged<int> onAtualizar,
}) {
  final tt = Theme.of(context).textTheme;
  final ehTruque = AprendizadoMagiaService.aprimoramentoEhTruque(enh);
  final ehRepetivel = AprendizadoMagiaService.aprimoramentoEhRepetivel(enh);
  final texto = MagiaEntry.formatarAprimoramento(enh);

  if (ehRepetivel) {
    return Padding(
      padding: const EdgeInsets.only(bottom: T20Space.xs),
      child: T20SurfaceCard(
        padding: const EdgeInsets.symmetric(
          horizontal: T20Space.sm,
          vertical: T20Space.xs,
        ),
        enfase: qtd > 0,
        child: Row(
          children: [
            Expanded(child: Text(texto, style: tt.bodySmall)),
            IconButton(
              tooltip: 'Diminuir aprimoramento',
              onPressed: qtd > 0 ? () => onAtualizar(qtd - 1) : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text('${qtd}x', style: tt.titleSmall),
            IconButton(
              tooltip: 'Repetir aprimoramento',
              onPressed: () => onAtualizar(qtd + 1),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
      ),
    );
  }

  return Padding(
    padding: const EdgeInsets.only(bottom: T20Space.xs),
    child: T20SurfaceCard(
      padding: EdgeInsets.zero,
      enfase: qtd > 0,
      child: CheckboxListTile(
        dense: true,
        controlAffinity: ListTileControlAffinity.trailing,
        value: qtd > 0,
        title: Text(
          texto,
          style: tt.bodySmall?.copyWith(
            color: ehTruque ? context.t20.sucesso : null,
          ),
        ),
        onChanged: (v) => onAtualizar(v == true ? 1 : 0),
      ),
    ),
  );
}

void _mostrarCatalogoMagias(BuildContext context, FichaCubit cubit) {
  var busca = '';
  int? circuloFiltro;
  String? tipoFiltro;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetCtx) => T20Tema(
      contexto: T20Contexto.magia,
      child: BlocProvider.value(
        value: cubit,
        child: StatefulBuilder(
          builder: (ctx, setSheetState) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.85,
            maxChildSize: 0.94,
            builder: (_, scrollCtrl) => BlocBuilder<FichaCubit, FichaState>(
              builder: (ctx2, liveState) {
                final tt = Theme.of(ctx2).textTheme;
                final tokens = ctx2.t20;
                final conhecidas = liveState.ficha.magiasConhecidasIds.toSet();
                final buscaNorm = ConditionEngine.normalizarBusca(busca);

                final filtradas = liveState.todasMagiasCatalogo.where((m) {
                  if (circuloFiltro != null && m.circleNumber != circuloFiltro) {
                    return false;
                  }
                  if (tipoFiltro != null &&
                      m.type.toLowerCase() != tipoFiltro) {
                    return false;
                  }
                  if (buscaNorm.isNotEmpty) {
                    final nome = ConditionEngine.normalizarBusca(m.name);
                    final escola =
                        ConditionEngine.normalizarBusca(m.escolaFormatada);
                    if (!nome.contains(buscaNorm) &&
                        !escola.contains(buscaNorm)) {
                      return false;
                    }
                  }
                  return true;
                }).toList();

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
                            Text(
                              'Adicionar magia',
                              style: tt.headlineSmall,
                            ),
                            IconButton(
                              tooltip: 'Fechar catálogo',
                              onPressed: () => Navigator.of(sheetCtx).pop(),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: T20Space.lg,
                        ),
                        child: TextField(
                          decoration: const InputDecoration(
                            hintText: 'Buscar por nome ou escola...',
                            prefixIcon: Icon(Icons.search),
                          ),
                          onChanged: (v) => setSheetState(() => busca = v),
                        ),
                      ),
                      const SizedBox(height: T20Space.xs),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: T20Space.lg,
                        ),
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: const Text('Todos'),
                              selected: circuloFiltro == null,
                              onSelected: (_) =>
                                  setSheetState(() => circuloFiltro = null),
                            ),
                            const SizedBox(width: T20Space.xs),
                            for (final c in const [1, 2, 3, 4, 5]) ...[
                              ChoiceChip(
                                label: Text('$cº'),
                                selected: circuloFiltro == c,
                                onSelected: (_) =>
                                    setSheetState(() => circuloFiltro = c),
                              ),
                              const SizedBox(width: T20Space.xs),
                            ],
                            const SizedBox(width: T20Space.sm),
                            for (final t in const [
                              (null, 'Todas'),
                              ('arcana', 'Arcana'),
                              ('divina', 'Divina'),
                              ('universal', 'Universal'),
                            ]) ...[
                              ChoiceChip(
                                label: Text(t.$2),
                                selected: tipoFiltro == t.$1,
                                onSelected: (_) =>
                                    setSheetState(() => tipoFiltro = t.$1),
                              ),
                              const SizedBox(width: T20Space.xs),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: T20Space.xs),
                      Expanded(
                        child: ListView.separated(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(T20Space.lg),
                          itemCount: filtradas.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: T20Space.xs),
                          itemBuilder: (_, i) {
                            final magia = filtradas[i];
                            final jaTem = conhecidas.contains(magia.id);
                            final aviso =
                                cubit.avisoCompatibilidadeMagia(magia);
                            return T20SurfaceCard(
                              enfase: jaTem,
                              onTap: jaTem
                                  ? null
                                  : () => cubit.adicionarMagia(magia.id),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(magia.name, style: tt.titleSmall),
                                        Text(
                                          '${magia.circle}º • ${magia.tipoFormatado} • ${magia.escolaFormatada}',
                                          style: tt.bodySmall?.copyWith(
                                            color: tokens.textoSuave,
                                          ),
                                        ),
                                        if (aviso != null && !jaTem)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 2,
                                            ),
                                            child: Text(
                                              aviso,
                                              style: tt.labelSmall?.copyWith(
                                                color: tokens.aviso,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (jaTem)
                                    const T20Badge(
                                      texto: 'No grimório',
                                      tom: T20BadgeTom.sucesso,
                                    )
                                  else
                                    IconButton(
                                      tooltip: 'Adicionar ${magia.name}',
                                      onPressed: () =>
                                          cubit.adicionarMagia(magia.id),
                                      icon: const Icon(
                                        Icons.add_circle_outline,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
