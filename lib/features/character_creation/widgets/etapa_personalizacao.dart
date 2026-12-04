import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/rules/regras_atributos.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';

const List<String> _alinhamentosT20 = [
  'Leal e Bondoso',
  'Neutro e Bondoso',
  'Caótico e Bondoso',
  'Leal e Neutro',
  'Neutro',
  'Caótico e Neutro',
  'Leal e Maligno',
  'Neutro e Maligno',
  'Caótico e Maligno',
];

/// Etapa 9 — Personalização (foto via image_picker, nome, alinhamento, dados físicos, história e resumo).
class EtapaPersonalizacao extends StatefulWidget {
  const EtapaPersonalizacao({
    super.key,
    required this.state,
    required this.cubit,
  });

  final WizardState state;
  final WizardCubit cubit;

  @override
  State<EtapaPersonalizacao> createState() => _EtapaPersonalizacaoState();
}

class _EtapaPersonalizacaoState extends State<EtapaPersonalizacao> {
  late final TextEditingController _nomeCtrl;
  late final TextEditingController _idadeCtrl;
  late final TextEditingController _pesoCtrl;
  late final TextEditingController _alturaCtrl;
  late final TextEditingController _aparenciaCtrl;

  @override
  void initState() {
    super.initState();
    final r = widget.state.rascunho;
    _nomeCtrl = TextEditingController(text: r.nome);
    _idadeCtrl = TextEditingController(text: r.idade);
    _pesoCtrl = TextEditingController(text: r.peso);
    _alturaCtrl = TextEditingController(text: r.altura);
    _aparenciaCtrl = TextEditingController(text: r.descricaoAparencia);
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _idadeCtrl.dispose();
    _pesoCtrl.dispose();
    _alturaCtrl.dispose();
    _aparenciaCtrl.dispose();
    super.dispose();
  }

  Future<void> _selecionarFoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked != null) {
      await widget.cubit.definirFoto(picked.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;
    final r = widget.state.rascunho;
    final calc = widget.state.calculada;
    final raca = widget.state.racaSelecionada;
    final classe = widget.state.classeSelecionada;
    final origem = widget.state.origemSelecionada;
    final fotoExiste =
        r.caminhoFoto != null && File(r.caminhoFoto!).existsSync();
    final alinhamentoAtual =
        _alinhamentosT20.contains(r.alinhamento) ? r.alinhamento : null;

    final armasEquipadas = r.armasIds
        .map((id) => widget.state.armas.where((a) => a.id == id).firstOrNull)
        .nonNulls
        .toList(growable: false);
    final totalMagias = {
      ...r.magiasConhecidasIds,
      ...r.magiasConcedidasIds,
    }.length;

    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        // 1. Identidade do Herói
        T20SurfaceCard(
          enfase: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeaderCardFinalizacao(
                icone: Icons.badge_outlined,
                cor: cs.primary,
                titulo: 'Identidade do Herói',
                subtitulo: 'Defina nome, retrato e características essenciais',
              ),
              const SizedBox(height: T20Space.lg),
              Center(
                child: Column(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Selecionar retrato do personagem',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(48),
                        onTap: _selecionarFoto,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 88,
                              height: 88,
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
                                  ? Image.file(
                                      File(r.caminhoFoto!),
                                      fit: BoxFit.cover,
                                    )
                                  : Icon(
                                      Icons.person_outline,
                                      color: tokens.textoSuave,
                                      size: 40,
                                    ),
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: cs.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: cs.surface,
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  Icons.camera_alt_outlined,
                                  color: cs.onPrimary,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: T20Space.sm),
                    if (fotoExiste)
                      TextButton(
                        onPressed: widget.cubit.removerFoto,
                        child: const Text('Remover foto'),
                      )
                    else
                      Text(
                        'Toque no ícone da câmera para adicionar uma foto',
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textoSuave,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: T20Space.md),
              TextField(
                controller: _nomeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nome do Herói *',
                  hintText: 'Ex.: Valeros de Valkaria',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                onChanged: widget.cubit.definirNome,
              ),
              const SizedBox(height: T20Space.sm),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _idadeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Idade *',
                        prefixIcon: Icon(Icons.cake_outlined),
                      ),
                      onChanged: widget.cubit.definirIdade,
                    ),
                  ),
                  const SizedBox(width: T20Space.sm),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      initialValue: alinhamentoAtual,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Alinhamento *',
                        prefixIcon: Icon(Icons.balance_outlined),
                      ),
                      items: _alinhamentosT20
                          .map(
                            (al) => DropdownMenuItem(
                              value: al,
                              child: Text(al, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          widget.cubit.definirAlinhamento(val ?? ''),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: T20Space.sm),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pesoCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Peso *',
                        prefixIcon: Icon(Icons.fitness_center_outlined),
                      ),
                      onChanged: widget.cubit.definirPeso,
                    ),
                  ),
                  const SizedBox(width: T20Space.sm),
                  Expanded(
                    child: TextField(
                      controller: _alturaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Altura *',
                        prefixIcon: Icon(Icons.straighten_outlined),
                      ),
                      onChanged: widget.cubit.definirAltura,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: T20Space.sm),
              TextField(
                controller: _aparenciaCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Descrição Física e Personalidade',
                  hintText: 'Traços marcantes, motivações ou passado em Arton...',
                ),
                onChanged: widget.cubit.definirDescricaoAparencia,
              ),
            ],
          ),
        ),
        const SizedBox(height: T20Space.lg),

        // 2. Estatísticas de Combate
        if (calc != null) ...[
          T20SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeaderCardFinalizacao(
                  icone: Icons.shield_outlined,
                  cor: tokens.vitalPv,
                  titulo: 'Estatísticas de Combate',
                  subtitulo:
                      'Valores calculados com base na sua classe e atributos',
                ),
                const SizedBox(height: T20Space.md),
                Row(
                  children: [
                    Expanded(
                      child: _StatFinalTile(
                        icone: Icons.favorite,
                        cor: tokens.vitalPv,
                        rotulo: 'PV TOTAL',
                        valor: '${calc.pvMax.total}',
                        detalhe: 'Inicial + CON',
                      ),
                    ),
                    const SizedBox(width: T20Space.sm),
                    Expanded(
                      child: _StatFinalTile(
                        icone: Icons.auto_awesome,
                        cor: tokens.magia,
                        rotulo: 'PM TOTAL',
                        valor: '${calc.pmMax.total}',
                        detalhe: 'Inicial + Atributo',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: T20Space.sm),
                Row(
                  children: [
                    Expanded(
                      child: _StatFinalTile(
                        icone: Icons.shield,
                        cor: tokens.sucesso,
                        rotulo: 'DEFESA',
                        valor: '${calc.defesa.total}',
                        detalhe: calc.destrezaLimitadaPorArmaduraPesada
                            ? '10 + Armadura Pesada'
                            : '10 + Destreza',
                      ),
                    ),
                    const SizedBox(width: T20Space.sm),
                    Expanded(
                      child: _StatFinalTile(
                        icone: Icons.accessibility_new,
                        cor: tokens.destaque,
                        rotulo: 'TAMANHO',
                        valor: raca?.size ?? 'Médio',
                        detalhe: raca?.name ?? 'Raça não escolhida',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: T20Space.md),
                Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    if (classe != null)
                      T20Badge(
                        texto: classe.name,
                        tom: T20BadgeTom.destaque,
                      ),
                    if (origem != null) T20Badge(texto: origem.name),
                    if (widget.state.divindadeSelecionada != null)
                      T20Badge(
                        texto: widget.state.divindadeSelecionada!.name,
                      ),
                    ...AtributosT20.siglas.map((s) {
                      final v = calc.atributos[s]?.total ?? 0;
                      return T20Badge(texto: '$s ${v >= 0 ? '+$v' : v}');
                    }),
                  ],
                ),
                const SizedBox(height: T20Space.sm),
                Text(
                  'Perícias treinadas: ${widget.state.todasPericiasTreinadasSet.length} • '
                  'Magias: $totalMagias • '
                  'Deslocamento: ${calc.deslocamentoMetros.total}m',
                  style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
                ),
              ],
            ),
          ),
          const SizedBox(height: T20Space.lg),

          // 3. Equipamento & Riqueza
          T20SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeaderCardFinalizacao(
                  icone: Icons.backpack_outlined,
                  cor: tokens.destaque,
                  titulo: 'Equipamento & Riqueza',
                  subtitulo: 'Armas, itens iniciais e tibares do aventureiro',
                ),
                const SizedBox(height: T20Space.md),
                Row(
                  children: [
                    Expanded(
                      child: _StatFinalTile(
                        icone: Icons.monetization_on_outlined,
                        cor: tokens.destaque,
                        rotulo: 'TIBARES',
                        valor: 'T\$ ${r.tibares}',
                        detalhe: 'Saldo inicial',
                      ),
                    ),
                    const SizedBox(width: T20Space.sm),
                    Expanded(
                      child: _StatFinalTile(
                        icone: Icons.inventory_2_outlined,
                        cor: tokens.sucesso,
                        rotulo: 'CARGA MÁXIMA',
                        valor: '${calc.cargaMaxima.total} esp.',
                        detalhe: 'Base (FOR)',
                      ),
                    ),
                  ],
                ),
                if (armasEquipadas.isNotEmpty) ...[
                  const SizedBox(height: T20Space.md),
                  Text('Armas Equipadas:', style: textTheme.titleSmall),
                  const SizedBox(height: T20Space.xs),
                  ...armasEquipadas.map(
                    (arma) => Padding(
                      padding: const EdgeInsets.only(bottom: T20Space.xs),
                      child: T20SurfaceCard(
                        superficieAlt: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: T20Space.md,
                          vertical: T20Space.sm,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.hardware_outlined,
                              size: 18,
                              color: cs.primary,
                            ),
                            const SizedBox(width: T20Space.sm),
                            Expanded(
                              child: Text(
                                arma.name,
                                style: textTheme.titleSmall,
                              ),
                            ),
                            Text(
                              '${arma.damage} (${arma.critical})',
                              style: textTheme.bodySmall?.copyWith(
                                color: cs.primary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (arma.damageType != null &&
                                arma.damageType!.isNotEmpty) ...[
                              const SizedBox(width: T20Space.xs),
                              T20Badge(texto: arma.damageType!),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HeaderCardFinalizacao extends StatelessWidget {
  const _HeaderCardFinalizacao({
    required this.icone,
    required this.cor,
    required this.titulo,
    required this.subtitulo,
  });

  final IconData icone;
  final Color cor;
  final String titulo;
  final String subtitulo;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: cor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(T20Radius.medio),
          ),
          child: Icon(icone, color: cor, size: 22),
        ),
        const SizedBox(width: T20Space.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: textTheme.titleMedium),
              Text(
                subtitulo,
                style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatFinalTile extends StatelessWidget {
  const _StatFinalTile({
    required this.icone,
    required this.cor,
    required this.rotulo,
    required this.valor,
    required this.detalhe,
  });

  final IconData icone;
  final Color cor;
  final String rotulo;
  final String valor;
  final String detalhe;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(T20Space.md),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(T20Radius.medio),
        border: Border.all(
          color: cor.withValues(alpha: 0.28),
          width: T20Stroke.sutil,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icone, color: cor, size: 16),
              const SizedBox(width: T20Space.xs),
              Flexible(
                child: Text(
                  rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(color: cor),
                ),
              ),
            ],
          ),
          const SizedBox(height: T20Space.xs),
          Text(
            valor,
            style: textTheme.headlineSmall?.copyWith(
              color: cor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detalhe,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
          ),
        ],
      ),
    );
  }
}
