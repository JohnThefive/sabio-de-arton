import 'package:flutter/material.dart';

import '../theme/t20_tokens.dart';

/// Resolve caminhos reais de assets do Sábio de Arton a partir dos IDs do SQLite.
abstract final class T20AssetResolver {
  static String racaSvgPath(String racaId) {
    final normalized = switch (racaId) {
      'aggelus' => 'suraggel_aggelus',
      'sulfure' => 'suraggel_sulfure',
      'suraggel' => 'suraggel_aggelus',
      _ => racaId,
    };
    return 'assets/icons/racas/$normalized.svg';
  }

  static String classeSvgPath(String classeId) =>
      'assets/icons/classes/$classeId.svg';

  static String deusWebpPath(String divindadeId) {
    final normalized = switch (divindadeId) {
      'lin_wu' => 'lin-wu',
      'tanna_toh' => 'tanna-toh',
      _ => divindadeId.replaceAll('_', '-'),
    };
    return 'assets/icons/deuses/$normalized.webp';
  }
}

/// Renderiza o brasão `.webp` de uma divindade do Panteão com borda de token e fallback.
class T20DeityImage extends StatelessWidget {
  const T20DeityImage({
    super.key,
    required this.divindadeId,
    this.size = 40,
    this.destaque = false,
  });

  final String divindadeId;
  final double size;
  final bool destaque;

  @override
  Widget build(BuildContext context) {
    final tokens = context.t20;
    final borderColor = destaque ? tokens.bordaEnfase : tokens.bordaSutil;
    return ClipRRect(
      borderRadius: BorderRadius.circular(T20Radius.medio),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tokens.superficieAlt,
          borderRadius: BorderRadius.circular(T20Radius.medio),
          border: Border.all(
            color: borderColor,
            width: destaque ? T20Stroke.enfase : T20Stroke.sutil,
          ),
        ),
        child: Image.asset(
          T20AssetResolver.deusWebpPath(divindadeId),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Icon(
            Icons.auto_awesome_outlined,
            size: size * 0.55,
            color: tokens.destaque,
          ),
        ),
      ),
    );
  }
}
