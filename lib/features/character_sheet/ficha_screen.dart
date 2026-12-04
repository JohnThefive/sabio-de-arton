import 'dart:io';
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
  bool _somenteTreinadas = false;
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

  void _abrirModalRecursoVital(
    BuildContext context, {
    required String titulo,
    required int atual,
    required ValorCalculado valorMax,
    required Future<void> Function(int delta) onAplicarDelta,
  }) {
    final tt = Theme.of(context).textTheme;
    final ctrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SafeArea(
          child: SingleChildScrollView(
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
                      '$atual / ${valorMax.total}',
                      style: tt.titleLarge?.copyWith(color: ctx.t20.destaque),
                    ),
                  ],
                ),
                const SizedBox(height: T20Space.md),
                Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    for (final d in const [-10, -5, -1, 1, 5, 10])
                      ActionChip(
                        label: Text(d > 0 ? '+$d' : '$d'),
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          onAplicarDelta(d);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: T20Space.md),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ctrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Valor (ex.: -12 ou +8)',
                        ),
                      ),
                    ),
                    const SizedBox(width: T20Space.sm),
                    FilledButton(
                      onPressed: () {
                        final v = int.tryParse(ctrl.text.trim());
                        Navigator.of(ctx).pop();
                        if (v != null && v != 0) onAplicarDelta(v);
                      },
                      child: const Text('Aplicar'),
                    ),
                  ],
                ),
                const SizedBox(height: T20Space.md),
                const Divider(),
                for (final p in valorMax.parcelas)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(p.rotulo, style: tt.bodySmall),
                        Text(p.valorFormatado, style: tt.labelLarge),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _rolarPericia(
    BuildContext context,
    PericiaCalculada pericia,
    FichaCubit cubit,
    int bonusManualAtual,
  ) {
    final d20 = _random.nextInt(20) + 1;
    final total = d20 + pericia.total;
    final tt = Theme.of(context).textTheme;
    var manual = bonusManualAtual;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setSheetState) => SafeArea(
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
                          Text(
                            '1d20 ($d20) ${pericia.totalFormatado}',
                            style: tt.titleMedium,
                          ),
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
                        style: tt.displaySmall?.copyWith(color: ctx2.t20.destaque),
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
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Ajuste manual', style: tt.titleSmall),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Diminuir ajuste manual',
                          onPressed: () {
                            setSheetState(() => manual -= 1);
                            cubit.ajustarBonusManualPericia(
                              pericia.pericia.id,
                              manual,
                            );
                          },
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          manual >= 0 ? '+$manual' : '$manual',
                          style: tt.titleMedium,
                        ),
                        IconButton(
                          tooltip: 'Aumentar ajuste manual',
                          onPressed: () {
                            setSheetState(() => manual += 1);
                            cubit.ajustarBonusManualPericia(
                              pericia.pericia.id,
                              manual,
                            );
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
        ),
      ),
    );
  }

  void _rolarAtaque(BuildContext context, AtaqueCalculado ataque) {
    final d20 = _random.nextInt(20) + 1;
    final totalAtk = d20 + ataque.bonusAtaque.total;
    final danoRolado = _rolarExpressaoDano(
      ataque.danoBase,
      ataque.bonusDano.total,
    );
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
              Text('Ataque com ${ataque.nome}', style: tt.headlineSmall),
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
                        Text(
                          'Ataque: 1d20 ($d20) ${ataque.bonusAtaque.totalFormatado}',
                          style: tt.titleMedium,
                        ),
                        const SizedBox(height: T20Space.xs),
                        Text(
                          'Dano: ${ataque.danoFormatado} (${ataque.critico})',
                          style: tt.bodyMedium,
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$totalAtk',
                          style: tt.displaySmall?.copyWith(
                            color: ctx.t20.destaque,
                          ),
                        ),
                        Text(
                          '$danoRolado dano',
                          style: tt.titleSmall?.copyWith(
                            color: ctx.t20.vitalPv,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: T20Space.md),
              Text('Composição do ataque', style: tt.titleSmall),
              for (final p in ataque.bonusAtaque.parcelas)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(p.rotulo, style: tt.bodySmall),
                      Text(p.valorFormatado, style: tt.labelLarge),
                    ],
                  ),
                ),
              if (ataque.bonusDano.parcelas.isNotEmpty) ...[
                const SizedBox(height: T20Space.sm),
                Text('Composição do dano', style: tt.titleSmall),
                for (final p in ataque.bonusDano.parcelas)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(p.rotulo, style: tt.bodySmall),
                        Text(p.valorFormatado, style: tt.labelLarge),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  int _rolarExpressaoDano(String expr, int bonus) {
    final match = RegExp(r'^(\d+)d(\d+)$').firstMatch(expr.trim().toLowerCase());
    if (match == null) return max(1, bonus);
    final qtd = int.parse(match.group(1)!);
    final faces = int.parse(match.group(2)!);
    var soma = bonus;
    for (var i = 0; i < qtd; i++) {
      soma += _random.nextInt(faces) + 1;
    }
    return max(1, soma);
  }

  void _mostrarDetalhePoder(
    BuildContext context,
    PoderAvaliado item,
    FichaCubit cubit,
  ) {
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
                  runSpacing: T20Space.xs,
                  children: [
                    _badgeCamada(item),
                    if (item.pmManualCost != null)
                      T20Badge(
                        texto: '${item.pmManualCost} PM',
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
                            ? ctx.t20.aviso
                            : ctx.t20.sucesso,
                      ),
                      const SizedBox(width: T20Space.sm),
                      Expanded(
                        child: Text(
                          _explicacaoHook(item),
                          style: tt.bodySmall?.copyWith(
                            color: ctx.t20.textoSuave,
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
                      label: Text('Ativar (-${item.pmManualCost} PM)'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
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

  void _abrirDetalheMagia(
    BuildContext context,
    MagiaEntry magia,
    FichaCubit cubit,
    bool concedida,
    int pmAtual,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => T20Tema(
        contexto: T20Contexto.magia,
        child: Builder(
          builder: (magiaCtx) {
            final tokens = magiaCtx.t20;
            final cs = Theme.of(magiaCtx).colorScheme;
            final tt = Theme.of(magiaCtx).textTheme;
            var custoPm = max(1, (magia.circleNumber * 2) - 1);

            return StatefulBuilder(
              builder: (_, setSheetState) => DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.72,
                maxChildSize: 0.92,
                builder: (_, controller) => SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          controller: controller,
                          padding: const EdgeInsets.all(T20Space.lg),
                          children: [
                            Text(
                              magia.name,
                              style: tt.headlineMedium?.copyWith(
                                color: cs.onSurface,
                              ),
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
                                    texto: 'Concedida (CAR)',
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
                                'Resistência: ${magia.resistenceSkill ?? ''} (${magia.resistenceEffect})',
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
                              ...magia.enhancements.map(
                                (enh) => Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: T20Space.xs,
                                  ),
                                  child: Text(
                                    MagiaEntry.formatarAprimoramento(enh),
                                    style: tt.bodySmall?.copyWith(
                                      color: cs.onSurface,
                                    ),
                                  ),
                                ),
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
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'Reduzir PM',
                              onPressed: custoPm > 1
                                  ? () => setSheetState(() => custoPm--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text('$custoPm PM', style: tt.titleMedium),
                            IconButton(
                              tooltip: 'Aumentar PM (aprimoramento)',
                              onPressed: () => setSheetState(() => custoPm++),
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                            const SizedBox(width: T20Space.sm),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: pmAtual >= custoPm
                                    ? () {
                                        Navigator.of(sheetCtx).pop();
                                        cubit.gastarPmManual(
                                          magia.name,
                                          custoPm,
                                        );
                                      }
                                    : null,
                                icon: const Icon(Icons.auto_fix_high),
                                label: Text(
                                  pmAtual >= custoPm
                                      ? 'Lançar (-$custoPm PM)'
                                      : 'PM insuficiente ($pmAtual/$custoPm)',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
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

  void _abrirAjustesManuais(BuildContext context, FichaState state) {
    final cubit = context.read<FichaCubit>();
    var def = state.ficha.bonusManualDefesa;
    var pv = state.ficha.bonusManualPv;
    var pm = state.ficha.bonusManualPm;
    final tt = Theme.of(context).textTheme;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(T20Space.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Ajustes manuais da mesa', style: tt.headlineSmall),
                const SizedBox(height: T20Space.xs),
                Text(
                  'Use para buffs temporários ou poderes manuais não calculados automaticamente.',
                  style: tt.bodySmall?.copyWith(color: ctx2.t20.textoSuave),
                ),
                const SizedBox(height: T20Space.md),
                _StepperLinha(
                  rotulo: 'Defesa manual',
                  valor: def,
                  onChanged: (v) {
                    setSheetState(() => def = v);
                    cubit.ajustarBonusManuais(defesa: v);
                  },
                ),
                _StepperLinha(
                  rotulo: 'PV máximo manual',
                  valor: pv,
                  onChanged: (v) {
                    setSheetState(() => pv = v);
                    cubit.ajustarBonusManuais(pv: v);
                  },
                ),
                _StepperLinha(
                  rotulo: 'PM máximo manual',
                  valor: pm,
                  onChanged: (v) {
                    setSheetState(() => pm = v);
                    cubit.ajustarBonusManuais(pm: v);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _abrirBiografiaEAnotacoes(BuildContext context, FichaState state) {
    final cubit = context.read<FichaCubit>();
    final f = state.ficha;
    final notesCtrl = TextEditingController(text: f.anotacoes);
    final xpCtrl = TextEditingController(text: '${f.experienciaAtual}');
    final tt = Theme.of(context).textTheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(T20Space.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Identidade & Anotações', style: tt.headlineSmall),
                const SizedBox(height: T20Space.md),
                Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    if (f.alinhamento.isNotEmpty)
                      T20Badge(texto: f.alinhamento),
                    if (f.idade.isNotEmpty)
                      T20Badge(texto: 'Idade: ${f.idade}'),
                    if (f.peso.isNotEmpty) T20Badge(texto: 'Peso: ${f.peso}'),
                    if (f.altura.isNotEmpty)
                      T20Badge(texto: 'Altura: ${f.altura}'),
                  ],
                ),
                if (f.descricaoAparencia.isNotEmpty) ...[
                  const SizedBox(height: T20Space.md),
                  Text('Aparência e personalidade', style: tt.titleSmall),
                  const SizedBox(height: T20Space.xs),
                  Text(f.descricaoAparencia, style: tt.bodyMedium),
                ],
                const SizedBox(height: T20Space.md),
                TextField(
                  controller: xpCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Experiência (XP)',
                    prefixIcon: Icon(Icons.stars_outlined),
                  ),
                ),
                const SizedBox(height: T20Space.md),
                TextField(
                  controller: notesCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Anotações de mesa',
                    hintText: 'Itens emprestados, pistas, contatos...',
                  ),
                ),
                const SizedBox(height: T20Space.md),
                FilledButton(
                  onPressed: () async {
                    final xp = int.tryParse(xpCtrl.text.trim()) ??
                        f.experienciaAtual;
                    await cubit.definirExperiencia(xp);
                    await cubit.definirAnotacoes(notesCtrl.text);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text('Salvar alterações'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _editarTibares(BuildContext context, FichaState state) {
    final cubit = context.read<FichaCubit>();
    final ctrl = TextEditingController(text: '${state.ficha.tibares}');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar Tibares (T\$)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Saldo em T\$'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text.trim()) ?? state.ficha.tibares;
              cubit.definirTibares(val);
              Navigator.of(ctx).pop();
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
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
                tooltip: 'Ajustes manuais (PV, PM, Defesa)',
                onPressed: calc == null
                    ? null
                    : () => _abrirAjustesManuais(context, state),
                icon: const Icon(Icons.tune),
              ),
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
                        onTapPv: () => _abrirModalRecursoVital(
                          context,
                          titulo: 'Pontos de Vida (PV)',
                          atual: state.pvAtual,
                          valorMax: calc.pvMax,
                          onAplicarDelta: cubit.ajustarPv,
                        ),
                        onTapPm: () => _abrirModalRecursoVital(
                          context,
                          titulo: 'Pontos de Mana (PM)',
                          atual: state.pmAtual,
                          valorMax: calc.pmMax,
                          onAplicarDelta: cubit.ajustarPm,
                        ),
                      ),
                      if (state.ficha.condicoesAtivasIds.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: T20Space.md,
                            vertical: T20Space.xs,
                          ),
                          decoration: BoxDecoration(
                            color: context.t20.superficieAlt,
                            border: Border(
                              bottom: BorderSide(
                                color: context.t20.bordaSutil,
                                width: T20Stroke.sutil,
                              ),
                            ),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final cId
                                    in state.ficha.condicoesAtivasIds) ...[
                                  GestureDetector(
                                    onTap: () =>
                                        _abrirSeletorCondicoes(context, state),
                                    child: T20Badge(
                                      texto: cId == 'caido'
                                          ? 'Caído: Def ${calc.defesa.total - 5} CaC / ${calc.defesa.total + 5} Dist • Desl. 1,5m'
                                          : (state.todasCondicoes
                                                  .where((c) => c.id == cId)
                                                  .firstOrNull
                                                  ?.name ??
                                              cId),
                                      tom: T20BadgeTom.aviso,
                                    ),
                                  ),
                                  const SizedBox(width: T20Space.xs),
                                ],
                              ],
                            ),
                          ),
                        ),
                      Expanded(
                        child: switch (_abaAtual) {
                          0 => _buildAbaGeral(context, state, calc, cubit),
                          1 => _buildAbaPericias(context, state, calc, cubit),
                          2 => _buildAbaPoderes(context, state, calc, cubit),
                          _ => _buildAbaGrimorioEquipamento(
                              context,
                              state,
                              calc,
                              cubit,
                            ),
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
    final cs = Theme.of(context).colorScheme;
    final f = state.ficha;
    final fotoExiste =
        f.caminhoFoto != null && File(f.caminhoFoto!).existsSync();
    final nomePatamar = switch (f.patamar) {
      1 => 'Iniciante',
      2 => 'Veterano',
      3 => 'Campeão',
      _ => 'Lenda',
    };
    final subtitulo = [
      if (state.raca != null) state.raca!.name,
      if (state.classesEntries.isNotEmpty)
        state.classesEntries.map((c) => c.name).join(' / '),
      'Nível ${f.nivelTotal}',
      if (state.origem != null) state.origem!.name,
    ].join(' • ');

    final ataquesEquipados =
        state.ataques.where((a) => a.equipado).toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        // 1. Cabeçalho do Herói
        T20SurfaceCard(
          enfase: true,
          onTap: () => _abrirBiografiaEAnotacoes(context, state),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: tokens.superficieAlt,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: tokens.bordaEnfase,
                    width: T20Stroke.enfase,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: fotoExiste
                    ? Image.file(File(f.caminhoFoto!), fit: BoxFit.cover)
                    : Icon(Icons.person_outline, color: tokens.textoSuave),
              ),
              const SizedBox(width: T20Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(subtitulo, style: tt.bodySmall),
                    const SizedBox(height: T20Space.xs),
                    Wrap(
                      spacing: T20Space.xs,
                      runSpacing: T20Space.xs,
                      children: [
                        T20Badge(
                          texto: nomePatamar,
                          tom: T20BadgeTom.destaque,
                        ),
                        T20Badge(texto: 'Treino +${f.bonusTreinamento}'),
                        T20Badge(texto: '${f.experienciaAtual} XP'),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.edit_note, color: cs.primary),
            ],
          ),
        ),
        const SizedBox(height: T20Space.md),

        // 2. Grade de Atributos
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

        // 3. Métricas secundárias & RD Tipada
        Wrap(
          spacing: T20Space.sm,
          runSpacing: T20Space.sm,
          children: [
            T20Badge(
              texto: f.condicoesAtivasIds.contains('caido') &&
                      !f.condicoesAtivasIds.contains('imovel')
                  ? 'Deslocamento 1,5m (Caído)'
                  : 'Deslocamento ${calc.deslocamentoMetros.total}m',
              tom: f.condicoesAtivasIds.contains('caido')
                  ? T20BadgeTom.aviso
                  : T20BadgeTom.neutro,
            ),
            T20Badge(
              texto:
                  'Carga ${_formatarCarga(state.cargaAtual)} / ${calc.cargaMaxima.total} esp.',
            ),
            if (state.raca != null)
              T20Badge(texto: 'Tamanho ${state.raca!.size}'),
            if (calc.rdPadrao.total > 0)
              T20Badge(
                texto: 'RD ${calc.rdPadrao.total}',
                tom: T20BadgeTom.sucesso,
              ),
            for (final e in calc.rdTipada.entries)
              T20Badge(
                texto: 'RD ${_capitalizar(e.key)} ${e.value.total}',
                tom: T20BadgeTom.sucesso,
              ),
            if (calc.penalidadeArmaduraTotal > 0)
              T20Badge(
                texto: 'Pen. armadura -${calc.penalidadeArmaduraTotal}',
                tom: T20BadgeTom.aviso,
              ),
          ],
        ),

        // 4. Ataques equipados
        if (ataquesEquipados.isNotEmpty) ...[
          const SizedBox(height: T20Space.lg),
          T20Secao(
            titulo: 'Ataques rápidos',
            child: Column(
              children: [
                for (final atk in ataquesEquipados)
                  Padding(
                    padding: const EdgeInsets.only(bottom: T20Space.xs),
                    child: T20SurfaceCard(
                      onTap: () => _rolarAtaque(context, atk),
                      semanticLabel: 'Rolar ataque com ${atk.nome}',
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(atk.nome, style: tt.titleSmall),
                                Text(
                                  '${atk.danoFormatado} • ${atk.critico}${atk.tipoDano.isEmpty ? '' : ' • ${atk.tipoDano}'}',
                                  style: tt.bodySmall?.copyWith(
                                    color: tokens.textoSuave,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          T20Badge(
                            texto: 'Atq ${atk.bonusAtaque.totalFormatado}',
                            tom: T20BadgeTom.destaque,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],

        // 5. Poderes ativáveis em combate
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
                        if (toggle.rdBonus != 0) 'RD +${toggle.rdBonus}',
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

        // 6. Devoção & Obrigações
        if (state.divindade != null) ...[
          const SizedBox(height: T20Space.lg),
          T20Secao(
            titulo: 'Devoção: ${state.divindade!.name}',
            subtitulo:
                'Energia: ${state.divindade!.energy}${state.divindade!.preferredWeapon != null ? ' • Arma: ${state.divindade!.preferredWeapon}' : ''}',
            child: T20SurfaceCard(
              superficieAlt: true,
              child: Text(
                state.divindade!.obligationsRestrictions.isEmpty
                    ? 'Sem obrigações registradas.'
                    : state.divindade!.obligationsRestrictions,
                style: tt.bodySmall,
              ),
            ),
          ),
        ],

        // 7. Benefício especial da Origem
        if (state.origem?.specialBenefit != null &&
            state.origem!.specialBenefit!.isNotEmpty) ...[
          const SizedBox(height: T20Space.lg),
          T20Secao(
            titulo: 'Benefício da origem (${state.origem!.name})',
            child: T20SurfaceCard(
              superficieAlt: true,
              child: Text(state.origem!.specialBenefit!, style: tt.bodySmall),
            ),
          ),
        ],

        // 8. Condições ativas
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo: 'Condições ativas',
          subtitulo: f.condicoesAtivasIds.isEmpty
              ? 'Nenhuma condição ativa'
              : '${f.condicoesAtivasIds.length} ativa(s)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (f.condicoesAtivasIds.isNotEmpty)
                Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    for (final cId in f.condicoesAtivasIds)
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

  Widget _buildAbaPericias(
    BuildContext context,
    FichaState state,
    FichaCalculada calc,
    FichaCubit cubit,
  ) {
    final tt = Theme.of(context).textTheme;
    final lista = calc.pericias.values.where((p) {
      if (_somenteTreinadas && !p.treinada) return false;
      if (_buscaPericia.trim().isEmpty) return true;
      return p.pericia.name
          .toLowerCase()
          .contains(_buscaPericia.trim().toLowerCase());
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(T20Space.md),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Buscar perícia...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _buscaPericia = v),
              ),
              const SizedBox(height: T20Space.xs),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Todas'),
                    selected: !_somenteTreinadas,
                    onSelected: (_) =>
                        setState(() => _somenteTreinadas = false),
                  ),
                  const SizedBox(width: T20Space.xs),
                  ChoiceChip(
                    label: const Text('Treinadas'),
                    selected: _somenteTreinadas,
                    onSelected: (_) =>
                        setState(() => _somenteTreinadas = true),
                  ),
                ],
              ),
            ],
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
              final manual =
                  state.ficha.bonusManualPericias[item.pericia.id] ?? 0;
              return T20SurfaceCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: T20Space.md,
                  vertical: T20Space.sm,
                ),
                onTap: () => _rolarPericia(context, item, cubit, manual),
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
                              if (manual != 0)
                                T20Badge(
                                  texto:
                                      'Manual ${manual > 0 ? '+$manual' : manual}',
                                  tom: T20BadgeTom.destaque,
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
    FichaState state,
    FichaCalculada calc,
    FichaCubit cubit,
  ) {
    final tt = Theme.of(context).textTheme;
    final tokens = context.t20;
    if (calc.poderes.isEmpty) {
      return Center(
        child: Text('Nenhum poder registrado na ficha.', style: tt.bodyMedium),
      );
    }

    final pendentes =
        calc.escolhasPendentes.where((e) => !e.resolvida).toList();
    final ativas = calc.poderes
        .where((p) => p.toggleCombate != null || p.pmManualCost != null)
        .toList();
    final passivas = calc.poderes
        .where((p) => p.toggleCombate == null && p.pmManualCost == null)
        .toList();

    final grupos = <String, List<PoderAvaliado>>{
      'Habilidades Raciais': [],
      'Habilidades & Poderes de Classe': [],
      'Poderes Concedidos': [],
      'Poderes de Origem': [],
      'Poderes Gerais & Tormenta': [],
    };
    for (final p in passivas) {
      final chave = switch (p.poder.type) {
        'habilidade_de_raca' => 'Habilidades Raciais',
        'habilidade_classe' || 'poder_classe' =>
          'Habilidades & Poderes de Classe',
        'poder_concedido' => 'Poderes Concedidos',
        'habilidade_unica_origem' => 'Poderes de Origem',
        _ => 'Poderes Gerais & Tormenta',
      };
      grupos[chave]!.add(p);
    }

    Widget cardPoder(PoderAvaliado item) => Padding(
          padding: const EdgeInsets.only(bottom: T20Space.sm),
          child: T20SurfaceCard(
            onTap: () => _mostrarDetalhePoder(context, item, cubit),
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
                        children: [_badgeCamada(item)],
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
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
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
                  Text('• ${pend.titulo}', style: tt.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: T20Space.md),
        ],
        if (calc.totalPoderesTormentaEscalonamento > 0) ...[
          Wrap(
            spacing: T20Space.xs,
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
        if (ativas.isNotEmpty) ...[
          T20Secao(
            titulo: 'Ativas & Ações de PM (${ativas.length})',
            child: Column(children: [for (final item in ativas) cardPoder(item)]),
          ),
          const SizedBox(height: T20Space.md),
        ],
        for (final entry in grupos.entries)
          if (entry.value.isNotEmpty) ...[
            T20Secao(
              titulo: '${entry.key} (${entry.value.length})',
              child: Column(
                children: [for (final item in entry.value) cardPoder(item)],
              ),
            ),
            const SizedBox(height: T20Space.md),
          ],
      ],
    );
  }

  Widget _buildAbaGrimorioEquipamento(
    BuildContext context,
    FichaState state,
    FichaCalculada calc,
    FichaCubit cubit,
  ) {
    final tt = Theme.of(context).textTheme;
    final tokens = context.t20;
    final concedidas = state.ficha.magiasConcedidasIds;

    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        // 1. Grimório (Contexto Magia)
        T20Tema(
          contexto: T20Contexto.magia,
          child: Builder(
            builder: (magiaCtx) {
              final mTt = Theme.of(magiaCtx).textTheme;
              final mTokens = magiaCtx.t20;
              return T20SurfaceCard(
                enfase: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Grimório', style: mTt.titleLarge),
                        Wrap(
                          spacing: T20Space.xs,
                          children: [
                            for (final cd in state.cdMagias.entries)
                              T20Badge(
                                texto: 'CD ${cd.value} (${cd.key})',
                                tom: T20BadgeTom.magia,
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: T20Space.xs),
                    Text(
                      'Magias são lançadas manualmente — toque para ver execução, resistência, aprimoramentos e gastar PM.',
                      style: mTt.bodySmall?.copyWith(color: mTokens.textoSuave),
                    ),
                    const SizedBox(height: T20Space.sm),
                    if (state.magiasConhecidas.isEmpty)
                      Text('Nenhuma magia conhecida.', style: mTt.bodySmall)
                    else
                      for (final magia in state.magiasConhecidas)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: () => _abrirDetalheMagia(
                            context,
                            magia,
                            cubit,
                            concedidas.contains(magia.id),
                            state.pmAtual,
                          ),
                          title: Text(magia.name, style: mTt.titleSmall),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${magia.circle}º círculo • ${magia.escolaFormatada} • ${magia.execucaoFormatada} • ${magia.alcanceFormatado}',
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
        ),
        const SizedBox(height: T20Space.lg),

        // 2. Armas & Proteções (mais usados na mesa primeiro)
        T20Secao(
          titulo: 'Armas & Proteções',
          subtitulo:
              'Carga ${_formatarCarga(state.cargaAtual)} / ${calc.cargaMaxima.total} esp.',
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
              for (var i = 0; i < state.ficha.armas.length; i++) ...[
                Builder(
                  builder: (_) {
                    final item = state.ficha.armas[i];
                    final arma = state.armasEquipadas
                        .where((a) => a.id == item.id)
                        .firstOrNull;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(arma?.name ?? item.id),
                      subtitle: Text(
                        '${arma?.damage ?? "-"} (${arma?.critical ?? "x2"})${item.melhorias.isNotEmpty ? ' • ${item.melhorias.join(", ")}' : ''}',
                      ),
                      trailing: FilterChip(
                        label: Text(item.equipado ? 'Equipada' : 'Guardada'),
                        selected: item.equipado,
                        onSelected: (_) => cubit.alternarEquipadoArma(i),
                      ),
                    );
                  },
                ),
              ],
              if (state.armaduraEquipada == null &&
                  state.escudoEquipado == null &&
                  state.ficha.armas.isEmpty)
                Text('Nenhuma arma ou armadura equipada.', style: tt.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: T20Space.lg),

        // 3. Mochila & Itens
        T20Secao(
          titulo: 'Mochila & Itens (${state.ficha.itens.length})',
          child: state.ficha.itens.isEmpty
              ? Text('Nenhum item registrado.', style: tt.bodySmall)
              : Column(
                  children: [
                    for (var i = 0; i < state.ficha.itens.length; i++)
                      Builder(
                        builder: (_) {
                          final item = state.ficha.itens[i];
                          final entry = state.itensCatalogo[item.id];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(entry?.name ?? _capitalizar(item.id)),
                            subtitle: Text(
                              item.equipado ? 'Equipado' : 'Na mochila',
                              style: tt.bodySmall,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Diminuir quantidade',
                                  onPressed: () =>
                                      cubit.ajustarQuantidadeItem(i, -1),
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                                Text('${item.quantidade}', style: tt.titleSmall),
                                IconButton(
                                  tooltip: 'Aumentar quantidade',
                                  onPressed: () =>
                                      cubit.ajustarQuantidadeItem(i, 1),
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                              ],
                            ),
                            onTap: () => cubit.alternarEquipadoItem(i),
                          );
                        },
                      ),
                  ],
                ),
        ),
        const SizedBox(height: T20Space.lg),

        // 4. Riqueza (baixa frequência no turno)
        T20SurfaceCard(
          onTap: () => _editarTibares(context, state),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tibares (T\$)', style: tt.titleSmall),
              Row(
                children: [
                  Text(
                    'T\$ ${state.ficha.tibares}',
                    style: tt.titleMedium?.copyWith(
                      color: tokens.destaque,
                    ),
                  ),
                  const SizedBox(width: T20Space.xs),
                  const Icon(Icons.edit_outlined, size: 18),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepperLinha extends StatelessWidget {
  const _StepperLinha({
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
        Text(rotulo, style: tt.titleSmall),
        Row(
          children: [
            IconButton(
              tooltip: 'Diminuir $rotulo',
              onPressed: () => onChanged(valor - 1),
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text(valor >= 0 ? '+$valor' : '$valor', style: tt.titleMedium),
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

String _formatarCarga(double v) =>
    v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);

String _capitalizar(String raw) {
  final limpo = raw.replaceAll('_', ' ').trim();
  if (limpo.isEmpty) return limpo;
  return limpo[0].toUpperCase() + limpo.substring(1);
}
