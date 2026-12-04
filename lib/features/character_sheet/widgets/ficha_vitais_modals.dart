import 'package:flutter/material.dart';

import '../../../core/rules/models/calculo_models.dart';
import '../../../core/rules/vital_resources_service.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';

/// Abre o bottom sheet unificado de PV ou PM com ajuste rápido,
/// pontos temporários e detalhamento expansível (`ⓘ`) do máximo.
void mostrarModalRecursoVital(
  BuildContext context, {
  required String titulo,
  required String rotuloReducao,
  required String rotuloAumento,
  required int atual,
  required int temporarioInicial,
  required ValorCalculado valorMax,
  required int bonusManualInicial,
  bool bloqueadoPorPunicao = false,
  required Future<void> Function(int delta) onAplicarDelta,
  required Future<void> Function(int valor) onDefinirTemporario,
  required Future<void> Function(int novoManual) onDefinirBonusManualMax,
}) {
  final ctrl = TextEditingController();
  var temporario = temporarioInicial;
  var bonusManual = bonusManualInicial;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setSheetState) {
        final tt = Theme.of(ctx2).textTheme;
        final tokens = ctx2.t20;
        final scheme = Theme.of(ctx2).colorScheme;

        void aplicarEntrada(int sinal) {
          final bruto = int.tryParse(ctrl.text.trim());
          if (bruto == null || bruto == 0) return;
          final delta = bruto > 0 ? bruto * sinal : bruto;
          Navigator.of(ctx).pop();
          onAplicarDelta(delta);
        }

        return Padding(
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
                      Flexible(child: Text(titulo, style: tt.headlineSmall)),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$atual / ${valorMax.total}',
                            style: tt.titleLarge?.copyWith(
                              color: tokens.destaque,
                            ),
                          ),
                          if (temporario > 0)
                            Text(
                              '+$temporario temporário',
                              style: tt.labelMedium?.copyWith(
                                color: tokens.sucesso,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  if (bloqueadoPorPunicao) ...[
                    const SizedBox(height: T20Space.sm),
                    T20SurfaceCard(
                      superficieAlt: true,
                      child: Row(
                        children: [
                          Icon(Icons.block, color: scheme.error, size: 18),
                          const SizedBox(width: T20Space.sm),
                          Expanded(
                            child: Text(
                              'Punição Divina ativa: recuperação e gasto de PM estão bloqueados até cumprir penitência.',
                              style: tt.bodySmall?.copyWith(
                                color: scheme.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: T20Space.md),
                  Wrap(
                    spacing: T20Space.xs,
                    runSpacing: T20Space.xs,
                    children: [
                      for (final d in const [-10, -5, -1, 1, 5, 10])
                        ActionChip(
                          label: Text(d > 0 ? '+$d' : '$d'),
                          onPressed: bloqueadoPorPunicao
                              ? null
                              : () {
                                  Navigator.of(ctx).pop();
                                  onAplicarDelta(d);
                                },
                        ),
                    ],
                  ),
                  const SizedBox(height: T20Space.md),
                  TextField(
                    controller: ctrl,
                    enabled: !bloqueadoPorPunicao,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Quantidade',
                      hintText: 'Ex.: 8',
                    ),
                    onSubmitted: (_) => aplicarEntrada(-1),
                  ),
                  const SizedBox(height: T20Space.sm),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: bloqueadoPorPunicao
                              ? null
                              : () => aplicarEntrada(-1),
                          child: Text(rotuloReducao),
                        ),
                      ),
                      const SizedBox(width: T20Space.sm),
                      Expanded(
                        child: FilledButton(
                          onPressed: bloqueadoPorPunicao
                              ? null
                              : () => aplicarEntrada(1),
                          child: Text(rotuloAumento),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: T20Space.md),
                  T20SurfaceCard(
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
                                    'Pontos temporários',
                                    style: tt.titleSmall,
                                  ),
                                  Text(
                                    'Gastos primeiro; somem no fim do dia.',
                                    style: tt.bodySmall?.copyWith(
                                      color: tokens.textoSuave,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Diminuir pontos temporários',
                                  onPressed: bloqueadoPorPunicao || temporario <= 0
                                      ? null
                                      : () {
                                          setSheetState(() => temporario -= 1);
                                          onDefinirTemporario(temporario);
                                        },
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                                Text('$temporario', style: tt.titleMedium),
                                IconButton(
                                  tooltip: 'Aumentar pontos temporários',
                                  onPressed: bloqueadoPorPunicao
                                      ? null
                                      : () {
                                          setSheetState(() => temporario += 1);
                                          onDefinirTemporario(temporario);
                                        },
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (temporario > 0)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                setSheetState(() => temporario = 0);
                                onDefinirTemporario(0);
                              },
                              child: const Text('Zerar temporários'),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: T20Space.sm),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: T20Space.sm),
                    leading: Icon(Icons.info_outline, color: tokens.destaque),
                    title: Text(
                      'Composição do máximo (${valorMax.total})',
                      style: tt.titleSmall,
                    ),
                    children: [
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
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Ajuste manual no máximo', style: tt.titleSmall),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Diminuir máximo manual',
                                onPressed: () {
                                  setSheetState(() => bonusManual -= 1);
                                  onDefinirBonusManualMax(bonusManual);
                                },
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text(
                                bonusManual >= 0
                                    ? '+$bonusManual'
                                    : '$bonusManual',
                                style: tt.titleMedium,
                              ),
                              IconButton(
                                tooltip: 'Aumentar máximo manual',
                                onPressed: () {
                                  setSheetState(() => bonusManual += 1);
                                  onDefinirBonusManualMax(bonusManual);
                                },
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  ).whenComplete(ctrl.dispose);
}

/// Abre o bottom sheet com as 4 condições oficiais de descanso T20 JdA + restauração 100%.
void mostrarModalDescanso(
  BuildContext context, {
  required int nivelTotal,
  required bool temTemporarios,
  required bool punicaoDivinaAtiva,
  required Future<void> Function(CondicaoDescanso condicao) onDescansar,
}) {
  final tt = Theme.of(context).textTheme;
  final tokens = context.t20;
  final scheme = Theme.of(context).colorScheme;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(T20Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Descanso (Tormenta 20)', style: tt.headlineSmall),
            const SizedBox(height: T20Space.xs),
            Text(
              'Nível $nivelTotal: recuperação aplicada a PV e PM sem ultrapassar o máximo.',
              style: tt.bodySmall?.copyWith(color: tokens.textoSuave),
            ),
            if (temTemporarios) ...[
              const SizedBox(height: T20Space.sm),
              T20SurfaceCard(
                superficieAlt: true,
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: tokens.aviso),
                    const SizedBox(width: T20Space.sm),
                    Expanded(
                      child: Text(
                        'PV e PM temporários serão zerados ao descansar.',
                        style: tt.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (punicaoDivinaAtiva) ...[
              const SizedBox(height: T20Space.sm),
              T20SurfaceCard(
                superficieAlt: true,
                child: Row(
                  children: [
                    Icon(Icons.block, size: 18, color: scheme.error),
                    const SizedBox(width: T20Space.sm),
                    Expanded(
                      child: Text(
                        'Punição Divina ativa: apenas PV será recuperado; PM permanece 0.',
                        style: tt.bodySmall?.copyWith(color: scheme.error),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: T20Space.md),
            for (final condicao in CondicaoDescanso.values) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: T20Space.sm),
                child: T20SurfaceCard(
                  enfase: condicao == CondicaoDescanso.normal,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onDescansar(condicao);
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(condicao.rotulo, style: tt.titleMedium),
                            Text(
                              condicao.descricaoRegra,
                              style: tt.bodySmall?.copyWith(
                                color: tokens.textoSuave,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: T20Space.sm),
                      _badgeGanhoDescanso(
                        condicao: condicao,
                        nivelTotal: nivelTotal,
                        punicaoDivinaAtiva: punicaoDivinaAtiva,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

Widget _badgeGanhoDescanso({
  required CondicaoDescanso condicao,
  required int nivelTotal,
  required bool punicaoDivinaAtiva,
}) {
  if (condicao == CondicaoDescanso.completo) {
    return const T20Badge(texto: '100%', tom: T20BadgeTom.sucesso);
  }
  final rec = VitalResourcesService.calcularRecuperacaoBase(
    nivelTotal,
    condicao,
  );
  final texto = punicaoDivinaAtiva ? '+$rec PV · 0 PM' : '+$rec PV/PM';
  return T20Badge(
    texto: texto,
    tom: rec > 0 ? T20BadgeTom.destaque : T20BadgeTom.neutro,
  );
}

/// Diálogo de confirmação para aplicar ou revogar Punição Divina.
Future<void> mostrarDialogoPunicaoDivina(
  BuildContext context, {
  required String nomeDivindade,
  required bool punicaoAtiva,
  required Future<void> Function() onConfirmar,
}) async {
  final confirmar = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        punicaoAtiva ? 'Revogar Punição Divina' : 'Aplicar Punição Divina',
      ),
      content: Text(
        punicaoAtiva
            ? 'O personagem cumpriu a penitência exigida por $nomeDivindade?\n\nAo confirmar, volta a recuperar PM normalmente e reativa seus poderes concedidos.'
            : 'Violação de Obrigações & Restrições perante $nomeDivindade:\n\n• Todos os PM atuais e temporários são zerados.\n• Recuperação de PM fica bloqueada.\n• Poderes concedidos ficam suspensos até a penitência.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(punicaoAtiva ? 'Revogar' : 'Aplicar'),
        ),
      ],
    ),
  );

  if (confirmar == true) {
    await onConfirmar();
  }
}
