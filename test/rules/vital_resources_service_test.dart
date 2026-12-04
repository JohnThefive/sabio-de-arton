import 'package:flutter_test/flutter_test.dart';
import 'package:sabio_de_arton/core/rules/vital_resources_service.dart';

void main() {
  group('VitalResourcesService.ajustarPv', () {
    test('dano consome PV temporário primeiro antes de reduzir PV atual', () {
      final res1 = VitalResourcesService.ajustarPv(
        pvAtual: 20,
        pvTemporario: 6,
        pvMax: 20,
        delta: -4,
      );
      expect(res1.temporario, 2);
      expect(res1.atual, 20);
      expect(res1.deltaAplicado, -4);

      final res2 = VitalResourcesService.ajustarPv(
        pvAtual: 20,
        pvTemporario: 6,
        pvMax: 20,
        delta: -10,
      );
      expect(res2.temporario, 0);
      expect(res2.atual, 16);
      expect(res2.deltaAplicado, -10);
    });

    test('dano respeita limite de morte (-10 ou metade negativa do PV máx)', () {
      // PV máx 20 -> limite -10
      final resLow = VitalResourcesService.ajustarPv(
        pvAtual: 5,
        pvTemporario: 0,
        pvMax: 20,
        delta: -50,
      );
      expect(resLow.atual, -10);

      // PV máx 60 -> limite -30
      final resHigh = VitalResourcesService.ajustarPv(
        pvAtual: 10,
        pvTemporario: 0,
        pvMax: 60,
        delta: -100,
      );
      expect(resHigh.atual, -30);
    });

    test('cura não ultrapassa PV máximo e preserva PV temporário', () {
      final res = VitalResourcesService.ajustarPv(
        pvAtual: 15,
        pvTemporario: 5,
        pvMax: 20,
        delta: 12,
      );
      expect(res.atual, 20);
      expect(res.temporario, 5);
      expect(res.deltaAplicado, 5);
    });
  });

  group('VitalResourcesService.ajustarPm', () {
    test('gasto consome PM temporário primeiro e valida saldo quando exigido', () {
      final gastoOk = VitalResourcesService.ajustarPm(
        pmAtual: 4,
        pmTemporario: 3,
        pmMax: 10,
        delta: -5,
        exigirSuficiente: true,
      );
      expect(gastoOk.bloqueado, isFalse);
      expect(gastoOk.temporario, 0);
      expect(gastoOk.atual, 2);

      final gastoInsuficiente = VitalResourcesService.ajustarPm(
        pmAtual: 4,
        pmTemporario: 2,
        pmMax: 10,
        delta: -7,
        exigirSuficiente: true,
      );
      expect(gastoInsuficiente.bloqueado, isTrue);
      expect(gastoInsuficiente.atual, 4);
      expect(gastoInsuficiente.temporario, 2);
    });

    test('Punição Divina zera e bloqueia recuperação e gasto de PM', () {
      final recBloqueada = VitalResourcesService.ajustarPm(
        pmAtual: 0,
        pmTemporario: 0,
        pmMax: 10,
        delta: 3,
        punicaoDivinaAtiva: true,
      );
      expect(recBloqueada.bloqueado, isTrue);
      expect(recBloqueada.atual, 0);

      final gastoBloqueado = VitalResourcesService.ajustarPm(
        pmAtual: 0,
        pmTemporario: 0,
        pmMax: 10,
        delta: -1,
        punicaoDivinaAtiva: true,
        exigirSuficiente: true,
      );
      expect(gastoBloqueado.bloqueado, isTrue);
      expect(gastoBloqueado.atual, 0);
    });
  });

  group('VitalResourcesService.calcularDescanso (T20 JdA)', () {
    test('descanso ruim no nível 1 recupera 0 PV e 0 PM e zera temporários', () {
      final res = VitalResourcesService.calcularDescanso(
        nivelTotal: 1,
        condicao: CondicaoDescanso.ruim,
        pvAtual: 5,
        pvMax: 20,
        pmAtual: 1,
        pmMax: 4,
      );
      expect(res.pvRecuperado, 0);
      expect(res.pmRecuperado, 0);
      expect(res.novoPvAtual, 5);
      expect(res.novoPmAtual, 1);
      expect(res.novoPvTemporario, 0);
      expect(res.novoPmTemporario, 0);
    });

    test('descanso no nível 7 segue Ruim=3, Normal=7, Confortável=14, Luxuosa=21', () {
      expect(
        VitalResourcesService.calcularRecuperacaoBase(7, CondicaoDescanso.ruim),
        3,
      );
      expect(
        VitalResourcesService.calcularRecuperacaoBase(7, CondicaoDescanso.normal),
        7,
      );
      expect(
        VitalResourcesService.calcularRecuperacaoBase(
          7,
          CondicaoDescanso.confortavel,
        ),
        14,
      );
      expect(
        VitalResourcesService.calcularRecuperacaoBase(
          7,
          CondicaoDescanso.luxuosa,
        ),
        21,
      );

      final normal = VitalResourcesService.calcularDescanso(
        nivelTotal: 7,
        condicao: CondicaoDescanso.normal,
        pvAtual: 40,
        pvMax: 50,
        pmAtual: 20,
        pmMax: 24,
      );
      expect(normal.pvRecuperado, 7);
      expect(normal.novoPvAtual, 47);
      expect(normal.pmRecuperado, 4); // limitado ao máximo 24
      expect(normal.novoPmAtual, 24);
    });

    test('descanso sob Punição Divina recupera PV mas mantém PM em 0', () {
      final res = VitalResourcesService.calcularDescanso(
        nivelTotal: 5,
        condicao: CondicaoDescanso.completo,
        pvAtual: 10,
        pvMax: 45,
        pmAtual: 0,
        pmMax: 20,
        punicaoDivinaAtiva: true,
      );
      expect(res.novoPvAtual, 45);
      expect(res.novoPmAtual, 0);
      expect(res.pmBloqueadoPorPunicao, isTrue);
    });
  });
}
