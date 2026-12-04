import '../../data/compendium/models/magia_entry.dart';

/// Configuração de magias iniciais no nível 1 conforme Tormenta20 JdA.
class RegraMagiasIniciais {
  final int limiteInicial;
  final Set<String> tiposPermitidos; // 'arcana', 'divina', 'universal'
  final String atributoChave;
  final String resumo;

  const RegraMagiasIniciais({
    required this.limiteInicial,
    required this.tiposPermitidos,
    required this.atributoChave,
    required this.resumo,
  });

  bool aceitaMagia(MagiaEntry magia) =>
      magia.circleNumber == 1 &&
      tiposPermitidos.contains(magia.type.toLowerCase());
}

class AprendizadoMagiaService {
  static RegraMagiasIniciais? regraParaClasse({
    required String? classeId,
    String? caminhoArcanista,
    String? linhagemFeiticeiro,
  }) {
    switch (classeId) {
      case 'arcanista':
        final caminho = (caminhoArcanista ?? 'bruxo').toLowerCase();
        if (caminho == 'mago') {
          return const RegraMagiasIniciais(
            limiteInicial: 4,
            tiposPermitidos: {'arcana', 'universal'},
            atributoChave: 'INT',
            resumo: 'Mago começa com 4 magias arcanas de 1º círculo (INT).',
          );
        }
        if (caminho == 'feiticeiro') {
          if (linhagemFeiticeiro == 'feerica') {
            return const RegraMagiasIniciais(
              limiteInicial: 4,
              tiposPermitidos: {'arcana', 'universal'},
              atributoChave: 'CAR',
              resumo:
                  'Feiticeiro (Feérica) começa com 4 magias arcanas de 1º círculo (CAR).',
            );
          }
          return const RegraMagiasIniciais(
            limiteInicial: 3,
            tiposPermitidos: {'arcana', 'universal'},
            atributoChave: 'CAR',
            resumo: 'Feiticeiro começa com 3 magias arcanas de 1º círculo (CAR).',
          );
        }
        return const RegraMagiasIniciais(
          limiteInicial: 3,
          tiposPermitidos: {'arcana', 'universal'},
          atributoChave: 'INT',
          resumo: 'Bruxo começa com 3 magias arcanas de 1º círculo (INT).',
        );
      case 'bardo':
        return const RegraMagiasIniciais(
          limiteInicial: 2,
          tiposPermitidos: {'arcana', 'universal'},
          atributoChave: 'CAR',
          resumo: 'Bardo começa com 2 magias arcanas de 1º círculo (CAR).',
        );
      case 'clerigo':
        return const RegraMagiasIniciais(
          limiteInicial: 3,
          tiposPermitidos: {'divina', 'universal'},
          atributoChave: 'SAB',
          resumo: 'Clérigo começa com 3 magias divinas de 1º círculo (SAB).',
        );
      case 'druida':
        return const RegraMagiasIniciais(
          limiteInicial: 3,
          tiposPermitidos: {'divina', 'universal'},
          atributoChave: 'SAB',
          resumo: 'Druida começa com 3 magias divinas de 1º círculo (SAB).',
        );
      default:
        return null;
    }
  }
}
