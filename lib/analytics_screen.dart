import 'package:flutter/material.dart';
import 'analytics_service.dart';
import 'auth_storage.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final AnalyticsService _analyticsService = AnalyticsService();

  bool isLoading = true;
  String? errorText;
  Map<String, dynamic>? analytics;

  static const Color pageBg = Color(0xFFC8D9E6);
  static const Color cardWhite = Colors.white;
  static const Color textDark = Color(0xFF2F4156);

  @override
  void initState() {
    super.initState();
    loadAnalytics();
  }

  Future<void> loadAnalytics() async {
    setState(() {
      isLoading = true;
      errorText = null;
    });

    try {
      final profileId = await AuthStorage.getProfileId();

      if (profileId == null) {
        throw Exception('Профіль користувача не знайдено');
      }

      final result = await _analyticsService.getAnalytics(profileId);

      if (!mounted) return;

      setState(() {
        analytics = result;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorText = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  List<String> _getStringList(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    return [];
  }

  List<double> _getDoubleList(dynamic value) {
    if (value is List) {
      return value.map((e) {
        if (e is num) return e.toDouble();
        return 0.0;
      }).toList();
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final summary = analytics?['summary'] as Map<String, dynamic>? ?? {};
    final byTime = analytics?['walks_by_time'] as Map<String, dynamic>? ?? {};
    final byWeekday =
        analytics?['walks_by_weekday'] as Map<String, dynamic>? ?? {};

    final timeLabelsRaw = _getStringList(byTime['labels']);
    final timeValuesRaw = _getDoubleList(byTime['values']);

    final timeLabels = <String>[];
    final timeValues = <double>[];

    for (int i = 0; i < timeLabelsRaw.length; i++) {
      if (timeLabelsRaw[i] != '17:00') {
        timeLabels.add(timeLabelsRaw[i]);

        if (i < timeValuesRaw.length) {
          timeValues.add(timeValuesRaw[i]);
        }
      }
    }

    final topLabelsFull = _getStringList(analytics?['top_animals_labels']);
    final topValuesFull = _getDoubleList(analytics?['top_animals_values']);

    final topLabels = topLabelsFull.take(5).toList();
    final topValues = topValuesFull.take(5).toList();

    final topAnimals = summary['top_animals'] is List
        ? (summary['top_animals'] as List).map((e) => e.toString()).join(', ')
        : '-';

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: pageBg,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Аналітика',
          style: TextStyle(color: textDark, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: textDark),
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorText != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        errorText!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, color: textDark),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: loadAnalytics,
                        child: const Text('Спробувати ще раз'),
                      ),
                    ],
                  ),
                ),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final maxWidth = constraints.maxWidth > 700
                      ? 560.0
                      : constraints.maxWidth;

                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: Column(
                          children: [
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: AnalyticsStatCard(
                                      title: 'Всього прогулянок',
                                      value: '${summary['total_walks'] ?? 0}',
                                      changeText:
                                          '+${summary['weekly_walks'] ?? 0} за останній тиждень',
                                      backgroundColor: Color(0xFFF5EFE8),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: AnalyticsStatCard(
                                      title: 'Мої песики',
                                      value:
                                          '${summary['unique_animals'] ?? 0}',
                                      changeText:
                                          '+${summary['weekly_unique_animals'] ?? 0} нових знайомств',
                                      backgroundColor: const Color(0xFFF5EFE8),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 14),

                            AnalyticsChartCard(
                              title: 'Прогулянки за часом',
                              labels: timeLabels,
                              values: timeValues,
                              mode: AnalyticsChartMode.bar,
                            ),

                            const SizedBox(height: 14),

                            AnalyticsChartCard(
                              title: 'Прогулянки за днями тижня',
                              labels: _getStringList(byWeekday['labels']),
                              values: _getDoubleList(byWeekday['values']),
                              mode: AnalyticsChartMode.line,
                            ),

                            const SizedBox(height: 14),

                            AnalyticsChartCard(
                              title: 'Топ 5 песиків за кількістю прогулянок',
                              labels: topLabels,
                              values: topValues,
                              mode: AnalyticsChartMode.bar,
                            ),

                            const SizedBox(height: 14),

                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Color(0xFFF5EFE8),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Color(0xFF2F4156)),
                              ),
                              child: Text(
                                'Найактивніший час: ${summary['peak_time'] ?? '-'}\n'
                                'Найчастіше гуляють: $topAnimals',
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: textDark,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class AnalyticsStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String changeText;
  final Color backgroundColor;

  const AnalyticsStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.changeText,
    required this.backgroundColor,
  });

  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 13, color: textDark)),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            changeText,
            style: const TextStyle(
              fontSize: 12,
              color: textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

enum AnalyticsChartMode { bar, line }

class AnalyticsChartCard extends StatelessWidget {
  final String title;
  final List<String> labels;
  final List<double> values;
  final AnalyticsChartMode mode;

  const AnalyticsChartCard({
    super.key,
    required this.title,
    required this.labels,
    required this.values,
    required this.mode,
  });

  static const Color cardWhite = Colors.white;
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);
  static const Color chartBlue = Color(0xFF567C8D);

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || values.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cardWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: textDark),
        ),
        child: const Text('Немає даних для графіка'),
      );
    }

    final maxValue = values.reduce((a, b) => a > b ? a : b);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: textDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: textDark,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 190,
            child: CustomPaint(
              painter: AnalyticsChartPainter(
                values: values,
                maxValue: maxValue,
                labels: labels,
                mode: mode,
                lineColor: chartBlue,
                textColor: textMuted,
              ),
              size: const Size(double.infinity, 190),
            ),
          ),
        ],
      ),
    );
  }
}

class AnalyticsChartPainter extends CustomPainter {
  final List<double> values;
  final double maxValue;
  final List<String> labels;
  final AnalyticsChartMode mode;
  final Color lineColor;
  final Color textColor;

  AnalyticsChartPainter({
    required this.values,
    required this.maxValue,
    required this.labels,
    required this.mode,
    required this.lineColor,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 30.0;
    const rightPad = 18.0;
    const topPad = 12.0;
    const bottomPad = 34.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;

    final maxAxisValue = maxValue <= 0 ? 1 : maxValue.ceil();

    final axisPaint = Paint()
      ..color = Colors.black12
      ..strokeWidth = 1;

    final gridPaint = Paint()
      ..color = Colors.black12
      ..strokeWidth = 1;

    final dataPaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = lineColor.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    final barPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;

    final tpStyle = TextStyle(color: textColor, fontSize: 11);

    for (int value = 0; value <= maxAxisValue; value++) {
      final y = topPad + chartHeight - (chartHeight * (value / maxAxisValue));

      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );

      final painter = TextPainter(
        text: TextSpan(text: '$value', style: tpStyle),
        textDirection: TextDirection.ltr,
      )..layout();

      painter.paint(canvas, Offset(0, y - painter.height / 2));
    }

    canvas.drawLine(
      Offset(leftPad, topPad),
      Offset(leftPad, topPad + chartHeight),
      axisPaint,
    );

    canvas.drawLine(
      Offset(leftPad, topPad + chartHeight),
      Offset(size.width - rightPad, topPad + chartHeight),
      axisPaint,
    );

    if (mode == AnalyticsChartMode.bar) {
      final step = chartWidth / labels.length;
      final barWidth = labels.length == 1 ? 30.0 : step * 0.45;

      for (int i = 0; i < values.length; i++) {
        final dx = leftPad + step * i + step / 2;
        final normalized = values[i] / maxAxisValue;
        final barHeight = chartHeight * normalized;

        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            dx - barWidth / 2,
            topPad + chartHeight - barHeight,
            barWidth,
            barHeight,
          ),
          const Radius.circular(6),
        );

        canvas.drawRRect(rect, barPaint);
      }

      for (int i = 0; i < labels.length; i++) {
        final step = chartWidth / labels.length;
        final dx = leftPad + step * i + step / 2;

        final label = labels[i].length > 8
            ? '${labels[i].substring(0, 8)}…'
            : labels[i];

        final painter = TextPainter(
          text: TextSpan(text: label, style: tpStyle),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: step);

        painter.paint(
          canvas,
          Offset(dx - painter.width / 2, topPad + chartHeight + 8),
        );
      }
    } else {
      final points = <Offset>[];

      for (int i = 0; i < values.length; i++) {
        final dx = labels.length == 1
            ? leftPad + chartWidth / 2
            : leftPad + chartWidth * (i / (labels.length - 1));

        final normalized = values[i] / maxAxisValue;
        final dy = topPad + chartHeight - (chartHeight * normalized);

        points.add(Offset(dx, dy));
      }

      if (points.isNotEmpty) {
        final path = Path()..moveTo(points.first.dx, points.first.dy);

        for (int i = 1; i < points.length; i++) {
          path.lineTo(points[i].dx, points[i].dy);
        }

        final fillPath = Path.from(path)
          ..lineTo(points.last.dx, topPad + chartHeight)
          ..lineTo(points.first.dx, topPad + chartHeight)
          ..close();

        canvas.drawPath(fillPath, fillPaint);
        canvas.drawPath(path, dataPaint);

        for (final point in points) {
          canvas.drawCircle(point, 3.5, Paint()..color = lineColor);
        }
      }

      for (int i = 0; i < labels.length; i++) {
        final dx = labels.length == 1
            ? leftPad + chartWidth / 2
            : leftPad + chartWidth * (i / (labels.length - 1));

        final painter = TextPainter(
          text: TextSpan(text: labels[i], style: tpStyle),
          textDirection: TextDirection.ltr,
        )..layout();

        painter.paint(
          canvas,
          Offset(dx - painter.width / 2, topPad + chartHeight + 8),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant AnalyticsChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.labels != labels ||
        oldDelegate.mode != mode ||
        oldDelegate.maxValue != maxValue;
  }
}
