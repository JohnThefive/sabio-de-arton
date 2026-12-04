import 'package:flutter/material.dart';

import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';

const Map<String, String> _nomesEscolas = {
  'abjur': 'Abjuração',
  'adiv': 'Adivinhação',
  'conv': 'Convocação',
  'encan': 'Encantamento',
  'evoc': 'Evocação',
  'ilus': 'Ilusão',
  'necro': 'Necromancia',
  'trans': 'Transmutação',
};

const Map<String, List<String>> _magiasRecomendadasPorChave = {
  'arcanista:mago': [
    'armadura_arcana',
    'area_escorregadia',
    'seta_infalivel_de_talude',
  ],
  'arcanista:feiticeiro': [
    'adaga_mental',
    'area_escorregadia',
    'concentracao_de_combate',
    'armadura_arcana',
  ],
  'arcanista:bruxo': [
    'armadura_arcana',
    'adaga_mental',
    'area_escorregadia',
  ],
  'clerigo': [
    'curar_ferimentos',
    'comando',
    'escudo_da_fe',
    'protecao_divina',
  ],
  'bardo': [
    'arma_magica',
    'disfarce_ilusorio',
    'adaga_mental',
  ],
  'druida': [
    'curar_ferimentos',
    'caminhos_da_natureza',
    'escudo_da_fe',
    'nevoa',
  ],
};

/// Etapa 8 — Magias (superfície clara do wizard com detalhes em roxo/azul e seção de recomendadas).
class EtapaMagias extends StatefulWidget {
  const EtapaMagias({super.key, required this.state, required this.cubit});

  final WizardState state;
  final WizardCubit cubit;

  @override
  State<EtapaMagias> createState() => _EtapaMagiasState();
}

class _EtapaMagiasState extends State<EtapaMagias> {
  String _busca = '';
  String? _escolaFiltro;

  List<MagiaEntry> _magiasRecomendadas(List<MagiaEntry> disponiveis) {
    final classeId = widget.state.classeSelecionada?.id;
    if (classeId == null) return const [];
    final caminho = widget.state.rascunho.classes.firstOrNull?.caminho;
    final chave = classeId == 'arcanista' ? 'arcanista:$caminho' : classeId;
    final ids = _magiasRecomendadasPorChave[chave];
    if (ids == null || ids.isEmpty) return const [];
    final porId = {for (final m in disponiveis) m.id: m};
    return ids.map((id) => porId[id]).whereType<MagiaEntry>().toList();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final regra = widget.state.regraMagias;

    if (regra == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(T20Space.xl),
          child: T20SurfaceCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_fix_off_outlined, size: 44, color: tokens.magia),
                const SizedBox(height: T20Space.md),
                Text(
                  'Classe não conjuradora no 1º nível',
                  style: textTheme.titleMedium?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: T20Space.xs),
                Text(
                  '${widget.state.classeSelecionada?.name ?? 'Esta classe'} não escolhe magias iniciais. Avance para Finalização.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(color: tokens.textoSuave),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final disponiveis = widget.state.magiasDisponiveisParaClasse;
    final escolasDisponiveis = disponiveis.map((m) => m.school).toSet();
    final filtroAtivo = escolasDisponiveis.contains(_escolaFiltro)
        ? _escolaFiltro
        : null;
    final concedidasIds = widget.state.rascunho.magiasConcedidasIds;
    final magiasConcedidas = widget.state.magiasPrimeiroCirculo
        .where((m) => concedidasIds.contains(m.id))
        .toList(growable: false);
    final selecionadas = widget.state.rascunho.magiasConhecidasIds;
    final q = _busca.trim().toLowerCase();
    final filtradas = disponiveis.where((m) {
      if (concedidasIds.contains(m.id)) return false;
      if (filtroAtivo != null && m.school != filtroAtivo) return false;
      if (q.isNotEmpty && !m.name.toLowerCase().contains(q)) return false;
      return true;
    }).toList(growable: false);

    final mostrarRecomendadas = q.isEmpty && filtroAtivo == null;
    final recomendadas = mostrarRecomendadas
        ? _magiasRecomendadas(disponiveis)
        : const <MagiaEntry>[];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            T20Space.lg,
            T20Space.md,
            T20Space.lg,
            T20Space.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              T20SurfaceCard(
                enfase: true,
                padding: const EdgeInsets.all(T20Space.md),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, color: tokens.magia, size: 22),
                    const SizedBox(width: T20Space.sm),
                    Expanded(
                      child: Text(
                        regra.resumo,
                        style: textTheme.bodySmall?.copyWith(
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: T20Space.sm),
                    T20Badge(
                      texto: '${selecionadas.length} / ${regra.limiteInicial}',
                      tom: selecionadas.length == regra.limiteInicial
                          ? T20BadgeTom.sucesso
                          : T20BadgeTom.magia,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: T20Space.sm),
              TextField(
                style: textTheme.bodyMedium?.copyWith(color: cs.onSurface),
                decoration: const InputDecoration(
                  hintText: 'Buscar magia de 1º círculo...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _busca = v),
              ),
              const SizedBox(height: T20Space.sm),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ChoiceChip(
                      label: const Text('Todas'),
                      selected: filtroAtivo == null,
                      onSelected: (_) => setState(() => _escolaFiltro = null),
                    ),
                    ..._nomesEscolas.entries
                        .where((e) => escolasDisponiveis.contains(e.key))
                        .map(
                          (e) => Padding(
                            padding: const EdgeInsets.only(left: T20Space.xs),
                            child: ChoiceChip(
                              label: Text(e.value),
                              selected: filtroAtivo == e.key,
                              onSelected: (_) => setState(
                                () => _escolaFiltro =
                                    filtroAtivo == e.key ? null : e.key,
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              T20Space.lg,
              T20Space.xs,
              T20Space.lg,
              T20Space.lg,
            ),
            children: [
              if (magiasConcedidas.isNotEmpty) ...[
                T20Secao(
                  titulo: 'Já concedidas (Raça / Devoção)',
                  child: Column(
                    children: magiasConcedidas
                        .map(
                          (m) => Padding(
                            padding: const EdgeInsets.only(bottom: T20Space.sm),
                            child: T20SurfaceCard(
                              superficieAlt: true,
                              padding: const EdgeInsets.symmetric(
                                horizontal: T20Space.md,
                                vertical: T20Space.sm,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: tokens.sucesso,
                                    size: 20,
                                  ),
                                  const SizedBox(width: T20Space.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          m.name,
                                          style: textTheme.titleSmall,
                                        ),
                                        Text(
                                          '${m.escolaFormatada} • ${m.execucaoFormatada} • ${m.alcanceFormatado}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.bodySmall?.copyWith(
                                            color: tokens.textoSuave,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Ver detalhes de ${m.name}',
                                    onPressed: () =>
                                        _abrirDetalhesMagia(context, m),
                                    icon: Icon(
                                      Icons.info_outline,
                                      color: tokens.magia,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: T20Space.md),
              ],
              if (recomendadas.isNotEmpty) ...[
                T20Secao(
                  titulo: 'Magias recomendadas',
                  child: Column(
                    children: recomendadas
                        .map(
                          (m) => Padding(
                            padding: const EdgeInsets.only(bottom: T20Space.sm),
                            child: _buildCardMagia(
                              context,
                              m,
                              selecionadas: selecionadas,
                              limite: regra.limiteInicial,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: T20Space.md),
                Text(
                  'Todas as magias',
                  style: textTheme.titleSmall?.copyWith(color: tokens.textoSuave),
                ),
                const SizedBox(height: T20Space.sm),
              ],
              ...filtradas.map(
                (m) => Padding(
                  padding: const EdgeInsets.only(bottom: T20Space.sm),
                  child: _buildCardMagia(
                    context,
                    m,
                    selecionadas: selecionadas,
                    limite: regra.limiteInicial,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCardMagia(
    BuildContext context,
    MagiaEntry magia, {
    required List<String> selecionadas,
    required int limite,
  }) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final sel = selecionadas.contains(magia.id);
    final podeSelecionar = sel || selecionadas.length < limite;

    return T20SurfaceCard(
      enfase: sel,
      onTap: podeSelecionar ? () => widget.cubit.alternarMagia(magia.id) : null,
      padding: const EdgeInsets.symmetric(
        horizontal: T20Space.md,
        vertical: T20Space.sm,
      ),
      child: Row(
        children: [
          Icon(
            sel ? Icons.check_box : Icons.check_box_outline_blank,
            color: sel ? tokens.magia : tokens.textoSuave,
          ),
          const SizedBox(width: T20Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  magia.name,
                  style: textTheme.titleSmall?.copyWith(
                    color: sel ? tokens.magia : cs.onSurface,
                  ),
                ),
                Text(
                  '${magia.escolaFormatada} • ${magia.execucaoFormatada} • ${magia.alcanceFormatado}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textoSuave,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ver detalhes de ${magia.name}',
            onPressed: () => _abrirDetalhesMagia(context, magia),
            icon: Icon(
              Icons.info_outline,
              color: tokens.magia,
            ),
          ),
        ],
      ),
    );
  }

  void _abrirDetalhesMagia(BuildContext context, MagiaEntry magia) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final tokens = sheetCtx.t20;
        final cs = Theme.of(sheetCtx).colorScheme;
        final textTheme = Theme.of(sheetCtx).textTheme;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          builder: (_, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.all(T20Space.lg),
            children: [
              Text(
                magia.name,
                style: textTheme.headlineMedium?.copyWith(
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
                ],
              ),
              const SizedBox(height: T20Space.md),
              Text(
                'Execução: ${magia.execucaoFormatada} • Alcance: ${magia.alcanceFormatado} • Duração: ${magia.duracaoFormatada}',
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textoSuave,
                ),
              ),
              const SizedBox(height: T20Space.md),
              Text(
                magia.description,
                style: textTheme.bodyMedium?.copyWith(
                  color: cs.onSurface,
                ),
              ),
              if (magia.enhancements.isNotEmpty) ...[
                const SizedBox(height: T20Space.lg),
                Text(
                  'Aprimoramentos',
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.magia,
                  ),
                ),
                const SizedBox(height: T20Space.xs),
                ...magia.enhancements.map((enh) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: T20Space.xs),
                    child: Text(
                      MagiaEntry.formatarAprimoramento(enh),
                      style: textTheme.bodySmall?.copyWith(
                        color: cs.onSurface,
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        );
      },
    );
  }
}
