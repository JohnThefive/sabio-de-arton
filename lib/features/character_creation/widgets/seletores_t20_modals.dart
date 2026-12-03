import 'package:flutter/material.dart';

import '../../../core/rules/prerequisite_validator.dart';
import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';

/// Card compacto para exibir um slot de escolha (perícia, poder ou magia).
class T20SlotEscolhaCard extends StatelessWidget {
  const T20SlotEscolhaCard({
    super.key,
    required this.rotulo,
    required this.titulo,
    required this.selecionado,
    required this.onTap,
    this.badgeTexto,
    this.subtitulo,
    this.descricao,
  });

  final String rotulo;
  final String titulo;
  final bool selecionado;
  final VoidCallback onTap;
  final String? badgeTexto;
  final String? subtitulo;
  final String? descricao;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return T20SurfaceCard(
      enfase: selecionado,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rotulo,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.textoSuave,
                  ),
                ),
              ),
              if (badgeTexto != null && badgeTexto!.isNotEmpty)
                T20Badge(texto: badgeTexto!, tom: T20BadgeTom.destaque),
              const SizedBox(width: T20Space.xs),
              Icon(Icons.chevron_right, size: 18, color: tokens.textoSuave),
            ],
          ),
          const SizedBox(height: T20Space.xs),
          Text(
            titulo,
            style: textTheme.titleSmall?.copyWith(
              color: selecionado ? cs.primary : tokens.textoSuave,
            ),
          ),
          if (subtitulo != null && subtitulo!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitulo!,
              style: textTheme.bodySmall?.copyWith(color: tokens.aviso),
            ),
          ],
          if (descricao != null && descricao!.isNotEmpty) ...[
            const SizedBox(height: T20Space.xs),
            Text(
              descricao!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
            ),
          ],
        ],
      ),
    );
  }
}

Future<String?> abrirSeletorPericiaT20(
  BuildContext context, {
  required List<PericiaEntry> pericias,
  required String? atualId,
  String? excluidaId,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SheetSeletorPericia(
      pericias: pericias,
      atualId: atualId,
      excluidaId: excluidaId,
    ),
  );
}

class _SheetSeletorPericia extends StatefulWidget {
  const _SheetSeletorPericia({
    required this.pericias,
    required this.atualId,
    required this.excluidaId,
  });

  final List<PericiaEntry> pericias;
  final String? atualId;
  final String? excluidaId;

  @override
  State<_SheetSeletorPericia> createState() => _SheetSeletorPericiaState();
}

class _SheetSeletorPericiaState extends State<_SheetSeletorPericia> {
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final q = _busca.trim().toLowerCase();

    final filtradas = widget.pericias.where((p) {
      if (p.id == widget.excluidaId) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.atributo.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q);
    }).toList(growable: false);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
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
                  Text('Escolher perícia', style: textTheme.titleLarge),
                  const SizedBox(height: T20Space.sm),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar por nome, atributo ou descrição...',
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
                  final p = filtradas[i];
                  final sel = p.id == widget.atualId;
                  return T20SurfaceCard(
                    enfase: sel,
                    onTap: () => Navigator.of(context).pop(p.id),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                p.name,
                                style: textTheme.titleSmall?.copyWith(
                                  color: sel ? cs.primary : cs.onSurface,
                                ),
                              ),
                            ),
                            T20Badge(
                              texto: p.atributo.toUpperCase(),
                              tom: T20BadgeTom.destaque,
                            ),
                            if (p.trainedOnly) ...[
                              const SizedBox(width: T20Space.xs),
                              const T20Badge(
                                texto: 'Treinada',
                                tom: T20BadgeTom.aviso,
                              ),
                            ],
                          ],
                        ),
                        if (p.description.isNotEmpty) ...[
                          const SizedBox(height: T20Space.xs),
                          Text(
                            p.description,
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

Future<String?> abrirSeletorPoderT20(
  BuildContext context, {
  required WizardState state,
  required List<PoderEntry> poderes,
  required String? atualId,
  String titulo = 'Escolher poder geral',
  bool mostrarCategorias = true,
  bool validarRequisitos = true,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SheetSeletorPoder(
      state: state,
      poderes: poderes,
      atualId: atualId,
      titulo: titulo,
      mostrarCategorias: mostrarCategorias,
      validarRequisitos: validarRequisitos,
    ),
  );
}

class _SheetSeletorPoder extends StatefulWidget {
  const _SheetSeletorPoder({
    required this.state,
    required this.poderes,
    required this.atualId,
    required this.titulo,
    required this.mostrarCategorias,
    required this.validarRequisitos,
  });

  final WizardState state;
  final List<PoderEntry> poderes;
  final String? atualId;
  final String titulo;
  final bool mostrarCategorias;
  final bool validarRequisitos;

  @override
  State<_SheetSeletorPoder> createState() => _SheetSeletorPoderState();
}

class _SheetSeletorPoderState extends State<_SheetSeletorPoder> {
  static const _validator = PrerequisiteValidator();
  String _busca = '';
  String? _categoria;
  String? _letra;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final q = _busca.trim().toLowerCase();
    final calculada = widget.state.calculada;

    final letrasDisponiveis = widget.poderes
        .map((p) => p.name.isEmpty ? '' : p.name[0].toUpperCase())
        .where((l) => l.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final filtrados = widget.poderes.where((p) {
      if (widget.mostrarCategorias &&
          _categoria != null &&
          p.type != _categoria) {
        return false;
      }
      if (_letra != null &&
          (p.name.isEmpty || p.name[0].toUpperCase() != _letra)) {
        return false;
      }
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q);
    }).toList(growable: false);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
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
                      T20Badge(texto: '${filtrados.length}'),
                    ],
                  ),
                  const SizedBox(height: T20Space.sm),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar por nome ou efeito...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setState(() => _busca = v),
                  ),
                  if (widget.mostrarCategorias) ...[
                    const SizedBox(height: T20Space.sm),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: const Text('Todos'),
                            selected: _categoria == null,
                            onSelected: (_) =>
                                setState(() => _categoria = null),
                          ),
                          for (final cat in const [
                            ('poder_combate', 'Combate'),
                            ('poder_destino', 'Destino'),
                            ('poder_magia', 'Magia'),
                            ('poder_tormenta', 'Tormenta'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(left: T20Space.xs),
                              child: ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(cat.$2),
                                selected: _categoria == cat.$1,
                                onSelected: (_) => setState(
                                  () => _categoria =
                                      _categoria == cat.$1 ? null : cat.$1,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: T20Space.xs),
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: const Text('A–Z'),
                          selected: _letra == null,
                          onSelected: (_) => setState(() => _letra = null),
                        ),
                        ...letrasDisponiveis.map(
                          (l) => Padding(
                            padding: const EdgeInsets.only(left: T20Space.xs),
                            child: ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(l),
                              selected: _letra == l,
                              onSelected: (_) => setState(
                                () => _letra = _letra == l ? null : l,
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
                controller: controller,
                padding: const EdgeInsets.all(T20Space.lg),
                itemCount: filtrados.length,
                separatorBuilder: (_, _) => const SizedBox(height: T20Space.sm),
                itemBuilder: (context, i) {
                  final p = filtrados[i];
                  final sel = p.id == widget.atualId;
                  final eleg = (!widget.validarRequisitos || calculada == null)
                      ? null
                      : _validator.validar(
                          ficha: widget.state.rascunho,
                          calculada: calculada,
                          poder: p,
                          classe: widget.state.classeSelecionada,
                          poderesPorId: widget.state.poderesPorId,
                        );
                  final disponivel = sel || (eleg?.ehElegivel ?? true);
                  final motivoBloqueio = eleg == null || disponivel
                      ? ''
                      : eleg.jaPossui
                          ? 'Indisponível: você já possui este poder'
                          : 'Indisponível — falta: ${eleg.pendencias.map((r) => r.descricao).join(' • ')}';

                  return Opacity(
                    opacity: disponivel ? 1 : 0.62,
                    child: T20SurfaceCard(
                      enfase: sel,
                      superficieAlt: !disponivel,
                      onTap: disponivel
                          ? () => Navigator.of(context).pop(p.id)
                          : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (!disponivel) ...[
                                Icon(
                                  Icons.lock_outline,
                                  size: 16,
                                  color: cs.error,
                                ),
                                const SizedBox(width: T20Space.xs),
                              ],
                              Expanded(
                                child: Text(
                                  p.name,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: !disponivel
                                        ? tokens.textoSuave
                                        : (sel ? cs.primary : cs.onSurface),
                                  ),
                                ),
                              ),
                              T20Badge(
                                texto: rotuloCategoriaPoderT20(p.type),
                                tom: !disponivel
                                    ? T20BadgeTom.neutro
                                    : (p.type == 'poder_magia'
                                        ? T20BadgeTom.magia
                                        : T20BadgeTom.destaque),
                              ),
                            ],
                          ),
                          if (motivoBloqueio.isNotEmpty) ...[
                            const SizedBox(height: T20Space.xs),
                            Text(
                              motivoBloqueio,
                              style: textTheme.bodySmall?.copyWith(
                                color: cs.error,
                              ),
                            ),
                          ] else if (eleg != null &&
                              eleg.requisitos.isNotEmpty) ...[
                            const SizedBox(height: T20Space.xs),
                            Text(
                              'Requisitos atendidos: ${eleg.requisitos.map((r) => r.descricao).join(' • ')}',
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.sucesso,
                              ),
                            ),
                          ],
                          if (p.description.isNotEmpty) ...[
                            const SizedBox(height: T20Space.xs),
                            Text(
                              p.description,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.textoSuave,
                              ),
                            ),
                          ],
                        ],
                      ),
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

String rotuloCategoriaPoderT20(String type) {
  return switch (type) {
    'poder_combate' => 'Combate',
    'poder_destino' => 'Destino',
    'poder_magia' => 'Magia',
    'poder_tormenta' => 'Tormenta',
    _ => 'Geral',
  };
}

Future<String?> abrirSeletorMagiaT20(
  BuildContext context, {
  required List<MagiaEntry> magias,
  required String? atualId,
  String titulo = 'Escolher magia de 1º círculo',
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SheetSeletorMagia(
      magias: magias,
      atualId: atualId,
      titulo: titulo,
    ),
  );
}

class _SheetSeletorMagia extends StatefulWidget {
  const _SheetSeletorMagia({
    required this.magias,
    required this.atualId,
    required this.titulo,
  });

  final List<MagiaEntry> magias;
  final String? atualId;
  final String titulo;

  @override
  State<_SheetSeletorMagia> createState() => _SheetSeletorMagiaState();
}

class _SheetSeletorMagiaState extends State<_SheetSeletorMagia> {
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final q = _busca.trim().toLowerCase();

    final filtradas = widget.magias.where((m) {
      if (q.isEmpty) return true;
      return m.name.toLowerCase().contains(q) ||
          m.description.toLowerCase().contains(q);
    }).toList(growable: false);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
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
                  Text(widget.titulo, style: textTheme.titleLarge),
                  const SizedBox(height: T20Space.sm),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar magia por nome ou efeito...',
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
                  final m = filtradas[i];
                  final sel = m.id == widget.atualId;
                  return T20SurfaceCard(
                    enfase: sel,
                    onTap: () => Navigator.of(context).pop(m.id),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                m.name,
                                style: textTheme.titleSmall?.copyWith(
                                  color: sel ? cs.primary : cs.onSurface,
                                ),
                              ),
                            ),
                            T20Badge(texto: m.type, tom: T20BadgeTom.magia),
                          ],
                        ),
                        if (m.description.isNotEmpty) ...[
                          const SizedBox(height: T20Space.xs),
                          Text(
                            m.description,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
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
