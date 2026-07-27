import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/app_store.dart';

class GraficosScreen extends StatefulWidget {
  const GraficosScreen({super.key});

  @override
  State<GraficosScreen> createState() => _GraficosScreenState();
}

class _GraficosScreenState extends State<GraficosScreen> {
  late int _ano;

  static const _mesesCurto = [
    '',
    'Jan',
    'Fev',
    'Mar',
    'Abr',
    'Mai',
    'Jun',
    'Jul',
    'Ago',
    'Set',
    'Out',
    'Nov',
    'Dez',
  ];

  @override
  void initState() {
    super.initState();
    _ano = DateTime.now().year;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final anos = store.anosComLavagens();
    final anoSelecionado =
        anos.contains(_ano) ? _ano : (anos.isNotEmpty ? anos.first : _ano);

    final qtdMes = store.lavagensPorMes(anoSelecionado);
    final fatMes = store.faturamentoPorMes(anoSelecionado);
    final porTipo = store.lavagensPorTipo(anoSelecionado);
    final maxQtd = qtdMes.skip(1).fold<int>(0, (p, e) => e > p ? e : p);
    final maxFat = fatMes.skip(1).fold<double>(0, (p, e) => e > p ? e : p);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text('Gráficos', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            Text('Ano', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(width: 12),
            DropdownButton<int>(
              value: anoSelecionado,
              dropdownColor: AppColors.surfaceElevated,
              style: const TextStyle(color: AppColors.ink),
              items: (anos.isEmpty ? [DateTime.now().year] : anos)
                  .map(
                    (a) => DropdownMenuItem(value: a, child: Text('$a')),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _ano = v);
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        _card(
          context,
          titulo: 'Lavagens por mês ($anoSelecionado)',
          child: SizedBox(
            height: 220,
            child: maxQtd == 0
                ? const Center(child: Text('Sem lavagens neste ano.'))
                : BarChart(
                    BarChartData(
                      maxY: (maxQtd + 1).toDouble(),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, gIdx, rod, rIdx) {
                            return BarTooltipItem(
                              '${_mesesCurto[group.x.toInt()]}\n${rod.toY.toInt()} lavagens',
                              const TextStyle(color: Colors.white, fontSize: 12),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (v, _) => Text(
                              v.toInt().toString(),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final i = v.toInt();
                              if (i < 1 || i > 12) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  _mesesCurto[i],
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.muted,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (v) => FlLine(
                          color: Colors.white.withValues(alpha: 0.08),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: [
                        for (var m = 1; m <= 12; m++)
                          BarChartGroupData(
                            x: m,
                            barRods: [
                              BarChartRodData(
                                toY: qtdMes[m].toDouble(),
                                color: AppColors.primary,
                                width: 12,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        _card(
          context,
          titulo: 'Lavagens por tipo ($anoSelecionado)',
          child: SizedBox(
            height: 240,
            child: porTipo.isEmpty
                ? const Center(child: Text('Sem lavagens neste ano.'))
                : Row(
                    children: [
                      Expanded(
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 36,
                            sections: _pieSections(porTipo),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final e in porTipo.entries)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '${e.key}: ${e.value}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 16),
        _card(
          context,
          titulo: 'Faturamento por mês ($anoSelecionado)',
          child: SizedBox(
            height: 220,
            child: maxFat <= 0
                ? const Center(child: Text('Sem faturamento neste ano.'))
                : BarChart(
                    BarChartData(
                      maxY: maxFat * 1.15,
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, gIdx, rod, rIdx) {
                            return BarTooltipItem(
                              '${_mesesCurto[group.x.toInt()]}\n${formatBrl(rod.toY)}',
                              const TextStyle(color: Colors.white, fontSize: 12),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 42,
                            getTitlesWidget: (v, _) => Text(
                              v >= 1000
                                  ? '${(v / 1000).toStringAsFixed(0)}k'
                                  : v.toInt().toString(),
                              style: const TextStyle(
                                fontSize: 9,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final i = v.toInt();
                              if (i < 1 || i > 12) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  _mesesCurto[i],
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.muted,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (v) => FlLine(
                          color: Colors.white.withValues(alpha: 0.08),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: [
                        for (var m = 1; m <= 12; m++)
                          BarChartGroupData(
                            x: m,
                            barRods: [
                              BarChartRodData(
                                toY: fatMes[m],
                                color: AppColors.accent,
                                width: 12,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  List<PieChartSectionData> _pieSections(Map<String, int> porTipo) {
    const cores = [
      AppColors.primary,
      AppColors.accent,
      AppColors.warning,
      AppColors.success,
      Color(0xFF7C3AED),
      Color(0xFFDB2777),
    ];
    final entries = porTipo.entries.toList();
    final total = entries.fold<int>(0, (p, e) => p + e.value);
    return [
      for (var i = 0; i < entries.length; i++)
        PieChartSectionData(
          color: cores[i % cores.length],
          value: entries[i].value.toDouble(),
          title: total == 0
              ? ''
              : '${((entries[i].value / total) * 100).round()}%',
          radius: 52,
          titleStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
    ];
  }

  Widget _card(
    BuildContext context, {
    required String titulo,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
