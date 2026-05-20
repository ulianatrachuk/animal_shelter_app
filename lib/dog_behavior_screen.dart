import 'package:flutter/material.dart';
import 'review_form_screen.dart';

class DogBehaviorScreen extends StatefulWidget {
  final int animalId;
  final String dogName;
  final Map<String, dynamic> behaviorStats;
  final bool showReviewButton;
  final int? walkId;
  final int? volunteerId;
  final List<dynamic> specificTraitStats;

  const DogBehaviorScreen({
    super.key,
    required this.animalId,
    required this.dogName,
    required this.behaviorStats,
    required this.showReviewButton,
    this.walkId,
    this.volunteerId,
    this.specificTraitStats = const [],
  });

  @override
  State<DogBehaviorScreen> createState() => _DogBehaviorScreenState();
}

class _DogBehaviorScreenState extends State<DogBehaviorScreen> {
  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  int normalizePercent(dynamic value) {
    if (value == null) return 0;

    if (value is num) {
      return value.round().clamp(0, 100);
    }

    final parsed = num.tryParse(value.toString());
    if (parsed == null) return 0;

    return parsed.round().clamp(0, 100);
  }

  List<MapEntry<String, dynamic>> get sortedBehaviorStats {
    final list = widget.behaviorStats.entries.toList();
    list.sort(
      (a, b) => normalizePercent(b.value).compareTo(normalizePercent(a.value)),
    );
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: pageBg,
        elevation: 0,
        iconTheme: const IconThemeData(color: textDark),
        title: const Text(
          'Характер і особливості',
          style: TextStyle(
            color: textDark,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 650
                ? 540.0
                : constraints.maxWidth;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionCard(
                            title: widget.dogName,
                            icon: Icons.pets_outlined,
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Тут зібрано узагальнену інформацію про характер песика на основі оцінок волонтерів.',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    height: 1.4,
                                    color: textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _sectionCard(
                            title: 'Риси та поведінка',
                            icon: Icons.analytics_outlined,
                            child: Column(
                              children: [
                                /// 🔹 АНАЛІТИКА РИС
                                ...sortedBehaviorStats.map((entry) {
                                  final percent = normalizePercent(entry.value);

                                  return Column(
                                    children: [
                                      _traitRow(
                                        title: entry.key,
                                        percent: percent,
                                      ),
                                      const Divider(height: 20),
                                    ],
                                  );
                                }),

                                /// 🔹 ІНДИВІДУАЛЬНІ РИСИ
                                ...widget.specificTraitStats.map((item) {
                                  final name =
                                      item['name']?.toString() ?? 'Без назви';
                                  final yesCount = item['yes_count'] ?? 0;
                                  final noCount = item['no_count'] ?? 0;
                                  final percent = item['yes_percent'] ?? 0;

                                  return Column(
                                    children: [
                                      _traitRow(
                                        title: name,
                                        percent: percent,
                                        subtitle:
                                            'Так: $yesCount • Ні: $noCount',
                                      ),
                                      const Divider(height: 20),
                                    ],
                                  );
                                }),
                              ],
                            ),
                          ),
                          if (widget.showReviewButton) ...[
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () async {
                                  if (widget.walkId == null ||
                                      widget.volunteerId == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Немає даних про прогулянку',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ReviewFormScreen(
                                        animalId: widget.animalId,
                                        walkId: widget.walkId!,
                                        volunteerId: widget.volunteerId!,
                                        dogName: widget.dogName,
                                      ),
                                    ),
                                  );

                                  if (mounted) {
                                    setState(() {});
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: accentBlue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                child: const Text(
                                  'Залишити відгук',
                                  style: TextStyle(fontSize: 15.5),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: accentBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

Widget _traitRow({
  required String title,
  required int percent,
  String? subtitle,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2F4156),
              ),
            ),
          ),
          Text(
            '$percent%',
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2F4156),
            ),
          ),
        ],
      ),

      if (subtitle != null) ...[
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF567C8D)),
        ),
      ],

      const SizedBox(height: 8),

      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: LinearProgressIndicator(
          value: percent / 100,
          minHeight: 8,
          backgroundColor: Color(0xFFC8D9E6),
          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF567C8D)),
        ),
      ),
    ],
  );
}
