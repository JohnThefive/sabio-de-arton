import 'package:flutter/material.dart';

import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';
import 'seletores_t20_modals.dart';

/// Etapa 7 — Equipamento inicial guiado por proficiências da classe + T$ (4d6, até 3 rolagens).
class EtapaEquipamento extends StatelessWidget {
  const EtapaEquipamento({super.key, required this.state, required this.cubit});

  final WizardState state;
  final WizardCubit cubit;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;
    final calc = state.calculada;

    final armasSimples = state.armasSimplesDisponiveis;
    final armasMarciais = state.armas
        .where((a) => a.category.toLowerCase() == 'marciais')
        .toList(growable: false);

    // No nível 1 T20 JdA: armaduras leves iniciais (sem Couraça de T$ 500) ou Brunea (se proficiente em pesadas).
    final armadurasIniciais = state.armaduras.where((a) {
      if (!state.proficienciaArmadurasLeves) return false;
      if (a.category.toLowerCase() == 'leve' && a.id != 'couraca') return true;
      return state.proficienciaArmadurasPesadas && a.id == 'brunea';
    }).toList(growable: false);

    final armaSimples = state.rascunho.armasIds
        .map((id) => armasSimples.where((a) => a.id == id).firstOrNull)
        .nonNulls
        .firstOrNull;
    final armaMarcial = state.rascunho.armasIds
        .map((id) => armasMarciais.where((a) => a.id == id).firstOrNull)
        .nonNulls
        .firstOrNull;
    final armadura = armadurasIniciais
        .where((a) => a.id == state.rascunho.armaduraId)
        .firstOrNull;
    final escudo = state.escudos
        .where((e) => e.id == state.rascunho.escudoId)
        .firstOrNull;

    var indiceSlot = 1;
    final slots = <Widget>[
      T20Secao(
        titulo: '${indiceSlot++}. Arma simples inicial',
        child: T20SlotEscolhaCard(
          rotulo: state.rascunho.racaId == 'kliren'
              ? 'Gratuita • Vanguardista: proficiência em armas de fogo'
              : 'Gratuita para todas as classes',
          titulo: armaSimples?.name ?? 'Toque para escolher uma arma simples',
          badgeTexto: armaSimples == null ? null : _resumoCurtoArma(armaSimples),
          descricao: armaSimples == null ? null : _descricaoSlotArma(armaSimples),
          selecionado: armaSimples != null,
          onTap: () async {
            final escolhida = await _abrirSeletorArma(
              context,
              titulo: 'Escolher arma simples',
              armas: armasSimples,
              atualId: armaSimples?.id,
            );
            if (escolhida == null) return;
            await cubit.selecionarArmaPorCategoria(
              'simples',
              escolhida.isEmpty ? null : escolhida,
            );
          },
        ),
      ),
      if (state.proficienciaArmasMarciais)
        T20Secao(
          titulo: '${indiceSlot++}. Arma marcial inicial',
          child: T20SlotEscolhaCard(
            rotulo: 'Concedida pela proficiência da classe',
            titulo:
                armaMarcial?.name ?? 'Toque para escolher uma arma marcial',
            badgeTexto:
                armaMarcial == null ? null : _resumoCurtoArma(armaMarcial),
            descricao:
                armaMarcial == null ? null : _descricaoSlotArma(armaMarcial),
            selecionado: armaMarcial != null,
            onTap: () async {
              final escolhida = await _abrirSeletorArma(
                context,
                titulo: 'Escolher arma marcial',
                armas: armasMarciais,
                atualId: armaMarcial?.id,
              );
              if (escolhida == null) return;
              await cubit.selecionarArmaPorCategoria(
                'marciais',
                escolhida.isEmpty ? null : escolhida,
              );
            },
          ),
        ),
      if (state.rascunho.racaId == 'golem')
        T20Secao(
          titulo: '${indiceSlot++}. Armadura (Chassi de Golem)',
          child: T20SurfaceCard(
            superficieAlt: true,
            child: Text(
              'Golens não vestem armaduras comuns. Seu Chassi já concede +2 na Defesa e penalidade de armadura -2.',
              style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
            ),
          ),
        )
      else if (state.proficienciaArmadurasLeves)
        T20Secao(
          titulo: '${indiceSlot++}. Armadura inicial',
          child: T20SlotEscolhaCard(
            rotulo: state.proficienciaArmadurasPesadas
                ? 'Armadura leve ou Brunea'
                : 'Armadura leve inicial gratuita',
            titulo: armadura?.name ?? 'Toque para escolher uma armadura',
            badgeTexto: armadura == null
                ? null
                : '+${armadura.defenseBonus} Def • Pen. ${armadura.armorPenalty}',
            descricao: armadura == null
                ? null
                : _juntarDetalhes([
                    if (armadura.etiquetas.isNotEmpty)
                      armadura.etiquetas.join(' • '),
                    armadura.description,
                  ]),
            selecionado: armadura != null,
            onTap: () async {
              final escolhida = await _abrirSeletorProtecao<ArmaduraEntry>(
                context,
                titulo: 'Escolher armadura inicial',
                itens: armadurasIniciais,
                atualId: armadura?.id,
                idDe: (a) => a.id,
                nomeDe: (a) => a.name,
                defesaDe: (a) => a.defenseBonus,
                penalidadeDe: (a) => a.armorPenalty,
                pesoDe: (a) => a.weight,
                etiquetasDe: (a) => [
                  a.isHeavy ? 'Pesada' : 'Leve',
                  ...a.etiquetas,
                ],
                descricaoDe: (a) => a.description,
              );
              if (escolhida == null) return;
              await cubit.selecionarArmadura(
                escolhida.isEmpty ? null : escolhida,
              );
            },
          ),
        ),
      if (state.proficienciaEscudos)
        T20Secao(
          titulo: '${indiceSlot++}. Escudo (opcional)',
          child: T20SlotEscolhaCard(
            rotulo: 'Proficiência com escudos da classe',
            titulo: escudo?.name ?? 'Toque para escolher um escudo',
            badgeTexto: escudo == null
                ? null
                : '+${escudo.defenseBonus} Def • Pen. ${escudo.armorPenalty}',
            descricao: escudo == null
                ? null
                : _juntarDetalhes([
                    if (escudo.etiquetas.isNotEmpty)
                      escudo.etiquetas.join(' • '),
                    escudo.description,
                  ]),
            selecionado: escudo != null,
            onTap: () async {
              final escolhido = await _abrirSeletorProtecao<EscudoEntry>(
                context,
                titulo: 'Escolher escudo',
                itens: state.escudos,
                atualId: escudo?.id,
                idDe: (e) => e.id,
                nomeDe: (e) => e.name,
                defesaDe: (e) => e.defenseBonus,
                penalidadeDe: (e) => e.armorPenalty,
                pesoDe: (e) => e.weight,
                etiquetasDe: (e) => e.etiquetas,
                descricaoDe: (e) => e.description,
              );
              if (escolhido == null) return;
              await cubit.selecionarEscudo(
                escolhido.isEmpty ? null : escolhido,
              );
            },
          ),
        ),
    ];

    final rolagens = state.rolagensTibares;
    final podeRolar = rolagens < WizardState.maxRolagensTibares;
    final ultimaChance = rolagens == WizardState.maxRolagensTibares - 1;
    final avisoTibares = switch (rolagens) {
      0 => 'Role 4d6 para definir seus tibares iniciais (até 3 tentativas).',
      1 => 'Não gostou do resultado? Você ainda tem 2 tentativas.',
      2 => 'Não gostou do resultado? Última vez!',
      _ => 'Limite de 3 rolagens atingido.',
    };
    final rotuloBotaoTibares = switch (rolagens) {
      0 => 'Rolar 4d6 T\$',
      1 => 'Rolar novamente (2/3)',
      2 => 'Última rolagem (3/3)',
      _ => 'Rolagens esgotadas',
    };

    final itensOrigem = (state.origemSelecionada?.items ?? const [])
        .map(_formatarItemOrigem)
        .where((s) => s.isNotEmpty)
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        // HUD ao vivo
        T20SurfaceCard(
          enfase: true,
          child: Row(
            children: [
              _HudMetrica(
                rotulo: 'Defesa',
                valor: '${calc?.defesa.total ?? 10}',
              ),
              _HudMetrica(
                rotulo: 'Pen. Armadura',
                valor: '${calc?.penalidadeArmaduraTotal ?? 0}',
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Tibares',
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.textoSuave,
                      ),
                    ),
                    Text(
                      'T\$ ${state.rascunho.tibares}',
                      style: textTheme.headlineMedium?.copyWith(
                        color: tokens.destaque,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (final slot in slots) ...[
          const SizedBox(height: T20Space.lg),
          slot,
        ],
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo:
              'Dinheiro inicial (4d6 T\$ • $rolagens/${WizardState.maxRolagensTibares})',
          child: T20SurfaceCard(
            enfase: ultimaChance,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'T\$ ${state.rascunho.tibares}',
                            style: textTheme.titleLarge?.copyWith(
                              color: tokens.destaque,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: T20Space.xs),
                          Text(
                            avisoTibares,
                            style: textTheme.bodySmall?.copyWith(
                              color: ultimaChance
                                  ? cs.error
                                  : tokens.textoSuave,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: T20Space.sm),
                    FilledButton.icon(
                      onPressed: podeRolar ? () => cubit.rolarTibares4d6() : null,
                      icon: const Icon(Icons.casino_outlined, size: 18),
                      label: Text(rotuloBotaoTibares),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo: 'Kit do aventureiro (incluso)',
          child: Wrap(
            spacing: T20Space.xs,
            runSpacing: T20Space.xs,
            children: [
              const T20Badge(texto: 'Mochila'),
              const T20Badge(texto: 'Saco de dormir'),
              const T20Badge(texto: 'Traje de viajante'),
              ...itensOrigem.map(
                (texto) => T20Badge(
                  texto: texto,
                  tom: T20BadgeTom.destaque,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _resumoCurtoArma(ArmaEntry a) {
  final dano = a.damage ?? '-';
  final crit = a.critical ?? '';
  return crit.isEmpty ? dano : '$dano • $crit';
}

String _descricaoSlotArma(ArmaEntry a) {
  final partes = <String>[
    if (a.damageType != null && a.damageType!.isNotEmpty)
      'Tipo: ${a.damageType}',
    if (a.range != null && a.range!.isNotEmpty) 'Alcance: ${a.range}',
    if (a.etiquetasCombate.isNotEmpty) a.etiquetasCombate.join(' • '),
  ];
  return _juntarDetalhes([partes.join(' | '), a.description]);
}

String _juntarDetalhes(List<String> partes) =>
    partes.where((p) => p.trim().isNotEmpty).join('\n');

String _formatarItemOrigem(dynamic it) {
  if (it is Map) {
    final direto =
        (it['text'] ?? it['name'] ?? it['item'] ?? it['id'] ?? '').toString();
    if (direto.trim().isNotEmpty) return direto.trim();
    if (it['options'] is List) {
      return (it['options'] as List).map((e) => e.toString()).join(' ou ');
    }
    return '';
  }
  return it.toString().trim();
}

String _formatarEspacos(double? w) {
  if (w == null) return '-';
  final inteiro = w == w.roundToDouble();
  final txt = inteiro ? '${w.toInt()}' : '$w';
  return '$txt esp.';
}

/// Retorna `null` se cancelou, `''` se removeu seleção, ou o `id` da arma escolhida.
Future<String?> _abrirSeletorArma(
  BuildContext context, {
  required String titulo,
  required List<ArmaEntry> armas,
  required String? atualId,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SheetSeletorArma(
      titulo: titulo,
      armas: armas,
      atualId: atualId,
    ),
  );
}

class _SheetSeletorArma extends StatefulWidget {
  const _SheetSeletorArma({
    required this.titulo,
    required this.armas,
    required this.atualId,
  });

  final String titulo;
  final List<ArmaEntry> armas;
  final String? atualId;

  @override
  State<_SheetSeletorArma> createState() => _SheetSeletorArmaState();
}

class _SheetSeletorArmaState extends State<_SheetSeletorArma> {
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;
    final q = _busca.trim().toLowerCase();

    final filtradas = widget.armas.where((a) {
      if (q.isEmpty) return true;
      return a.name.toLowerCase().contains(q) ||
          (a.damageType?.toLowerCase().contains(q) ?? false) ||
          a.description.toLowerCase().contains(q) ||
          a.etiquetasCombate.any((e) => e.toLowerCase().contains(q));
    }).toList(growable: false);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      maxChildSize: 0.94,
      builder: (_, controller) => SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                T20Space.lg,
                T20Space.lg,
                T20Space.lg,
                T20Space.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(widget.titulo, style: textTheme.titleLarge),
                      ),
                      if (widget.atualId != null)
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(''),
                          child: const Text('Remover'),
                        ),
                    ],
                  ),
                  const SizedBox(height: T20Space.sm),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar por nome, tipo ou característica...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setState(() => _busca = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: controller,
                padding: const EdgeInsets.all(T20Space.lg),
                itemCount: filtradas.length,
                separatorBuilder: (_, _) => const SizedBox(height: T20Space.sm),
                itemBuilder: (context, i) {
                  final a = filtradas[i];
                  final sel = a.id == widget.atualId;
                  return T20SurfaceCard(
                    enfase: sel,
                    onTap: () => Navigator.of(context).pop(a.id),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                a.name,
                                style: textTheme.titleSmall?.copyWith(
                                  color: sel ? cs.primary : tokens.destaque,
                                ),
                              ),
                            ),
                            if (a.price != null)
                              Text(
                                'T\$ ${a.price}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: tokens.textoSuave,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: T20Space.xs),
                        Wrap(
                          spacing: T20Space.xs,
                          runSpacing: T20Space.xs,
                          children: [
                            if (a.damage != null)
                              T20Badge(
                                texto: a.damageType == null
                                    ? a.damage!
                                    : '${a.damage} ${a.damageType}',
                                tom: T20BadgeTom.destaque,
                              ),
                            if (a.critical != null && a.critical!.isNotEmpty)
                              T20Badge(
                                texto: 'Crít. ${a.critical}',
                                tom: T20BadgeTom.aviso,
                              ),
                            if (a.range != null && a.range!.isNotEmpty)
                              T20Badge(
                                texto: 'Alcance: ${a.range}',
                                tom: T20BadgeTom.neutro,
                              ),
                            T20Badge(
                              texto: _formatarEspacos(a.weight),
                              tom: T20BadgeTom.neutro,
                            ),
                            ...a.etiquetasCombate.map(
                              (tag) => T20Badge(
                                texto: tag,
                                tom: T20BadgeTom.magia,
                              ),
                            ),
                          ],
                        ),
                        if (a.description.isNotEmpty) ...[
                          const SizedBox(height: T20Space.xs),
                          Text(
                            a.description,
                            style: textTheme.bodySmall?.copyWith(
                              color: tokens.textoSuave,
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
        ),
      ),
    );
  }
}

/// Seletor reutilizável para armaduras e escudos.
Future<String?> _abrirSeletorProtecao<T>(
  BuildContext context, {
  required String titulo,
  required List<T> itens,
  required String? atualId,
  required String Function(T) idDe,
  required String Function(T) nomeDe,
  required int Function(T) defesaDe,
  required int Function(T) penalidadeDe,
  required double? Function(T) pesoDe,
  required List<String> Function(T) etiquetasDe,
  required String Function(T) descricaoDe,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (sheetCtx) {
      final cs = Theme.of(sheetCtx).colorScheme;
      final tokens = sheetCtx.t20;
      final textTheme = Theme.of(sheetCtx).textTheme;

      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, controller) => SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  T20Space.lg,
                  T20Space.lg,
                  T20Space.lg,
                  T20Space.sm,
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(titulo, style: textTheme.titleLarge)),
                    if (atualId != null)
                      TextButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(''),
                        child: const Text('Remover'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: controller,
                  padding: const EdgeInsets.all(T20Space.lg),
                  itemCount: itens.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: T20Space.sm),
                  itemBuilder: (context, i) {
                    final item = itens[i];
                    final id = idDe(item);
                    final sel = id == atualId;
                    final pen = penalidadeDe(item);
                    final desc = descricaoDe(item);

                    return T20SurfaceCard(
                      enfase: sel,
                      onTap: () => Navigator.of(sheetCtx).pop(id),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nomeDe(item),
                            style: textTheme.titleSmall?.copyWith(
                              color: sel ? cs.primary : tokens.destaque,
                            ),
                          ),
                          const SizedBox(height: T20Space.xs),
                          Wrap(
                            spacing: T20Space.xs,
                            runSpacing: T20Space.xs,
                            children: [
                              T20Badge(
                                texto: '+${defesaDe(item)} Defesa',
                                tom: T20BadgeTom.sucesso,
                              ),
                              T20Badge(
                                texto: 'Pen. $pen',
                                tom: pen < 0
                                    ? T20BadgeTom.aviso
                                    : T20BadgeTom.neutro,
                              ),
                              T20Badge(
                                texto: _formatarEspacos(pesoDe(item)),
                                tom: T20BadgeTom.neutro,
                              ),
                              ...etiquetasDe(item).map(
                                (tag) => T20Badge(
                                  texto: tag,
                                  tom: T20BadgeTom.destaque,
                                ),
                              ),
                            ],
                          ),
                          if (desc.isNotEmpty) ...[
                            const SizedBox(height: T20Space.xs),
                            Text(
                              desc,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.textoSuave,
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
          ),
        ),
      );
    },
  );
}

class _HudMetrica extends StatelessWidget {
  const _HudMetrica({required this.rotulo, required this.valor});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: T20Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: context.t20.textoSuave),
          ),
          Text(
            valor,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}
