import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../theme.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.large = false});

  final AgendamentoStatus status;
  final bool large;

  Color get _color => switch (status) {
        AgendamentoStatus.agendado => AppColors.primary,
        AgendamentoStatus.emAndamento => AppColors.warning,
        AgendamentoStatus.pronto => AppColors.success,
        AgendamentoStatus.entregue => AppColors.muted,
        AgendamentoStatus.cancelado => AppColors.danger,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 14 : 10,
        vertical: large ? 8 : 4,
      ),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _color.withValues(alpha: 0.35)),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: _color,
          fontWeight: FontWeight.w700,
          fontSize: large ? 16 : 12,
        ),
      ),
    );
  }
}
