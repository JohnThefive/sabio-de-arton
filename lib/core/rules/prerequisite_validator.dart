import '../../data/compendium/models/compendium_models.dart';
import 'models/calculo_models.dart';
import 'models/personagem_ficha.dart';
import 'regras_atributos.dart';

class ItemRequisito {
  final String descricao;
  final bool atendido;

  const ItemRequisito({required this.descricao, required this.atendido});
}

class ResultadoElegibilidade {
  final bool ehElegivel;
  final bool jaPossui;
  final List<ItemRequisito> requisitos;

  const ResultadoElegibilidade({
    required this.ehElegivel,
    required this.jaPossui,
    required this.requisitos,
  });

  List<ItemRequisito> get pendencias =>
      requisitos.where((r) => !r.atendido).toList(growable: false);
}

/// Valida pré-requisitos normalizados (Tormenta20 Edição Jogo do Ano) diretamente
/// a partir de `PoderEntry.prerequisites` (apenas requisitos `sub_type == 'hard'`).
class PrerequisiteValidator {
  const PrerequisiteValidator();

  ResultadoElegibilidade validar({
    required PersonagemFicha ficha,
    required FichaCalculada calculada,
    required PoderEntry poder,
    String? classeAlvoId,
    ClasseEntry? classe,
    Map<String, PoderEntry>? poderesPorId,
  }) {
    final permiteMultiplas = poder.id.startsWith('aumento_de_atributo');
    final jaPossui = !permiteMultiplas &&
        calculada.poderes.any((p) => p.poder.id == poder.id);

    final requisitos = <ItemRequisito>[];

    // 1. Poder exclusivo de classe
    if (poder.type == 'poder_classe' &&
        poder.classId != null &&
        classeAlvoId != null &&
        poder.classId != classeAlvoId) {
      requisitos.add(
        ItemRequisito(
          descricao: 'Exclusivo da classe ${poder.classId}',
          atendido: false,
        ),
      );
    }

    // 2. Avalia cada requisito estruturado `hard`
    for (final rawReq in poder.prerequisites) {
      if (rawReq is! Map) continue;
      final subType = (rawReq['sub_type'] as String?)?.toLowerCase();
      if (subType == 'soft') continue; // condição situacional de uso, não aquisição

      final reqType = (rawReq['type'] as String?)?.toLowerCase();
      switch (reqType) {
        case 'attr_value':
          _validarAtributo(rawReq, calculada, requisitos);
        case 'character_lvl':
          _validarNivel(rawReq, ficha, poder, classeAlvoId, requisitos);
        case 'feature':
        case 'power':
        case 'class_feature':
          _validarPoderExigido(
            rawReq,
            calculada,
            requisitos,
            classe: classe,
            poderesPorId: poderesPorId,
          );
        case 'skill_training':
        case 'expertise':
          _validarPericiaTreinada(rawReq, calculada, requisitos);
        case 'magic_circle':
          _validarCirculoMagia(rawReq, ficha, requisitos);
        case 'caminho_do_arcanista':
          _validarCaminho(rawReq, ficha, requisitos);
      }
    }

    final todosAtendidos = requisitos.every((r) => r.atendido);
    return ResultadoElegibilidade(
      ehElegivel: !jaPossui && todosAtendidos,
      jaPossui: jaPossui,
      requisitos: requisitos,
    );
  }

  void _validarAtributo(
    Map<dynamic, dynamic> req,
    FichaCalculada calculada,
    List<ItemRequisito> out,
  ) {
    final valor = (req['value'] as num?)?.toInt();
    if (valor == null) return;
    final rawAttr = req['attr'];

    if (rawAttr is List) {
      final siglas = rawAttr
          .map((e) => AtributosT20.normalizar(e.toString()))
          .whereType<String>()
          .toList();
      if (siglas.isEmpty) return;
      final atendido = siglas.any((s) => calculada.atributo(s) >= valor);
      out.add(
        ItemRequisito(
          descricao: '${siglas.join(" ou ")} $valor',
          atendido: atendido,
        ),
      );
      return;
    }

    final sigla = AtributosT20.normalizar(rawAttr?.toString());
    if (sigla == null) return;
    out.add(
      ItemRequisito(
        descricao: '$sigla $valor',
        atendido: calculada.atributo(sigla) >= valor,
      ),
    );
  }

  void _validarNivel(
    Map<dynamic, dynamic> req,
    PersonagemFicha ficha,
    PoderEntry poder,
    String? classeAlvoId,
    List<ItemRequisito> out,
  ) {
    final rawVal = req['value'];
    int? nivelMin;
    if (rawVal is num) {
      nivelMin = rawVal.toInt();
    } else if (rawVal is List && rawVal.isNotEmpty && rawVal.first is num) {
      nivelMin = (rawVal.first as num).toInt();
    }
    if (nivelMin == null || nivelMin <= 1) return;

    final ehPoderDeClasse = poder.type == 'poder_classe' && poder.classId != null;
    if (ehPoderDeClasse) {
      final cid = classeAlvoId ?? poder.classId!;
      final nivelClasse = ficha.classes
          .where((c) => c.classeId == cid)
          .fold<int>(0, (acc, c) => acc + c.nivel);
      out.add(
        ItemRequisito(
          descricao: '$nivelMinº nível de $cid',
          atendido: nivelClasse >= nivelMin,
        ),
      );
    } else {
      out.add(
        ItemRequisito(
          descricao: '$nivelMinº nível de personagem',
          atendido: ficha.nivelTotal >= nivelMin,
        ),
      );
    }
  }

  void _validarPoderExigido(
    Map<dynamic, dynamic> req,
    FichaCalculada calculada,
    List<ItemRequisito> out, {
    ClasseEntry? classe,
    Map<String, PoderEntry>? poderesPorId,
  }) {
    final rawId = req['id'] ?? req['power'];
    if (rawId == null) return;
    final idStr = rawId.toString();

    if (idStr == 'proeficiencia_com_escudos' ||
        idStr == 'proficiencia_com_escudos') {
      final possuiEscudo = classe?.proficiencies['shields'] == true;
      out.add(
        ItemRequisito(
          descricao: 'Proficiência com escudos',
          atendido: possuiEscudo,
        ),
      );
      return;
    }
    if (idStr == 'proficiencia_com_armaduras_pesadaas' ||
        idStr == 'proficiencia_com_armaduras_pesadas') {
      final armors = classe?.proficiencies['armors'];
      final possuiPesada = armors is List && armors.contains('pesadas');
      out.add(
        ItemRequisito(
          descricao: 'Proficiência com armaduras pesadas',
          atendido: possuiPesada,
        ),
      );
      return;
    }
    if (idStr == 'proficiencia_com_arma_escolhida') {
      return;
    }

    final possui = calculada.poderes.any((p) => p.poder.id == idStr);
    final nome = poderesPorId?[idStr]?.name ?? idStr;
    out.add(ItemRequisito(descricao: 'Poder: $nome', atendido: possui));
  }

  void _validarPericiaTreinada(
    Map<dynamic, dynamic> req,
    FichaCalculada calculada,
    List<ItemRequisito> out,
  ) {
    final rawSkill = req['skill'] ?? req['id'];
    if (rawSkill is List) {
      final ids = rawSkill.map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
      if (ids.isEmpty) return;
      final atendido = ids.any((id) => calculada.pericia(id)?.treinada ?? false);
      final nomes = ids.map((id) => calculada.pericia(id)?.pericia.name ?? id);
      out.add(
        ItemRequisito(
          descricao: 'Treinado em ${nomes.join(" ou ")}',
          atendido: atendido,
        ),
      );
      return;
    }
    final skillId = rawSkill?.toString();
    if (skillId == null || skillId.isEmpty || skillId == 'pericia_escolhida') {
      return;
    }
    final pericia = calculada.pericia(skillId);
    final treinada = pericia?.treinada ?? false;
    out.add(
      ItemRequisito(
        descricao: 'Treinado em ${pericia?.pericia.name ?? skillId}',
        atendido: treinada,
      ),
    );
  }

  void _validarCirculoMagia(
    Map<dynamic, dynamic> req,
    PersonagemFicha ficha,
    List<ItemRequisito> out,
  ) {
    final circulo = (req['value'] as num?)?.toInt();
    if (circulo == null || circulo <= 0) return;
    final ehConjurador = ficha.classes.any(
      (c) => const {'arcanista', 'bardo', 'clerigo', 'druida'}.contains(c.classeId),
    );
    final nivelMinimo = switch (circulo) {
      1 => 1,
      2 => 5,
      3 => 9,
      4 => 13,
      _ => 17,
    };
    final atendido = ehConjurador && ficha.nivelTotal >= nivelMinimo;
    out.add(
      ItemRequisito(
        descricao: 'Lançar magias de $circuloº círculo',
        atendido: atendido,
      ),
    );
  }

  void _validarCaminho(
    Map<dynamic, dynamic> req,
    PersonagemFicha ficha,
    List<ItemRequisito> out,
  ) {
    final rawIds = req['id'];
    final permitidos = rawIds is List
        ? rawIds.map((e) => e.toString().toLowerCase()).toList()
        : [rawIds.toString().toLowerCase()];
    final caminhoAtual = ficha.classes
        .map((c) => c.caminho?.toLowerCase())
        .whereType<String>()
        .toSet();
    final atendido = permitidos.any(caminhoAtual.contains);
    out.add(
      ItemRequisito(
        descricao: 'Caminho: ${permitidos.join(" ou ")}',
        atendido: atendido,
      ),
    );
  }
}
