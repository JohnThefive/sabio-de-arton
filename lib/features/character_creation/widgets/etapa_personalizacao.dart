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
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;
    final r = widget.state.rascunho;
    final calc = widget.state.calculada;
    final fotoExiste =
        r.caminhoFoto != null && File(r.caminhoFoto!).existsSync();

    return ListView(
      padding: const EdgeInsets.all(T20Space.lg),
      children: [
        // Foto + Nome
        T20SurfaceCard(
          enfase: true,
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Selecionar retrato do personagem',
                child: InkWell(
                  borderRadius: BorderRadius.circular(T20Radius.medio),
                  onTap: _selecionarFoto,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: tokens.superficieAlt,
                      borderRadius: BorderRadius.circular(T20Radius.medio),
                      border: Border.all(
                        color: tokens.bordaEnfase,
                        width: T20Stroke.sutil,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: fotoExiste
                        ? Image.file(File(r.caminhoFoto!), fit: BoxFit.cover)
                        : Icon(
                            Icons.add_a_photo_outlined,
                            color: tokens.destaque,
                            size: 28,
                          ),
                  ),
                ),
              ),
              const SizedBox(width: T20Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _nomeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nome do personagem *',
                        hintText: 'Ex.: Valeros de Valkaria',
                      ),
                      onChanged: widget.cubit.definirNome,
                    ),
                    if (fotoExiste)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: widget.cubit.removerFoto,
                          child: const Text('Remover foto'),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo: 'Alinhamento (opcional)',
          child: Wrap(
            spacing: T20Space.xs,
            runSpacing: T20Space.xs,
            children: _alinhamentosT20.map((al) {
              final sel = r.alinhamento == al;
              return ChoiceChip(
                label: Text(al),
                selected: sel,
                onSelected: (_) =>
                    widget.cubit.definirAlinhamento(sel ? '' : al),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo: 'Detalhes físicos e história',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _idadeCtrl,
                      decoration: const InputDecoration(labelText: 'Idade'),
                      onChanged: widget.cubit.definirIdade,
                    ),
                  ),
                  const SizedBox(width: T20Space.sm),
                  Expanded(
                    child: TextField(
                      controller: _alturaCtrl,
                      decoration: const InputDecoration(labelText: 'Altura'),
                      onChanged: widget.cubit.definirAltura,
                    ),
                  ),
                  const SizedBox(width: T20Space.sm),
                  Expanded(
                    child: TextField(
                      controller: _pesoCtrl,
                      decoration: const InputDecoration(labelText: 'Peso'),
                      onChanged: widget.cubit.definirPeso,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: T20Space.sm),
              TextField(
                controller: _aparenciaCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Aparência e história',
                  hintText: 'Traços marcantes, motivações ou passado em Arton...',
                ),
                onChanged: widget.cubit.definirDescricaoAparencia,
              ),
            ],
          ),
        ),
        const SizedBox(height: T20Space.lg),
        T20Secao(
          titulo: 'Resumo da ficha calculada',
          child: T20SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: T20Space.xs,
                  runSpacing: T20Space.xs,
                  children: [
                    T20Badge(
                      texto:
                          'Raça: ${widget.state.racaSelecionada?.name ?? 'Não escolhida'}',
                    ),
                    T20Badge(
                      texto:
                          'Classe: ${widget.state.classeSelecionada?.name ?? 'Não escolhida'}',
                    ),
                    if (widget.state.origemSelecionada != null)
                      T20Badge(
                        texto: 'Origem: ${widget.state.origemSelecionada!.name}',
                      ),
                    if (widget.state.divindadeSelecionada != null)
                      T20Badge(
                        texto:
                            'Devoção: ${widget.state.divindadeSelecionada!.name}',
                      ),
                  ],
                ),
                if (calc != null) ...[
                  const SizedBox(height: T20Space.md),
                  Wrap(
                    spacing: T20Space.sm,
                    runSpacing: T20Space.sm,
                    children: [
                      T20Badge(
                        texto: 'PV ${calc.pvMax.total}',
                        tom: T20BadgeTom.erro,
                      ),
                      T20Badge(
                        texto: 'PM ${calc.pmMax.total}',
                        tom: T20BadgeTom.destaque,
                      ),
                      T20Badge(
                        texto: 'Defesa ${calc.defesa.total}',
                        tom: T20BadgeTom.sucesso,
                      ),
                      T20Badge(texto: 'T\$ ${r.tibares}'),
                    ],
                  ),
                  const SizedBox(height: T20Space.md),
                  Wrap(
                    spacing: T20Space.xs,
                    runSpacing: T20Space.xs,
                    children: AtributosT20.siglas.map((s) {
                      final v = calc.atributos[s]?.total ?? 0;
                      return T20Badge(texto: '$s ${v >= 0 ? '+$v' : v}');
                    }).toList(),
                  ),
                  const SizedBox(height: T20Space.sm),
                  Text(
                    'Perícias treinadas: ${widget.state.todasPericiasTreinadasSet.length} • '
                    'Magias: ${r.magiasConhecidasIds.length} • '
                    'Armas: ${r.armasIds.length}',
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textoSuave,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
