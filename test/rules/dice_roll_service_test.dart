import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabio_de_arton/core/rules/dice_roll_service.dart';

void main() {
  group('DiceRollService (T20 JdA)', () {
    test('parsearCritico interpreta margem e multiplicador corretamente', () {
      expect(DiceRollService.parsearCritico(null), (margem: 20, multiplicador: 2));
      expect(DiceRollService.parsearCritico('x3'), (margem: 20, multiplicador: 3));
      expect(DiceRollService.parsearCritico('19'), (margem: 19, multiplicador: 2));
      expect(DiceRollService.parsearCritico('18'), (margem: 18, multiplicador: 2));
      expect(DiceRollService.parsearCritico('19/x3'), (margem: 19, multiplicador: 3));
      expect(DiceRollService.parsearCritico('x4'), (margem: 20, multiplicador: 4));
    });

    test('rolarD20 aplica modificador, situacional, naturais e ameaça de crítico', () {
      // Testa 100 seeds verificando invariantes de d20 e ameaça
      for (var seed = 0; seed < 100; seed++) {
        final r = DiceRollService.rolarD20(
          7,
          situacional: -2,
          margemAmeaca: 19,
          random: Random(seed),
        );
        expect(r.total, r.d20 + 5);
        expect(r.eh20Natural, r.d20 == 20);
        expect(r.eh1Natural, r.d20 == 1);
        expect(r.ehAmeacaCritico, r.d20 >= 19);
      }
    });

    test('rolarDano multiplica apenas os dados no crítico e preserva mínimo 1', () {
      final normal = DiceRollService.rolarDano(
        '1d8',
        4,
        multiplicadorCritico: 1,
        random: Random(42),
      );
      expect(normal.dados.length, 1);
      expect(normal.total, normal.dados.single + 4);

      final critico = DiceRollService.rolarDano(
        '2d6',
        5,
        multiplicadorCritico: 3,
        random: Random(42),
      );
      expect(critico.dados.length, 6);
      final somaDados = critico.dados.fold<int>(0, (a, b) => a + b);
      expect(critico.total, somaDados + 5);

      final minimo = DiceRollService.rolarDano(
        '1d4',
        -10,
        random: Random(1),
      );
      expect(minimo.total, 1);
    });
  });
}
