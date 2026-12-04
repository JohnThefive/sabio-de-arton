import 'dart:math';

/// Condições oficiais de descanso em Tormenta 20 (JdA) + restauração completa.
enum CondicaoDescanso {
  ruim,
  normal,
  confortavel,
  luxuosa,
  completo;

  String get rotulo => switch (this) {
        CondicaoDescanso.ruim => 'Ruim',
        CondicaoDescanso.normal => 'Normal',
        CondicaoDescanso.confortavel => 'Confortável',
        CondicaoDescanso.luxuosa => 'Luxuosa',
        CondicaoDescanso.completo => 'Restaurar 100%',
      };

  String get descricaoRegra => switch (this) {
        CondicaoDescanso.ruim => 'Ao relento sem saco de dormir: ½ do nível',
        CondicaoDescanso.normal => 'Estalagem comum: igual ao nível',
        CondicaoDescanso.confortavel => 'Estalagem confortável: dobro do nível',
        CondicaoDescanso.luxuosa => 'Aposentos luxuosos: triplo do nível',
        CondicaoDescanso.completo => 'Restaura todos os PV e PM ao máximo',
      };
}

/// Resultado determinístico de um ajuste de PV ou PM (incluindo pontos temporários).
class ResultadoAjusteVital {
  final int atual;
  final int temporario;
  final int deltaAplicado;
  final bool bloqueado;
  final String? motivoBloqueio;

  const ResultadoAjusteVital({
    required this.atual,
    required this.temporario,
    required this.deltaAplicado,
    this.bloqueado = false,
    this.motivoBloqueio,
  });
}

/// Resultado determinístico de uma noite de descanso em Tormenta 20 (JdA).
class ResultadoDescanso {
  final int pvRecuperado;
  final int pmRecuperado;
  final int novoPvAtual;
  final int novoPmAtual;
  final int novoPvTemporario;
  final int novoPmTemporario;
  final bool pmBloqueadoPorPunicao;

  const ResultadoDescanso({
    required this.pvRecuperado,
    required this.pmRecuperado,
    required this.novoPvAtual,
    required this.novoPmAtual,
    this.novoPvTemporario = 0,
    this.novoPmTemporario = 0,
    this.pmBloqueadoPorPunicao = false,
  });
}

/// Regras puras de PV, PM, Pontos Temporários, Descanso e Punição Divina (T20 JdA).
class VitalResourcesService {
  const VitalResourcesService._();

  /// Limite inferior de PV negativo antes da morte em Tormenta 20:
  /// -10 ou metade dos PV máximos negativos (o que for menor).
  static int limiteMortePv(int pvMax) => min(-10, -(pvMax ~/ 2));

  /// Ajusta PV considerando dano (`delta < 0`) e cura (`delta > 0`).
  ///
  /// Dano consome `pvTemporario` primeiro antes de atingir `pvAtual`.
  /// Cura nunca ultrapassa `pvMax` e não altera `pvTemporario`.
  static ResultadoAjusteVital ajustarPv({
    required int pvAtual,
    required int pvTemporario,
    required int pvMax,
    required int delta,
  }) {
    final tempSeguro = max(0, pvTemporario);
    final limiteMorte = limiteMortePv(pvMax);

    if (delta == 0) {
      return ResultadoAjusteVital(
        atual: pvAtual,
        temporario: tempSeguro,
        deltaAplicado: 0,
      );
    }

    if (delta < 0) {
      final dano = -delta;
      final absorvido = min(tempSeguro, dano);
      final novoTemp = tempSeguro - absorvido;
      final danoRestante = dano - absorvido;
      final novoAtual = max(limiteMorte, pvAtual - danoRestante);
      final gastoReal = (tempSeguro - novoTemp) + (pvAtual - novoAtual);
      return ResultadoAjusteVital(
        atual: novoAtual,
        temporario: novoTemp,
        deltaAplicado: -gastoReal,
      );
    }

    // Cura nunca reduz PV caso esteja acima do máximo por alguma razão prévia,
    // mas não ultrapassa pvMax ao curar.
    if (pvAtual >= pvMax) {
      return ResultadoAjusteVital(
        atual: pvAtual,
        temporario: tempSeguro,
        deltaAplicado: 0,
      );
    }

    final novoAtual = min(pvMax, pvAtual + delta);
    return ResultadoAjusteVital(
      atual: novoAtual,
      temporario: tempSeguro,
      deltaAplicado: novoAtual - pvAtual,
    );
  }

  /// Ajusta PM considerando gasto (`delta < 0`), recuperação (`delta > 0`) e Punição Divina.
  ///
  /// Gasto consome `pmTemporario` primeiro. Sob Punição Divina, PM permanece 0
  /// e recuperação ou gasto positivo ficam bloqueados.
  static ResultadoAjusteVital ajustarPm({
    required int pmAtual,
    required int pmTemporario,
    required int pmMax,
    required int delta,
    bool punicaoDivinaAtiva = false,
    bool exigirSuficiente = false,
  }) {
    final tempSeguro = max(0, pmTemporario);

    if (punicaoDivinaAtiva) {
      if (delta > 0) {
        return const ResultadoAjusteVital(
          atual: 0,
          temporario: 0,
          deltaAplicado: 0,
          bloqueado: true,
          motivoBloqueio:
              'Punição Divina ativa: não é possível recuperar PM até cumprir penitência.',
        );
      }
      if (delta < 0 && exigirSuficiente) {
        return const ResultadoAjusteVital(
          atual: 0,
          temporario: 0,
          deltaAplicado: 0,
          bloqueado: true,
          motivoBloqueio:
              'Punição Divina ativa: seus PM estão bloqueados até cumprir penitência.',
        );
      }
      return const ResultadoAjusteVital(
        atual: 0,
        temporario: 0,
        deltaAplicado: 0,
      );
    }

    if (delta == 0) {
      return ResultadoAjusteVital(
        atual: pmAtual.clamp(0, max(0, pmMax)),
        temporario: tempSeguro,
        deltaAplicado: 0,
      );
    }

    if (delta < 0) {
      final custo = -delta;
      final disponivelTotal = max(0, pmAtual) + tempSeguro;
      if (exigirSuficiente && disponivelTotal < custo) {
        return ResultadoAjusteVital(
          atual: pmAtual,
          temporario: tempSeguro,
          deltaAplicado: 0,
          bloqueado: true,
          motivoBloqueio:
              'PM insuficiente (precisa de $custo PM, você tem $disponivelTotal).',
        );
      }
      final int absorvido = min(tempSeguro, custo);
      final int novoTemp = tempSeguro - absorvido;
      final int restante = custo - absorvido;
      final int novoAtual = max(0, pmAtual - restante);
      final int gastoReal = (tempSeguro - novoTemp) + max(0, pmAtual - novoAtual);
      return ResultadoAjusteVital(
        atual: novoAtual,
        temporario: novoTemp,
        deltaAplicado: -gastoReal,
      );
    }

    if (pmAtual >= pmMax) {
      return ResultadoAjusteVital(
        atual: pmAtual,
        temporario: tempSeguro,
        deltaAplicado: 0,
      );
    }

    final novoAtual = min(max(0, pmMax), pmAtual + delta);
    return ResultadoAjusteVital(
      atual: novoAtual,
      temporario: tempSeguro,
      deltaAplicado: novoAtual - pmAtual,
    );
  }

  /// Calcula recuperação base oficial de Tormenta 20 JdA pelo nível e condição de descanso.
  /// No nível 1 em descanso Ruim, `1 ~/ 2` resulta em `0`.
  static int calcularRecuperacaoBase(int nivelTotal, CondicaoDescanso condicao) {
    final nivel = max(1, nivelTotal);
    return switch (condicao) {
      CondicaoDescanso.ruim => nivel ~/ 2,
      CondicaoDescanso.normal => nivel,
      CondicaoDescanso.confortavel => nivel * 2,
      CondicaoDescanso.luxuosa => nivel * 3,
      CondicaoDescanso.completo => 0,
    };
  }

  /// Calcula recuperação de descanso oficial T20 JdA e zera PV/PM temporários.
  static ResultadoDescanso calcularDescanso({
    required int nivelTotal,
    required CondicaoDescanso condicao,
    required int pvAtual,
    required int pvMax,
    required int pmAtual,
    required int pmMax,
    bool punicaoDivinaAtiva = false,
    int bonusPvPorNivel = 0,
    int bonusPmPorNivel = 0,
  }) {
    final nivel = max(1, nivelTotal);

    if (condicao == CondicaoDescanso.completo) {
      final novoPv = max(pvAtual, pvMax);
      final novoPm = punicaoDivinaAtiva ? 0 : max(pmAtual, pmMax);
      return ResultadoDescanso(
        pvRecuperado: max(0, novoPv - pvAtual),
        pmRecuperado: punicaoDivinaAtiva ? 0 : max(0, novoPm - pmAtual),
        novoPvAtual: novoPv,
        novoPmAtual: novoPm,
        novoPvTemporario: 0,
        novoPmTemporario: 0,
        pmBloqueadoPorPunicao: punicaoDivinaAtiva,
      );
    }

    final base = calcularRecuperacaoBase(nivel, condicao);
    final recPvTotal = max(0, base + (bonusPvPorNivel * nivel));
    final recPmTotal = max(0, base + (bonusPmPorNivel * nivel));

    final novoPv = pvAtual >= pvMax ? pvAtual : min(pvMax, pvAtual + recPvTotal);
    final pvGanho = max(0, novoPv - pvAtual);

    final int novoPm;
    final int pmGanho;
    if (punicaoDivinaAtiva) {
      novoPm = 0;
      pmGanho = 0;
    } else {
      novoPm = pmAtual >= pmMax ? pmAtual : min(pmMax, pmAtual + recPmTotal);
      pmGanho = max(0, novoPm - pmAtual);
    }

    return ResultadoDescanso(
      pvRecuperado: pvGanho,
      pmRecuperado: pmGanho,
      novoPvAtual: novoPv,
      novoPmAtual: novoPm,
      novoPvTemporario: 0,
      novoPmTemporario: 0,
      pmBloqueadoPorPunicao: punicaoDivinaAtiva,
    );
  }
}
