import 'package:flutter/material.dart';

import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_theme.dart';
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

/// Etapa 8 — Magias (contexto visual `T20Contexto.magia`, alto contraste, limite por classe).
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

  @override
  Widget build(BuildContext context) {
    return T20Tema(
      contexto: T20Contexto.magia,
      child: Builder(builder: (context) => _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final regra = widget.state.regraMagias;

    if (regra == null) {
      return Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        alignment: Alignment.center,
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
                '${widget.state.classeSelecionada?.name ?? 'Esta classe'} não escolhe magias iniciais. Avance para Personalização.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: tokens.textoSuave),
              ),
            ],
          ),
        ),
      );
    }

    final disponiveis = widget.state.magiasDisponiveisParaClasse;
    final selecionadas = widget.state.rascunho.magiasConhecidasIds;
    final q = _busca.trim().toLowerCase();
    final filtradas = disponiveis.where((m) {
      if (_escolaFiltro != null && m.school != _escolaFiltro) return false;
      if (q.isNotEmpty && !m.name.toLowerCase().contains(q)) return false;
      return true;
    }).toList(growable: false);

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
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
                        selected: _escolaFiltro == null,
                        onSelected: (_) => setState(() => _escolaFiltro = null),
                      ),
                      ..._nomesEscolas.entries.map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(left: T20Space.xs),
                          child: ChoiceChip(
                            label: Text(e.value),
                            selected: _escolaFiltro == e.key,
                            onSelected: (_) => setState(
                              () => _escolaFiltro =
                                  _escolaFiltro == e.key ? null : e.key,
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
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                T20Space.lg,
                T20Space.xs,
                T20Space.lg,
                T20Space.lg,
              ),
              itemCount: filtradas.length,
              separatorBuilder: (_, _) => const SizedBox(height: T20Space.sm),
              itemBuilder: (context, i) {
                final magia = filtradas[i];
                final sel = selecionadas.contains(magia.id);
                final podeSelecionar =
                    sel || selecionadas.length < regra.limiteInicial;

                return T20SurfaceCard(
                  enfase: sel,
                  onTap: podeSelecionar
                      ? () => widget.cubit.alternarMagia(magia.id)
                      : null,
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
                                color: cs.onSurface,
                              ),
                            ),
                            Text(
                              '${_nomesEscolas[magia.school] ?? magia.school} • ${magia.execution} • ${magia.range}',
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
              },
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
      builder: (_) => T20Tema(
        contexto: T20Contexto.magia,
        child: Builder(
          builder: (sheetCtx) {
            final tokens = sheetCtx.t20;
            final cs = Theme.of(sheetCtx).colorScheme;
            final textTheme = Theme.of(sheetCtx).textTheme;

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              builder: (_, controller) => Container(
                color: Theme.of(sheetCtx).scaffoldBackgroundColor,
                child: ListView(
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
                          texto: _nomesEscolas[magia.school] ?? magia.school,
                        ),
                        T20Badge(texto: magia.type),
                      ],
                    ),
                    const SizedBox(height: T20Space.md),
                    Text(
                      'Execução: ${magia.execution} • Alcance: ${magia.range} • Duração: ${magia.duration}',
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
                        final custo = enh['cost'] ?? '';
                        final desc = enh['description'] ?? '';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: T20Space.xs),
                          child: Text(
                            '+$custo PM: $desc',
                            style: textTheme.bodySmall?.copyWith(
                              color: cs.onSurface,
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
