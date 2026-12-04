import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/rules/aprendizado_magia_service.dart';
import '../../core/rules/condition_engine.dart';
import '../../core/rules/dice_roll_service.dart';
import '../../core/rules/models/calculo_models.dart';
import '../../core/rules/regras_atributos.dart';
import '../../design/components/t20_components.dart';
import '../../design/theme/t20_tokens.dart';
import 'ficha_cubit.dart';
import 'widgets/ficha_condicoes_sheet.dart';
import 'widgets/ficha_grimorio_widgets.dart';
import 'widgets/ficha_inventario_widgets.dart';
import 'widgets/ficha_poderes_tab.dart';
import 'widgets/ficha_vitais_modals.dart';

class FichaScreen extends StatefulWidget {
  const FichaScreen({super.key});

  @override
  State<FichaScreen> createState() => _FichaScreenState();
}

class _FichaScreenState extends State<FichaScreen> {
  int _abaAtual = 0;
  String _buscaPericia = '';
  bool _somenteTreinadas = false;

  void _mostrarBreakdown(
    BuildContext context, {
    required String titulo,
    required ValorCalculado valor,
    Map<String, int> defesaCondicional = const {},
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
              if (defesaCondicional.isNotEmpty) ...[
                const SizedBox(height: T20Space.sm),
                const Divider(),
                const SizedBox(height: T20Space.xs),
                Text('Defesa situacional', style: tt.titleSmall),
                const SizedBox(height: T20Space.xs),
                for (final entry in defesaCondicional.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: T20Space.xs),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(entry.key, style: tt.bodyMedium),
                        Text(
                          '${valor.total + entry.value} (${entry.value >= 0 ? '+${entry.value}' : entry.value})',
                          style: tt.titleSmall?.copyWith(
                            color: entry.value < 0
                                ? ctx.t20.aviso
                                : ctx.t20.sucesso,
                          ),
                        ),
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

  void _rolarAtributo(
    BuildContext context, {
    required String sigla,
    required ValorCalculado valor,
    required FichaCubit cubit,
    required int bonusManualAtual,
  }) =>
      _mostrarRolagemD20(
        context,
        titulo: 'Teste de ${AtributosT20.nomes[sigla] ?? sigla}',
        rotuloManual: 'Bônus manual ($sigla)',
        totalInicial: valor.total,
        parcelas: valor.parcelas,
        bonusManualAtual: bonusManualAtual,
        onBonusManualChanged: (v) => cubit.ajustarBonusManualAtributo(sigla, v),
      );

  void _rolarPericia(
    BuildContext context,
    PericiaCalculada pericia,
    FichaCubit cubit,
    int bonusManualAtual,
  ) =>
      _mostrarRolagemD20(
        context,
        titulo: 'Teste de ${pericia.pericia.name}',
        rotuloManual: 'Ajuste manual',
        totalInicial: pericia.total,
        parcelas: pericia.parcelas,
        bonusManualAtual: bonusManualAtual,
        onBonusManualChanged: (v) =>
            cubit.ajustarBonusManualPericia(pericia.pericia.id, v),
        treinadaInicial: pericia.treinada,
        treinoBloqueado: cubit.periciaEhObrigatoria(pericia.pericia.id),
        bonusTreinamento: cubit.state.ficha.bonusTreinamento,
        onAlternarTreino: (_) => cubit.alternarTreinoPericia(pericia.pericia.id),
      );

  void _mostrarRolagemD20(
    BuildContext context, {
    required String titulo,
    required String rotuloManual,
    required int totalInicial,
    required List<ParcelaCalculo> parcelas,
    required int bonusManualAtual,
    required ValueChanged<int> onBonusManualChanged,
    bool? treinadaInicial,
    bool treinoBloqueado = false,
    int bonusTreinamento = 0,
    ValueChanged<bool>? onAlternarTreino,
  }) {
    final tt = Theme.of(context).textTheme;
    var situacional = 0;
    var manual = bonusManualAtual;
    var treinada = treinadaInicial;
    final baseSemManual = totalInicial - bonusManualAtual;
    var rolagem = DiceRollService.rolarD20(baseSemManual + manual);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setSheetState) {
          final deltaTreino = (treinada == null ||
                  treinadaInicial == null ||
                  treinada == treinadaInicial)
              ? 0
              : (treinada! ? bonusTreinamento : -bonusTreinamento);
          final modAtual = baseSemManual + manual + deltaTreino;
          final total = rolagem.d20 + modAtual + situacional;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(T20Space.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: Text(titulo, style: tt.headlineSmall)),
                      IconButton(
                        tooltip: 'Rerrolar d20',
                        onPressed: () => setSheetState(
                          () => rolagem = DiceRollService.rolarD20(
                            modAtual,
                            situacional: situacional,
                          ),
                        ),
                        icon: const Icon(Icons.casino_outlined),
                      ),
                    ],
                  ),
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
                              '1d20 (${rolagem.d20}) ${modAtual >= 0 ? '+$modAtual' : '$modAtual'}${situacional == 0 ? '' : ' ${situacional > 0 ? '+$situacional' : '$situacional'}'}',
                              style: tt.titleMedium,
                            ),
                            if (rolagem.eh20Natural)
                              const Padding(
                                padding: EdgeInsets.only(top: T20Space.xs),
                                child: T20Badge(
                                  texto: '20 natural',
                                  tom: T20BadgeTom.sucesso,
                                ),
                              ),
                            if (rolagem.eh1Natural)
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
                          style: tt.displaySmall?.copyWith(
                            color: ctx2.t20.destaque,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: T20Space.md),
                  for (final p in parcelas)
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
                  if (treinada != null && onAlternarTreino != null)
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Perícia treinada'),
                      subtitle: treinoBloqueado
                          ? const Text('Definida pela classe/origem')
                          : null,
                      value: treinada!,
                      onChanged: treinoBloqueado
                          ? null
                          : (v) {
                              setSheetState(() => treinada = v);
                              onAlternarTreino(v);
                            },
                    ),
                  _StepperLinha(
                    rotulo: 'Mod. situacional',
                    valor: situacional,
                    onChanged: (v) => setSheetState(() => situacional = v),
                  ),
                  _StepperLinha(
                    rotulo: rotuloManual,
                    valor: manual,
                    onChanged: (v) {
                      setSheetState(() => manual = v);
                      onBonusManualChanged(v);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _abrirModalRd(
    BuildContext context,
    FichaState state,
    FichaCalculada calc,
    FichaCubit cubit,
  ) {
    final tt = Theme.of(context).textTheme;
    var rdManual = state.ficha.bonusManualRd;
    final tipadaManual = Map<String, int>.from(state.ficha.bonusManualRdTipada);
    const tiposComuns = [
      'fogo',
      'frio',
      'eletricidade',
      'acido',
      'corte',
      'impacto',
      'perfuracao',
      'trevas',
      'luz',
      'essencia',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(T20Space.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Redução de Dano (RD)', style: tt.headlineSmall),
                const SizedBox(height: T20Space.md),
                for (final p in calc.rdPadrao.parcelas)
                  if (p.rotulo != 'Manual')
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(p.rotulo, style: tt.bodyMedium),
                          Text(p.valorFormatado, style: tt.titleSmall),
                        ],
                      ),
                    ),
                _StepperLinha(
                  rotulo: 'RD geral manual',
                  valor: rdManual,
                  onChanged: (v) {
                    final ajustado = v < 0 ? 0 : v;
                    setSheetState(() => rdManual = ajustado);
                    cubit.ajustarBonusManualRd(ajustado);
                  },
                ),
                const Divider(),
                Text('RD por tipo de dano', style: tt.titleSmall),
                const SizedBox(height: T20Space.xs),
                Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    for (final tipo in {
                      ...tiposComuns,
                      ...calc.rdTipada.keys,
                      ...tipadaManual.keys,
                    })
                      FilterChip(
                        label: Text(
                          tipadaManual.containsKey(tipo)
                              ? '${_capitalizar(tipo)} +${tipadaManual[tipo]}'
                              : _capitalizar(tipo),
                        ),
                        selected: (tipadaManual[tipo] ?? 0) > 0,
                        onSelected: (sel) {
                          final atual = tipadaManual[tipo] ?? 0;
                          final prox = sel ? (atual == 0 ? 5 : atual) : 0;
                          setSheetState(() {
                            if (prox <= 0) {
                              tipadaManual.remove(tipo);
                            } else {
                              tipadaManual[tipo] = prox;
                            }
                          });
                          cubit.ajustarBonusManualRdTipada(tipo, prox);
                        },
                      ),
                  ],
                ),
                for (final entry in tipadaManual.entries)
                  _StepperLinha(
                    rotulo: 'RD ${_capitalizar(entry.key)}',
                    valor: entry.value,
                    onChanged: (v) {
                      final prox = v < 0 ? 0 : v;
                      setSheetState(() {
                        if (prox == 0) {
                          tipadaManual.remove(entry.key);
                        } else {
                          tipadaManual[entry.key] = prox;
                        }
                      });
                      cubit.ajustarBonusManualRdTipada(entry.key, prox);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _rolarAtaque(BuildContext context, AtaqueCalculado ataque) {
    final crit = DiceRollService.parsearCritico(ataque.critico);
    var situacional = 0;
    var rolagemAtk = DiceRollService.rolarD20(
      ataque.bonusAtaque.total,
      margemAmeaca: crit.margem,
    );
    var usarCritico = rolagemAtk.ehAmeacaCritico;
    var rolagemDano = DiceRollService.rolarDano(
      ataque.danoBase,
      ataque.bonusDano.total,
      multiplicadorCritico: usarCritico ? crit.multiplicador : 1,
    );
    final tt = Theme.of(context).textTheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setSheetState) {
          final totalAtk = rolagemAtk.d20 + ataque.bonusAtaque.total + situacional;
          return SafeArea(
            child: SingleChildScrollView(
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
                          'Ataque com ${ataque.nome}',
                          style: tt.headlineSmall,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Rerrolar ataque e dano',
                        onPressed: () => setSheetState(() {
                          rolagemAtk = DiceRollService.rolarD20(
                            ataque.bonusAtaque.total,
                            situacional: situacional,
                            margemAmeaca: crit.margem,
                          );
                          usarCritico = rolagemAtk.ehAmeacaCritico;
                          rolagemDano = DiceRollService.rolarDano(
                            ataque.danoBase,
                            ataque.bonusDano.total,
                            multiplicadorCritico:
                                usarCritico ? crit.multiplicador : 1,
                          );
                        }),
                        icon: const Icon(Icons.casino_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: T20Space.md),
                  T20SurfaceCard(
                    enfase: true,
                    superficieAlt: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ataque: 1d20 (${rolagemAtk.d20}) ${ataque.bonusAtaque.totalFormatado}${situacional == 0 ? '' : ' ${situacional > 0 ? '+$situacional' : '$situacional'}'}',
                                    style: tt.titleMedium,
                                  ),
                                  const SizedBox(height: T20Space.xs),
                                  Text(
                                    'Dano${usarCritico ? ' x${crit.multiplicador}' : ''}: ${ataque.danoFormatado} (${rolagemDano.dados.join('+')})',
                                    style: tt.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$totalAtk',
                                  style: tt.displaySmall?.copyWith(
                                    color: ctx2.t20.destaque,
                                  ),
                                ),
                                Text(
                                  '${rolagemDano.total} dano',
                                  style: tt.titleSmall?.copyWith(
                                    color: ctx2.t20.vitalPv,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (rolagemAtk.ehAmeacaCritico ||
                            rolagemAtk.eh20Natural ||
                            rolagemAtk.eh1Natural) ...[
                          const SizedBox(height: T20Space.sm),
                          Wrap(
                            spacing: T20Space.xs,
                            runSpacing: T20Space.xs,
                            children: [
                              if (rolagemAtk.eh20Natural)
                                const T20Badge(
                                  texto: '20 natural',
                                  tom: T20BadgeTom.sucesso,
                                ),
                              if (rolagemAtk.ehAmeacaCritico)
                                T20Badge(
                                  texto:
                                      'Ameaça de crítico (${crit.margem}/x${crit.multiplicador})',
                                  tom: T20BadgeTom.destaque,
                                ),
                              if (rolagemAtk.eh1Natural)
                                const T20Badge(
                                  texto: '1 natural',
                                  tom: T20BadgeTom.erro,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: T20Space.sm),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('Dano crítico (x${crit.multiplicador})'),
                    subtitle: const Text('Multiplica apenas os dados da arma'),
                    value: usarCritico,
                    onChanged: (v) => setSheetState(() {
                      usarCritico = v;
                      rolagemDano = DiceRollService.rolarDano(
                        ataque.danoBase,
                        ataque.bonusDano.total,
                        multiplicadorCritico: v ? crit.multiplicador : 1,
                      );
                    }),
                  ),
                  _StepperLinha(
                    rotulo: 'Mod. situacional (ataque)',
                    valor: situacional,
                    onChanged: (v) => setSheetState(() => situacional = v),
                  ),
                  const SizedBox(height: T20Space.sm),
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
          );
        },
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

  void _abrirModalDeslocamento(
    BuildContext context,
    FichaState state,
    FichaCalculada calc,
    FichaCubit cubit,
  ) {
    final tt = Theme.of(context).textTheme;
    var manual = state.ficha.bonusManualDeslocamento;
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
                Text(
                  'Deslocamento (${ConditionEngine.formatarDeslocamento(calc.deslocamentoEfetivoMetros)})',
                  style: tt.headlineSmall,
                ),
                const SizedBox(height: T20Space.md),
                for (final p in calc.deslocamentoMetros.parcelas)
                  if (p.rotulo != 'Manual')
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(p.rotulo, style: tt.bodyMedium),
                          Text('${p.valorFormatado}m', style: tt.titleSmall),
                        ],
                      ),
                    ),
                const Divider(),
                _StepperLinha(
                  rotulo: 'Ajuste manual (m)',
                  valor: manual,
                  onChanged: (v) {
                    setSheetState(() => manual = v);
                    cubit.ajustarBonusManualDeslocamento(v);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
                tooltip: 'Descanso (recuperar PV e PM)',
                onPressed: calc == null
                    ? null
                    : () => mostrarModalDescanso(
                          context,
                          nivelTotal: state.ficha.nivelTotal,
                          temTemporarios: state.pvTemporario > 0 ||
                              state.pmTemporario > 0,
                          punicaoDivinaAtiva: state.punicaoDivinaAtiva,
                          onDescansar: cubit.descansar,
                        ),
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
                        pvTemporario: state.pvTemporario,
                        pmTemporario: state.pmTemporario,
                        punicaoDivinaAtiva: state.punicaoDivinaAtiva,
                        onAjustarPv: cubit.ajustarPv,
                        onAjustarPm: cubit.ajustarPm,
                        onTapDefesa: () => _mostrarBreakdown(
                          context,
                          titulo: 'Defesa',
                          valor: calc.defesa,
                          defesaCondicional: calc.defesaCondicional,
                        ),
                        onTapPv: () => mostrarModalRecursoVital(
                          context,
                          titulo: 'Pontos de Vida (PV)',
                          rotuloReducao: 'Dano (-)',
                          rotuloAumento: 'Cura (+)',
                          atual: state.pvAtual,
                          temporarioInicial: state.pvTemporario,
                          valorMax: calc.pvMax,
                          bonusManualInicial: state.ficha.bonusManualPv,
                          onAplicarDelta: cubit.ajustarPv,
                          onDefinirTemporario: cubit.definirPvTemporario,
                          onDefinirBonusManualMax: (v) =>
                              cubit.ajustarBonusManuais(pv: v),
                        ),
                        onTapPm: () => mostrarModalRecursoVital(
                          context,
                          titulo: 'Pontos de Mana (PM)',
                          rotuloReducao: 'Gastar (-)',
                          rotuloAumento: 'Recuperar (+)',
                          atual: state.pmAtual,
                          temporarioInicial: state.pmTemporario,
                          valorMax: calc.pmMax,
                          bonusManualInicial: state.ficha.bonusManualPm,
                          bloqueadoPorPunicao: state.punicaoDivinaAtiva,
                          onAplicarDelta: cubit.ajustarPm,
                          onDefinirTemporario: cubit.definirPmTemporario,
                          onDefinirBonusManualMax: (v) =>
                              cubit.ajustarBonusManuais(pm: v),
                        ),
                      ),
                      FaixaCondicoesEEfeitosAtivos(
                        state: state,
                        calc: calc,
                        cubit: cubit,
                      ),
                      Expanded(
                        child: switch (_abaAtual) {
                          0 => _buildAbaGeral(context, state, calc, cubit),
                          1 => _buildAbaPericias(context, state, calc, cubit),
                          2 => AbaPoderesTab(
                              state: state,
                              calc: calc,
                              cubit: cubit,
                            ),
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
                        if (f.nivelTotal < 20)
                          ActionChip(
                            avatar: const Icon(Icons.upgrade, size: 16),
                            label: const Text('Subir nível'),
                            onPressed: () =>
                                _abrirModalLevelUp(context, state, cubit),
                          ),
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
                onTap: () => _rolarAtributo(
                  context,
                  sigla: sigla,
                  valor: calc.atributos[sigla]!,
                  cubit: cubit,
                  bonusManualAtual: f.bonusManualAtributos[sigla] ?? 0,
                ),
                semanticLabel:
                    'Rolar ${AtributosT20.nomes[sigla]} ${calc.atributo(sigla)}',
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

        // 3. Métricas secundárias, Iniciativa em 1 toque & RD
        Wrap(
          spacing: T20Space.sm,
          runSpacing: T20Space.sm,
          children: [
            if (calc.pericia('iniciativa') != null)
              ActionChip(
                avatar: const Icon(Icons.bolt, size: 16),
                label: Text(
                  'Iniciativa ${calc.pericia('iniciativa')!.totalFormatado}',
                ),
                onPressed: () => _rolarPericia(
                  context,
                  calc.pericia('iniciativa')!,
                  cubit,
                  f.bonusManualPericias['iniciativa'] ?? 0,
                ),
              ),
            ActionChip(
              avatar: const Icon(Icons.shield_outlined, size: 16),
              label: Text('RD ${calc.rdPadrao.total}'),
              onPressed: () => _abrirModalRd(context, state, calc, cubit),
            ),
            for (final e in calc.rdTipada.entries)
              ActionChip(
                label: Text('RD ${_capitalizar(e.key)} ${e.value.total}'),
                onPressed: () => _abrirModalRd(context, state, calc, cubit),
              ),
            ActionChip(
              avatar: const Icon(Icons.directions_walk, size: 16),
              label: Text(
                'Desl. ${ConditionEngine.formatarDeslocamento(calc.deslocamentoEfetivoMetros)}',
              ),
              onPressed: () =>
                  _abrirModalDeslocamento(context, state, calc, cubit),
            ),
            T20Badge(
              texto:
                  'Carga ${_formatarCarga(calc.cargaAtual)} / ${calc.cargaMaxima.total} esp.',
              tom: calc.sobrecarregadoPorCarga
                  ? T20BadgeTom.erro
                  : T20BadgeTom.neutro,
            ),
            if (state.raca != null)
              T20Badge(texto: 'Tamanho ${state.raca!.size}'),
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
              enfase: state.punicaoDivinaAtiva,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    state.divindade!.obligationsRestrictions.isEmpty
                        ? 'Sem obrigações registradas.'
                        : state.divindade!.obligationsRestrictions,
                    style: tt.bodySmall,
                  ),
                  const SizedBox(height: T20Space.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: () => mostrarDialogoPunicaoDivina(
                        context,
                        nomeDivindade: state.divindade!.name,
                        punicaoAtiva: state.punicaoDivinaAtiva,
                        onConfirmar: cubit.alternarPunicaoDivina,
                      ),
                      icon: Icon(
                        state.punicaoDivinaAtiva
                            ? Icons.verified_outlined
                            : Icons.gavel,
                        size: 18,
                      ),
                      label: Text(
                        state.punicaoDivinaAtiva
                            ? 'Revogar Punição Divina'
                            : 'Aplicar Punição Divina',
                      ),
                    ),
                  ),
                ],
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

        // 8. Condições e efeitos da mesa (gatilho compacto)
        const SizedBox(height: T20Space.lg),
        T20SurfaceCard(
          onTap: () => mostrarModalCondicoesEEfeitos(context, cubit),
          semanticLabel: 'Gerenciar condições e efeitos da mesa',
          child: Row(
            children: [
              Icon(Icons.shield_moon_outlined, color: tokens.destaque),
              const SizedBox(width: T20Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Condições e efeitos', style: tt.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      () {
                        final nCond = f.condicoesAtivasIds.length;
                        final nEfeitos = f.efeitosTemporarios
                            .where((e) => e.ativo)
                            .length;
                        if (nCond == 0 && nEfeitos == 0) {
                          return 'Aplicar condições T20 ou buffs/debuffs temporários';
                        }
                        return [
                          if (nCond > 0) '$nCond condição(ões)',
                          if (nEfeitos > 0) '$nEfeitos efeito(s) ativo(s)',
                        ].join(' • ');
                      }(),
                      style: tt.bodySmall?.copyWith(color: tokens.textoSuave),
                    ),
                  ],
                ),
              ),
              T20Badge(
                texto:
                    '${f.condicoesAtivasIds.length + f.efeitosTemporarios.where((e) => e.ativo).length}',
                tom: (f.condicoesAtivasIds.isNotEmpty ||
                        f.efeitosTemporarios.any((e) => e.ativo))
                    ? T20BadgeTom.aviso
                    : T20BadgeTom.neutro,
              ),
              const SizedBox(width: T20Space.xs),
              Icon(Icons.chevron_right, color: tokens.textoSuave),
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
    final tokens = context.t20;
    final buscaNorm = ConditionEngine.normalizarBusca(_buscaPericia);
    final lista = calc.pericias.values.where((p) {
      if (_somenteTreinadas && !p.treinada) return false;
      if (buscaNorm.isEmpty) return true;
      return ConditionEngine.normalizarBusca(p.pericia.name)
              .contains(buscaNorm) ||
          ConditionEngine.normalizarBusca(p.pericia.atributo)
              .contains(buscaNorm);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(T20Space.md),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Buscar perícia (sem precisar de acentos)...',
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
                    Icon(
                      item.bloqueadaSemTreino
                          ? Icons.lock_outline
                          : item.treinada
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                      size: 18,
                      color: item.treinada
                          ? tokens.sucesso
                          : item.bloqueadaSemTreino
                              ? tokens.aviso
                              : tokens.textoSuave,
                    ),
                    const SizedBox(width: T20Space.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  item.pericia.name,
                                  style: tt.titleSmall,
                                ),
                              ),
                              const SizedBox(width: T20Space.xs),
                              Text(
                                '(${item.pericia.atributo})',
                                style: tt.bodySmall?.copyWith(
                                  color: tokens.textoSuave,
                                ),
                              ),
                            ],
                          ),
                          if (item.bloqueadaSemTreino || manual != 0) ...[
                            const SizedBox(height: 2),
                            Wrap(
                              spacing: T20Space.xs,
                              children: [
                                if (item.bloqueadaSemTreino)
                                  const T20Badge(
                                    texto: 'Exige treino',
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
                        ],
                      ),
                    ),
                    const SizedBox(width: T20Space.sm),
                    Text(
                      item.totalFormatado,
                      style: tt.titleLarge?.copyWith(
                        color: item.bloqueadaSemTreino
                            ? tokens.textoSuave
                            : tokens.destaque,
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

  Widget _buildAbaGrimorioEquipamento(
    BuildContext context,
    FichaState state,
    FichaCalculada calc,
    FichaCubit cubit,
  ) {
    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        // 1. Grimório (Contexto Magia)
        SecaoGrimorio(state: state, calc: calc, cubit: cubit),
        const SizedBox(height: T20Space.lg),

        // 2. Armas, Proteções, Mochila & Tibares
        SecaoInventario(state: state, calc: calc, cubit: cubit),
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

Future<void> _abrirModalLevelUp(
  BuildContext context,
  FichaState state,
  FichaCubit cubit,
) async {
  final ficha = state.ficha;
  if (ficha.nivelTotal >= 20) return;

  final classesDisponiveis = state.todasClassesCatalogo;
  if (classesDisponiveis.isEmpty) return;

  String classeSelecionadaId = ficha.classes.isNotEmpty
      ? ficha.classes.first.classeId
      : classesDisponiveis.first.id;
  String? poderSelecionadoId;
  String? magiaSelecionadaId;
  String? atributoSelecionado;
  final periciasMulticlasse = <String>[];

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final cs = Theme.of(ctx).colorScheme;
          final tt = Theme.of(ctx).textTheme;
          final classeAtual = ficha.classes
              .where((c) => c.classeId == classeSelecionadaId)
              .firstOrNull;
          final isMulticlasse = classeAtual == null;
          final novoNivelClasse = (classeAtual?.nivel ?? 0) + 1;
          final novoNivelTotal = ficha.nivelTotal + 1;

          final poderesAtuais = ficha.classes
              .expand((c) => c.poderesEscolhidosIds)
              .toSet();
          final poderesElegiveis = state.todosPoderesCatalogo.where((p) {
            if (poderesAtuais.contains(p.id) &&
                !p.id.startsWith('aumento_de_atributo')) {
              return false;
            }
            if (p.type == 'poder_classe' && p.classId != classeSelecionadaId) {
              return false;
            }
            return true;
          }).toList();

          final ganhaMagia = AprendizadoMagiaService.magiasGanhasNoNivel(
                classeSelecionadaId,
                novoNivelClasse,
                caminhoArcanista: classeAtual?.caminho,
              ) >
              0;
          final circuloMax = AprendizadoMagiaService.circuloMaximoClasse(
            classeSelecionadaId,
            novoNivelClasse,
          );
          final magiasElegiveis = ganhaMagia
              ? state.todasMagiasCatalogo
                  .where(
                    (m) =>
                        (int.tryParse(m.circle) ?? 99) <= circuloMax &&
                        !ficha.magiasConhecidasIds.contains(m.id),
                  )
                  .toList()
              : const [];

          final precisaAtributo = poderSelecionadoId != null &&
              poderSelecionadoId!.startsWith('aumento_de_atributo');

          return Padding(
            padding: EdgeInsets.fromLTRB(
              T20Space.md,
              T20Space.md,
              T20Space.md,
              T20Space.md + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Subir para Nível $novoNivelTotal',
                          style: tt.titleLarge,
                        ),
                      ),
                      T20Badge(
                        texto: isMulticlasse
                            ? 'Multiclasse (Nv 1)'
                            : 'Nível $novoNivelClasse',
                        tom: T20BadgeTom.destaque,
                      ),
                    ],
                  ),
                  const SizedBox(height: T20Space.md),
                  DropdownButtonFormField<String>(
                    initialValue: classeSelecionadaId,
                    decoration: const InputDecoration(
                      labelText: 'Classe',
                      border: OutlineInputBorder(),
                    ),
                    items: classesDisponiveis
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(
                              ficha.classes.any((fc) => fc.classeId == c.id)
                                  ? '${c.name} (atual)'
                                  : '${c.name} (multiclasse)',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setModalState(() {
                        classeSelecionadaId = v;
                        poderSelecionadoId = null;
                        magiaSelecionadaId = null;
                        periciasMulticlasse.clear();
                      });
                    },
                  ),
                  const SizedBox(height: T20Space.md),
                  if (poderesElegiveis.isNotEmpty) ...[
                    DropdownButtonFormField<String?>(
                      initialValue: poderSelecionadoId,
                      decoration: const InputDecoration(
                        labelText: 'Poder (opcional)',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Nenhum poder selecionado'),
                        ),
                        ...poderesElegiveis.take(60).map(
                              (p) => DropdownMenuItem<String?>(
                                value: p.id,
                                child: Text(
                                  p.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                      ],
                      onChanged: (v) => setModalState(() {
                        poderSelecionadoId = v;
                        if (v == null || !v.startsWith('aumento_de_atributo')) {
                          atributoSelecionado = null;
                        }
                      }),
                    ),
                    const SizedBox(height: T20Space.md),
                  ],
                  if (precisaAtributo) ...[
                    DropdownButtonFormField<String>(
                      initialValue: atributoSelecionado,
                      decoration: const InputDecoration(
                        labelText: 'Atributo para aumentar (+1)',
                        border: OutlineInputBorder(),
                      ),
                      items: const ['FOR', 'DES', 'CON', 'INT', 'SAB', 'CAR']
                          .map(
                            (sigla) => DropdownMenuItem(
                              value: sigla,
                              child: Text(sigla),
                            ),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setModalState(() => atributoSelecionado = v),
                    ),
                    const SizedBox(height: T20Space.md),
                  ],
                  if (ganhaMagia && magiasElegiveis.isNotEmpty) ...[
                    DropdownButtonFormField<String?>(
                      initialValue: magiaSelecionadaId,
                      decoration: InputDecoration(
                        labelText: 'Nova magia (até $circuloMaxº círculo)',
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Nenhuma magia selecionada'),
                        ),
                        ...magiasElegiveis.take(60).map(
                              (m) => DropdownMenuItem<String?>(
                                value: m.id,
                                child: Text(
                                  '${m.name} (${m.circle}º)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                      ],
                      onChanged: (v) =>
                          setModalState(() => magiaSelecionadaId = v),
                    ),
                    const SizedBox(height: T20Space.md),
                  ],
                  if (isMulticlasse) ...[
                    Text(
                      'Multiclasse: você pode escolher 1 perícia da nova classe.',
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: T20Space.sm),
                  ],
                  FilledButton.icon(
                    onPressed: () async {
                      await cubit.subirNivel(
                        classeId: classeSelecionadaId,
                        poderId: poderSelecionadoId,
                        magiaId: magiaSelecionadaId,
                        aumentoAtributoSigla: atributoSelecionado,
                        periciasMulticlasseIds: periciasMulticlasse.isEmpty
                            ? null
                            : periciasMulticlasse,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Confirmar Level Up'),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

String _formatarCarga(double v) =>
    v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);

String _capitalizar(String raw) {
  final limpo = raw.replaceAll('_', ' ').trim();
  if (limpo.isEmpty) return limpo;
  return limpo[0].toUpperCase() + limpo.substring(1);
}
