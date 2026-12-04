import 'package:flutter/material.dart';

import '../../../core/rules/condition_engine.dart';
import '../../../core/rules/models/calculo_models.dart';
import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../ficha_cubit.dart';

const List<(String id, String nome)> _materiaisEspeciais = [
  ('aco_rubi', 'Aço-Rubi'),
  ('adamante', 'Adamante'),
  ('gelo_eterno', 'Gelo Eterno'),
  ('madeira_tollon', 'Madeira Tollon'),
  ('materia_vermelha', 'Matéria Vermelha'),
  ('mitral', 'Mitral'),
];

String _nomeMaterial(String? id) =>
    _materiaisEspeciais.where((m) => m.$1 == id).firstOrNull?.$2 ??
    (id ?? '');

String _formatarPeso(double v) =>
    v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);

/// Seção unificada de Armas, Proteções, Mochila/Itens e Riqueza (TC / T$ / TO).
class SecaoInventario extends StatelessWidget {
  const SecaoInventario({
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
    final tt = Theme.of(context).textTheme;
    final tokens = context.t20;
    final f = state.ficha;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Armas & Proteções
        T20Secao(
          titulo: 'Armas & Proteções',
          subtitulo:
              'Carga ${_formatarPeso(calc.cargaAtual)} / ${calc.cargaMaxima.total} esp.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: T20Space.xs,
                runSpacing: T20Space.xs,
                children: [
                  if (calc.sobrecarregadoPorCarga)
                    const T20Badge(
                      icone: Icons.warning_amber_rounded,
                      texto: 'Sobrecarregado (-5 pen., -3m)',
                      tom: T20BadgeTom.erro,
                    ),
                  OutlinedButton.icon(
                    onPressed: () => _mostrarSeletorArmadura(context, cubit),
                    icon: const Icon(Icons.shield_outlined, size: 18),
                    label: Text(
                      state.armaduraEquipada == null
                          ? 'Armadura'
                          : 'Trocar armadura',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _mostrarSeletorEscudo(context, cubit),
                    icon: const Icon(Icons.security_outlined, size: 18),
                    label: Text(
                      state.escudoEquipado == null
                          ? 'Escudo'
                          : 'Trocar escudo',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _mostrarCatalogoArmas(context, cubit),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Arma'),
                  ),
                ],
              ),
              const SizedBox(height: T20Space.sm),
              if (state.armaduraEquipada != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => _mostrarSheetMelhorias(
                    context,
                    titulo: state.armaduraEquipada!.name,
                    categoriaMelhoria: 'armadura',
                    aceitaMaterial: true,
                    melhoriasIniciais: f.armaduraMelhorias,
                    materialInicial: f.armaduraMaterial,
                    todasMelhorias: state.todasMelhoriasCatalogo,
                    onSalvar: (mel, mat) => cubit.selecionarArmadura(
                      f.armaduraId,
                      melhorias: mel,
                      material: mat,
                      limparMaterial: mat == null,
                    ),
                    onTrocar: () => _mostrarSeletorArmadura(context, cubit),
                    onRemover: () => cubit.selecionarArmadura(null),
                  ),
                  title: Text(state.armaduraEquipada!.name),
                  subtitle: Text(
                    [
                      'Defesa +${state.armaduraEquipada!.defenseBonus}',
                      'Pen. ${state.armaduraEquipada!.armorPenalty}',
                      ...f.armaduraMelhorias,
                      if (f.armaduraMaterial != null)
                        _nomeMaterial(f.armaduraMaterial),
                    ].join(' • '),
                  ),
                  trailing: const Icon(Icons.tune),
                ),
              if (state.escudoEquipado != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => _mostrarSheetMelhorias(
                    context,
                    titulo: state.escudoEquipado!.name,
                    categoriaMelhoria: 'escudo',
                    aceitaMaterial: true,
                    melhoriasIniciais: f.escudoMelhorias,
                    materialInicial: f.escudoMaterial,
                    todasMelhorias: state.todasMelhoriasCatalogo,
                    onSalvar: (mel, mat) => cubit.selecionarEscudo(
                      f.escudoId,
                      melhorias: mel,
                      material: mat,
                      limparMaterial: mat == null,
                    ),
                    onTrocar: () => _mostrarSeletorEscudo(context, cubit),
                    onRemover: () => cubit.selecionarEscudo(null),
                  ),
                  title: Text(state.escudoEquipado!.name),
                  subtitle: Text(
                    [
                      'Defesa +${state.escudoEquipado!.defenseBonus}',
                      'Pen. ${state.escudoEquipado!.armorPenalty}',
                      ...f.escudoMelhorias,
                      if (f.escudoMaterial != null)
                        _nomeMaterial(f.escudoMaterial),
                    ].join(' • '),
                  ),
                  trailing: const Icon(Icons.tune),
                ),
              for (var i = 0; i < f.armas.length; i++)
                Builder(
                  builder: (_) {
                    final item = f.armas[i];
                    final arma = state.armasEquipadas
                        .where((a) => a.id == item.id)
                        .firstOrNull;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: () => _mostrarSheetMelhorias(
                        context,
                        titulo: arma?.name ?? item.id,
                        categoriaMelhoria: 'arma',
                        aceitaMaterial: true,
                        melhoriasIniciais: item.melhorias,
                        materialInicial: item.materialEspecial,
                        todasMelhorias: state.todasMelhoriasCatalogo,
                        onSalvar: (mel, mat) => cubit.atualizarMelhoriasArma(
                          i,
                          mel,
                          material: mat,
                        ),
                        onRemover: () => cubit.removerArma(i),
                      ),
                      title: Text(arma?.name ?? item.id),
                      subtitle: Text(
                        [
                          '${arma?.damage ?? "-"} (${arma?.critical ?? "x2"})',
                          ...item.melhorias,
                          if (item.materialEspecial != null)
                            _nomeMaterial(item.materialEspecial),
                        ].join(' • '),
                      ),
                      trailing: FilterChip(
                        label: Text(item.equipado ? 'Equipada' : 'Guardada'),
                        selected: item.equipado,
                        onSelected: (_) => cubit.alternarEquipadoArma(i),
                      ),
                    );
                  },
                ),
              if (state.armaduraEquipada == null &&
                  state.escudoEquipado == null &&
                  f.armas.isEmpty)
                Text('Nenhuma arma ou armadura equipada.', style: tt.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: T20Space.lg),

        // 2. Mochila & Itens
        T20Secao(
          titulo: 'Mochila & Itens (${f.itens.length})',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  T20Badge(
                    texto: '${calc.itensVestidosCount}/4 vestidos',
                    tom: calc.itensVestidosCount > 4
                        ? T20BadgeTom.aviso
                        : T20BadgeTom.neutro,
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _mostrarCatalogoItens(context, cubit),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Item'),
                  ),
                ],
              ),
              const SizedBox(height: T20Space.sm),
              if (f.itens.isEmpty)
                Text('Nenhum item registrado.', style: tt.bodySmall)
              else
                for (var i = 0; i < f.itens.length; i++)
                  Builder(
                    builder: (_) {
                      final item = f.itens[i];
                      final entry = state.itensCatalogo[item.id];
                      final cat = entry?.category ?? 'aventura';
                      final podeMelhoria = const {
                        'vestuario',
                        'esoterico',
                        'ferramenta',
                      }.contains(cat);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(entry?.name ?? item.id),
                        subtitle: Text(
                          [
                            item.equipado ? 'Equipado' : 'Na mochila',
                            if (entry?.weight != null)
                              '${_formatarPeso(entry!.weight! * item.quantidade)} esp.',
                            ...item.melhorias,
                            if (item.materialEspecial != null)
                              _nomeMaterial(item.materialEspecial),
                          ].join(' • '),
                          style: tt.bodySmall,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (podeMelhoria)
                              IconButton(
                                tooltip: 'Melhorias do item',
                                onPressed: () => _mostrarSheetMelhorias(
                                  context,
                                  titulo: entry?.name ?? item.id,
                                  categoriaMelhoria: cat,
                                  aceitaMaterial: cat == 'esoterico',
                                  melhoriasIniciais: item.melhorias,
                                  materialInicial: item.materialEspecial,
                                  todasMelhorias: state.todasMelhoriasCatalogo,
                                  onSalvar: (mel, mat) =>
                                      cubit.atualizarMelhoriasItem(
                                    i,
                                    mel,
                                    material: mat,
                                  ),
                                  onRemover: () => cubit.removerItem(i),
                                ),
                                icon: const Icon(Icons.tune),
                              ),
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

        // 3. Riqueza (TC / T$ / TO)
        T20SurfaceCard(
          onTap: () => _editarMoedas(context, state, cubit),
          semanticLabel: 'Editar moedas TC, T\$ e TO',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tibares', style: tt.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    'Total equiv.: T\$ ${_formatarPeso(f.totalEmTibares)}',
                    style: tt.bodySmall?.copyWith(color: tokens.textoSuave),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    '${f.tibaresOuro} TO • ${f.tibares} T\$ • ${f.tibaresCobre} TC',
                    style: tt.titleSmall?.copyWith(color: tokens.destaque),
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

void _mostrarSeletorArmadura(BuildContext context, FichaCubit cubit) {
  final armaduras = cubit.state.todasArmadurasCatalogo;
  final atual = cubit.state.ficha.armaduraId;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(T20Space.lg),
          children: [
            Text('Selecionar armadura', style: Theme.of(ctx).textTheme.headlineSmall),
            const SizedBox(height: T20Space.sm),
            ListTile(
              title: const Text('Sem armadura'),
              selected: atual == null,
              onTap: () {
                Navigator.of(ctx).pop();
                cubit.selecionarArmadura(null);
              },
            ),
            for (final a in armaduras)
              ListTile(
                title: Text(a.name),
                subtitle: Text(
                  '${_capitalizarTexto(a.category)} • Defesa +${a.defenseBonus} • Pen. ${a.armorPenalty} • ${a.weight ?? 2} esp.',
                ),
                selected: atual == a.id,
                onTap: () {
                  Navigator.of(ctx).pop();
                  cubit.selecionarArmadura(a.id);
                },
              ),
          ],
        ),
      ),
    ),
  );
}

void _mostrarSeletorEscudo(BuildContext context, FichaCubit cubit) {
  final escudos = cubit.state.todosEscudosCatalogo;
  final atual = cubit.state.ficha.escudoId;
  showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(T20Space.lg),
        children: [
          Text('Selecionar escudo', style: Theme.of(ctx).textTheme.headlineSmall),
          const SizedBox(height: T20Space.sm),
          ListTile(
            title: const Text('Sem escudo'),
            selected: atual == null,
            onTap: () {
              Navigator.of(ctx).pop();
              cubit.selecionarEscudo(null);
            },
          ),
          for (final e in escudos)
            ListTile(
              title: Text(e.name),
              subtitle: Text(
                'Defesa +${e.defenseBonus} • Pen. ${e.armorPenalty} • ${e.weight ?? 1} esp.',
              ),
              selected: atual == e.id,
              onTap: () {
                Navigator.of(ctx).pop();
                cubit.selecionarEscudo(e.id);
              },
            ),
        ],
      ),
    ),
  );
}

void _mostrarCatalogoArmas(BuildContext context, FichaCubit cubit) {
  var busca = '';
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setSheetState) {
        final armas = cubit.state.todasArmasCatalogo.where((a) {
          if (busca.trim().isEmpty) return true;
          return ConditionEngine.normalizarBusca(a.name)
              .contains(ConditionEngine.normalizarBusca(busca));
        }).toList();
        return SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            maxChildSize: 0.92,
            builder: (_, ctrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(T20Space.lg),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar arma...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setSheetState(() => busca = v),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: ctrl,
                    padding: const EdgeInsets.symmetric(horizontal: T20Space.lg),
                    itemCount: armas.length,
                    itemBuilder: (_, i) {
                      final a = armas[i];
                      return ListTile(
                        title: Text(a.name),
                        subtitle: Text(
                          '${_capitalizarTexto(a.category)} • ${a.damage ?? '-'} (${a.critical ?? 'x2'}) • ${a.weight ?? 1} esp.',
                        ),
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap: () {
                          Navigator.of(ctx).pop();
                          cubit.adicionarArma(a.id);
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

void _mostrarCatalogoItens(BuildContext context, FichaCubit cubit) {
  var busca = '';
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setSheetState) {
        final itens = cubit.state.itensCatalogo.values.where((item) {
          if (busca.trim().isEmpty) return true;
          return ConditionEngine.normalizarBusca(item.name)
              .contains(ConditionEngine.normalizarBusca(busca));
        }).toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        return SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            maxChildSize: 0.92,
            builder: (_, ctrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(T20Space.lg),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar item...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setSheetState(() => busca = v),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: ctrl,
                    padding: const EdgeInsets.symmetric(horizontal: T20Space.lg),
                    itemCount: itens.length,
                    itemBuilder: (_, i) {
                      final item = itens[i];
                      return ListTile(
                        title: Text(item.name),
                        subtitle: Text(
                          '${_capitalizarTexto(item.category ?? 'item')} • ${item.weight ?? 0.5} esp.',
                        ),
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap: () {
                          Navigator.of(ctx).pop();
                          cubit.adicionarItem(item.id);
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

void _mostrarSheetMelhorias(
  BuildContext context, {
  required String titulo,
  required String categoriaMelhoria,
  required bool aceitaMaterial,
  required List<String> melhoriasIniciais,
  required String? materialInicial,
  required List<MelhoriaEntry> todasMelhorias,
  required void Function(List<String> melhorias, String? material) onSalvar,
  VoidCallback? onTrocar,
  VoidCallback? onRemover,
}) {
  final selecionadas = List<String>.from(melhoriasIniciais);
  var material = materialInicial;
  final aplicaveis = todasMelhorias
      .where(
        (m) =>
            m.id != 'material_especial' &&
            m.applicableTo.contains(categoriaMelhoria),
      )
      .toList(growable: false);

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx2, setSheetState) {
        final tt = Theme.of(ctx2).textTheme;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          builder: (_, ctrl) => SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    controller: ctrl,
                    padding: const EdgeInsets.all(T20Space.lg),
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(titulo, style: tt.headlineSmall)),
                          if (onTrocar != null)
                            TextButton(
                              onPressed: () {
                                Navigator.of(ctx).pop();
                                onTrocar();
                              },
                              child: const Text('Trocar'),
                            ),
                          if (onRemover != null)
                            IconButton(
                              tooltip: 'Remover',
                              onPressed: () {
                                Navigator.of(ctx).pop();
                                onRemover();
                              },
                              icon: const Icon(Icons.delete_outline),
                            ),
                        ],
                      ),
                      if (aceitaMaterial) ...[
                        const SizedBox(height: T20Space.md),
                        Text('Material especial', style: tt.titleSmall),
                        const SizedBox(height: T20Space.xs),
                        Wrap(
                          spacing: T20Space.xs,
                          runSpacing: T20Space.xs,
                          children: [
                            ChoiceChip(
                              label: const Text('Padrão'),
                              selected: material == null,
                              onSelected: (_) =>
                                  setSheetState(() => material = null),
                            ),
                            for (final mat in _materiaisEspeciais)
                              ChoiceChip(
                                label: Text(mat.$2),
                                selected: material == mat.$1,
                                onSelected: (_) =>
                                    setSheetState(() => material = mat.$1),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: T20Space.md),
                      Text('Melhorias', style: tt.titleSmall),
                      const SizedBox(height: T20Space.xs),
                      for (final mel in aplicaveis)
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(mel.name),
                          subtitle: Text(mel.description, maxLines: 2),
                          value: selecionadas.contains(mel.id),
                          onChanged: (v) => setSheetState(() {
                            if (v == true) {
                              if (!selecionadas.contains(mel.id)) {
                                selecionadas.add(mel.id);
                              }
                            } else {
                              selecionadas.remove(mel.id);
                            }
                          }),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(T20Space.lg),
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onSalvar(selecionadas, material);
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Aplicar melhorias'),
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

void _editarMoedas(
  BuildContext context,
  FichaState state,
  FichaCubit cubit,
) {
  final toCtrl = TextEditingController(text: '${state.ficha.tibaresOuro}');
  final tsCtrl = TextEditingController(text: '${state.ficha.tibares}');
  final tcCtrl = TextEditingController(text: '${state.ficha.tibaresCobre}');

  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Editar Tibares'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: toCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Tibar de Ouro (TO = 10 T\$)'),
          ),
          const SizedBox(height: T20Space.sm),
          TextField(
            controller: tsCtrl,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Tibar de Prata (T\$)'),
          ),
          const SizedBox(height: T20Space.sm),
          TextField(
            controller: tcCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Tibar de Cobre (TC = 0,1 T\$)'),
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
            cubit.definirMoedas(
              to: int.tryParse(toCtrl.text.trim()) ?? state.ficha.tibaresOuro,
              ts: int.tryParse(tsCtrl.text.trim()) ?? state.ficha.tibares,
              tc: int.tryParse(tcCtrl.text.trim()) ?? state.ficha.tibaresCobre,
            );
            Navigator.of(ctx).pop();
          },
          child: const Text('Salvar'),
        ),
      ],
    ),
  );
}

String _capitalizarTexto(String raw) {
  final limpo = raw.replaceAll('_', ' ').trim();
  if (limpo.isEmpty) return limpo;
  return limpo[0].toUpperCase() + limpo.substring(1);
}
