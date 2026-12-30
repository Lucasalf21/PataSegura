import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pata_segura/data/remote/supabase_service.dart';

class MetricDetailArgs {
  final String dogId;
  final String metricTitle;
  final List<String> valueKeys;
  final String unit;
  final bool isNominal;

  const MetricDetailArgs({
    required this.dogId,
    required this.metricTitle,
    required this.valueKeys,
    required this.unit,
    required this.isNominal,
  });
}

class MetricDetailScreen extends StatefulWidget {
  final String dogId;
  final String metricTitle;
  final List<String> valueKeys;
  final String unit;
  final bool isNominal;

  const MetricDetailScreen({
    super.key,
    required this.dogId,
    required this.metricTitle,
    required this.valueKeys,
    required this.unit,
    required this.isNominal,
  });

  @override
  State<MetricDetailScreen> createState() => _MetricDetailScreenState();
}

class _MetricDetailScreenState extends State<MetricDetailScreen> {
  bool _isLoading = true;
  List<_MetricPoint> _points = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final rows = await SupabaseService.getTelemetryHistory(widget.dogId);
      final points = <_MetricPoint>[];

      for (final row in rows) {
        final time = _parseTimestamp(row);
        if (time == null) continue;

        final value = _extractValue(row);
        if (value == null) continue;

        points.add(_MetricPoint(time: time, value: value));
      }

      if (mounted) {
        setState(() => _points = points);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  dynamic _extractValue(Map<String, dynamic> row) {
    for (final key in widget.valueKeys) {
      if (row.containsKey(key) && row[key] != null) {
        return row[key];
      }
    }
    return null;
  }

  DateTime? _parseTimestamp(Map<String, dynamic> row) {
    const tsKeys = ['created_at', 'event_timestamp', 'timestamp'];
    for (final key in tsKeys) {
      final raw = row[key];
      if (raw == null) continue;
      final parsed = DateTime.tryParse(raw.toString());
      if (parsed != null) return parsed.toLocal();
    }
    return null;
  }

  String _formatMoment(DateTime date) {
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final hh = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '$dd/$mm $hh:$min';
  }

  String _formatNumeric(num value) {
    final asDouble = value.toDouble();
    if (asDouble == asDouble.roundToDouble()) {
      return asDouble.toInt().toString();
    }
    return asDouble.toStringAsFixed(2);
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.metricTitle)),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Error loading data: $_error'))
              : _points.isEmpty
                  ? const Center(child: Text('No data available for this metric.'))
                  : RefreshIndicator(
                      onRefresh: _loadHistory,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          if (!widget.isNominal)
                            _NumericMetricView(
                              title: widget.metricTitle,
                              unit: widget.unit,
                              points: _points,
                              formatNumeric: _formatNumeric,
                              formatMoment: _formatMoment,
                            )
                          else
                            _NominalMetricView(
                              title: widget.metricTitle,
                              points: _points,
                              formatMoment: _formatMoment,
                              normalizeLabel: (value) =>
                                  _capitalize(value.toString().toLowerCase()),
                            ),
                        ],
                      ),
                    ),
    );
  }
}

class _MetricPoint {
  final DateTime time;
  final dynamic value;

  _MetricPoint({required this.time, required this.value});
}

class _NumericMetricView extends StatelessWidget {
  final String title;
  final String unit;
  final List<_MetricPoint> points;
  final String Function(num value) formatNumeric;
  final String Function(DateTime date) formatMoment;

  const _NumericMetricView({
    required this.title,
    required this.unit,
    required this.points,
    required this.formatNumeric,
    required this.formatMoment,
  });

  @override
  Widget build(BuildContext context) {
    final numericValues = points
        .map((e) => num.tryParse(e.value.toString()))
        .whereType<num>()
        .toList();

    if (numericValues.isEmpty) {
      return const Text('No numeric values available to draw graph.');
    }

    final latest = numericValues.last;
    final minValue = numericValues.reduce(math.min);
    final maxValue = numericValues.reduce(math.max);

    final chartPoints = <_ChartPoint>[];
    for (int i = 0; i < points.length; i++) {
      final value = num.tryParse(points[i].value.toString());
      if (value == null) continue;
      chartPoints.add(_ChartPoint(x: i.toDouble(), y: value.toDouble()));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Variation over time',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Container(
          height: 220,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE4E7EA)),
          ),
          padding: const EdgeInsets.all(12),
          child: _SimpleLineChart(points: chartPoints),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _InfoPill(
              label: 'Latest',
              value: '${formatNumeric(latest)} $unit'.trim(),
            ),
            _InfoPill(
              label: 'Min',
              value: '${formatNumeric(minValue)} $unit'.trim(),
            ),
            _InfoPill(
              label: 'Max',
              value: '${formatNumeric(maxValue)} $unit'.trim(),
            ),
            _InfoPill(label: 'Samples', value: numericValues.length.toString()),
          ],
        ),
        const SizedBox(height: 18),
        Text('Latest entries', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...points.reversed.take(10).map((point) {
          final value = num.tryParse(point.value.toString());
          if (value == null) return const SizedBox.shrink();
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('${formatNumeric(value)} $unit'.trim()),
            subtitle: Text(formatMoment(point.time)),
          );
        }),
      ],
    );
  }
}

class _NominalMetricView extends StatelessWidget {
  final String title;
  final List<_MetricPoint> points;
  final String Function(DateTime date) formatMoment;
  final String Function(dynamic value) normalizeLabel;

  const _NominalMetricView({
    required this.title,
    required this.points,
    required this.formatMoment,
    required this.normalizeLabel,
  });

  @override
  Widget build(BuildContext context) {
    final frequency = <String, int>{};
    for (final point in points) {
      final label = normalizeLabel(point.value);
      frequency[label] = (frequency[label] ?? 0) + 1;
    }

    final sortedEntries = frequency.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final maxCount = sortedEntries.isEmpty ? 1 : sortedEntries.first.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'State distribution',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        ...sortedEntries.map((entry) {
          final progress = entry.value / maxCount;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [Text(entry.key), Text(entry.value.toString())],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFE5E8EA),
                    color: const Color(0xFF2F8D7C),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 14),
        Text('Recent changes', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...points.reversed.take(14).map((point) {
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.fiber_manual_record, size: 12),
            title: Text(normalizeLabel(point.value)),
            subtitle: Text(formatMoment(point.time)),
          );
        }),
      ],
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final String value;

  const _InfoPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4F5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Color(0xFF1F3137), fontSize: 13),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

class _ChartPoint {
  final double x;
  final double y;

  _ChartPoint({required this.x, required this.y});
}

class _SimpleLineChart extends StatelessWidget {
  final List<_ChartPoint> points;

  const _SimpleLineChart({required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return const Center(child: Text('Not enough points to draw chart.'));
    }

    return CustomPaint(
      painter: _SimpleLineChartPainter(points: points),
      child: const SizedBox.expand(),
    );
  }
}

class _SimpleLineChartPainter extends CustomPainter {
  final List<_ChartPoint> points;

  _SimpleLineChartPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    const padding = 14.0;
    final chartRect = Rect.fromLTWH(
      padding,
      padding,
      size.width - (padding * 2),
      size.height - (padding * 2),
    );

    final minY = points.map((e) => e.y).reduce(math.min);
    final maxY = points.map((e) => e.y).reduce(math.max);
    final yRange = (maxY - minY).abs() < 0.0001 ? 1.0 : (maxY - minY);

    final minX = points.first.x;
    final maxX = points.last.x;
    final xRange = (maxX - minX).abs() < 0.0001 ? 1.0 : (maxX - minX);

    final gridPaint = Paint()
      ..color = const Color(0xFFE5E8EA)
      ..strokeWidth = 1;

    for (int i = 0; i <= 4; i++) {
      final y = chartRect.top + chartRect.height * (i / 4);
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );
    }

    final linePaint = Paint()
      ..color = const Color(0xFF2F8D7C)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x5539A58E), Color(0x1139A58E)],
      ).createShader(chartRect)
      ..style = PaintingStyle.fill;

    final linePath = Path();
    final areaPath = Path();

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final normalizedX = (p.x - minX) / xRange;
      final normalizedY = (p.y - minY) / yRange;

      final dx = chartRect.left + (chartRect.width * normalizedX);
      final dy = chartRect.bottom - (chartRect.height * normalizedY);

      if (i == 0) {
        linePath.moveTo(dx, dy);
        areaPath.moveTo(dx, chartRect.bottom);
        areaPath.lineTo(dx, dy);
      } else {
        linePath.lineTo(dx, dy);
        areaPath.lineTo(dx, dy);
      }

      if (i == points.length - 1) {
        areaPath.lineTo(dx, chartRect.bottom);
        areaPath.close();
      }
    }

    canvas.drawPath(areaPath, fillPaint);
    canvas.drawPath(linePath, linePaint);

    final dotPaint = Paint()..color = const Color(0xFF2F8D7C);
    final last = points.last;
    final lastX =
        chartRect.left + (chartRect.width * ((last.x - minX) / xRange));
    final lastY =
        chartRect.bottom - (chartRect.height * ((last.y - minY) / yRange));
    canvas.drawCircle(Offset(lastX, lastY), 4, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _SimpleLineChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}