import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class ReviewFormScreen extends StatefulWidget {
  final int animalId;
  final int walkId;
  final int volunteerId;
  final String dogName;

  const ReviewFormScreen({
    super.key,
    required this.animalId,
    required this.walkId,
    required this.volunteerId,
    required this.dogName,
  });

  @override
  State<ReviewFormScreen> createState() => _ReviewFormScreenState();
}

class _ReviewFormScreenState extends State<ReviewFormScreen> {
  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  List traits = [];
  List specificTraits = [];

  bool isLoading = true;
  bool isSubmitting = false;

  final commentController = TextEditingController();

  Map<int, int> selectedScores = {};
  Map<int, bool> selectedSpecificAnswers = {};

  @override
  void initState() {
    super.initState();
    fetchAllTraits();
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  Future<void> fetchAllTraits() async {
    try {
      final traitsResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/reviews/traits/'),
      );

      final specificResponse = await http.get(
        Uri.parse(
          '${ApiConfig.baseUrl}/api/reviews/animals/${widget.animalId}/specific-traits/',
        ),
      );

      if (traitsResponse.statusCode == 200 &&
          specificResponse.statusCode == 200) {
        final loadedTraits = jsonDecode(traitsResponse.body);
        final loadedSpecificTraits = jsonDecode(specificResponse.body);

        setState(() {
          traits = loadedTraits;
          specificTraits = loadedSpecificTraits;

          for (final trait in specificTraits) {
            selectedSpecificAnswers[trait['id']] = false;
          }

          isLoading = false;
        });
      } else {
        throw Exception('Не вдалося завантажити характеристики');
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  Future<void> submitReviews() async {
    final hasScores = selectedScores.isNotEmpty;
    final hasSpecificAnswers = specificTraits.isNotEmpty;
    final hasComment = commentController.text.trim().isNotEmpty;

    if (!hasScores && !hasSpecificAnswers && !hasComment) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заповніть хоча б одну частину відгуку')),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      for (final trait in traits) {
        final int traitId = trait['id'];
        final int? score = selectedScores[traitId];

        if (score != null) {
          final response = await http.post(
            Uri.parse('${ApiConfig.baseUrl}/api/reviews/create/'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'animal': widget.animalId,
              'walk': widget.walkId,
              'volunteer': widget.volunteerId,
              'trait': traitId,
              'score': score,
            }),
          );

          if (response.statusCode != 201) {
            throw Exception('Помилка збереження оцінки: ${response.body}');
          }
        }
      }

      for (final trait in specificTraits) {
        final int traitId = trait['id'];
        final bool answer = selectedSpecificAnswers[traitId] ?? false;

        final response = await http.post(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/reviews/specific-trait-reviews/create/',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'animal': widget.animalId,
            'walk': widget.walkId,
            'volunteer': widget.volunteerId,
            'trait': traitId,
            'answer': answer,
          }),
        );

        if (response.statusCode != 201) {
          throw Exception(
            'Помилка збереження індивідуальної риси: ${response.body}',
          );
        }
      }

      final comment = commentController.text.trim();

      if (comment.isNotEmpty) {
        final response = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/api/reviews/comment/create/'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'animal': widget.animalId,
            'walk': widget.walkId,
            'volunteer': widget.volunteerId,
            'comment': comment,
          }),
        );

        if (response.statusCode != 201) {
          throw Exception('Помилка збереження коментаря: ${response.body}');
        }
      }

      setState(() => isSubmitting = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Відгук успішно збережено')));

      Navigator.pop(context);
    } catch (e) {
      setState(() => isSubmitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  String scoreLabel(int score) {
    switch (score) {
      case 1:
        return 'Дуже низько';
      case 2:
        return 'Низько';
      case 3:
        return 'Середньо';
      case 4:
        return 'Добре';
      case 5:
        return 'Дуже добре';
      default:
        return 'Не оцінено';
    }
  }

  Widget buildScoreSlider(int traitId) {
    final bool hasScore = selectedScores.containsKey(traitId);
    final int value = selectedScores[traitId] ?? 3;

    return Row(
      children: [
        const Text(
          '1',
          style: TextStyle(color: textMuted, fontWeight: FontWeight.w600),
        ),

        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accentBlue,
              inactiveTrackColor: softBlue,
              thumbColor: accentBlue,
              overlayColor: accentBlue.withOpacity(0.15),
            ),
            child: Slider(
              value: value.toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              onChanged: (newValue) {
                setState(() {
                  selectedScores[traitId] = newValue.round();
                });
              },
            ),
          ),
        ),

        const Text(
          '5',
          style: TextStyle(color: textMuted, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget buildSpecificTraitSwitch(Map trait) {
    final int traitId = trait['id'];
    final bool value = selectedSpecificAnswers[traitId] ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentBlue.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              trait['name'] ?? '',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: textDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value ? 'Так' : 'Ні',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: value ? accentBlue : textMuted,
            ),
          ),
          Switch(
            value: value,
            activeColor: accentBlue,
            activeTrackColor: cardWhite,
            inactiveThumbColor: textMuted,
            inactiveTrackColor: cardWhite,
            trackOutlineColor: MaterialStateProperty.all(
              accentBlue.withOpacity(0.35),
            ),
            onChanged: (newValue) {
              setState(() {
                selectedSpecificAnswers[traitId] = newValue;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: textDark,
        ),
      ),
    );
  }

  Widget traitCard(Map trait) {
    final int traitId = trait['id'];
    final bool hasScore = selectedScores.containsKey(traitId);
    final int? score = selectedScores[traitId];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentBlue.withOpacity(0.18)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  trait['name'] ?? '',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textDark,
                  ),
                ),
              ),

              if (hasScore)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: softBlue.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '$score / 5',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: textDark,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 6),

          buildScoreSlider(traitId),
        ],
      ),
    );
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
          'Форма відгуку',
          style: TextStyle(color: textDark, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 600
                ? 500.0
                : constraints.maxWidth;

            if (isLoading) {
              return const Center(
                child: CircularProgressIndicator(color: accentBlue),
              );
            }

            return Center(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: softBlue.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                color: accentBlue.withOpacity(0.18),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.dogName,
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: textDark,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Оцініть характеристики песика після прогулянки',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    height: 1.35,
                                    color: textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          sectionTitle('Загальні риси'),

                          ...traits.map((trait) {
                            return traitCard(Map<String, dynamic>.from(trait));
                          }),

                          if (specificTraits.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            sectionTitle('Індивідуальні риси'),
                            ...specificTraits.map(
                              (trait) => buildSpecificTraitSwitch(
                                Map<String, dynamic>.from(trait),
                              ),
                            ),
                          ],

                          const SizedBox(height: 12),

                          sectionTitle('Ваші спостереження'),

                          TextField(
                            controller: commentController,
                            maxLines: 5,
                            decoration: InputDecoration(
                              hintText:
                                  'Якщо Ви помітили індивідуальну поведінку, рису характеру чи іншу особливість — повідомте про це.',
                              hintStyle: const TextStyle(
                                color: textMuted,
                                height: 1.35,
                              ),
                              filled: true,
                              fillColor: cardWhite,
                              contentPadding: const EdgeInsets.all(16),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: BorderSide(
                                  color: accentBlue.withOpacity(0.18),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: BorderSide(
                                  color: accentBlue.withOpacity(0.18),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: const BorderSide(
                                  color: accentBlue,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: isSubmitting ? null : submitReviews,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentBlue,
                                foregroundColor: cardWhite,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: cardWhite,
                                      ),
                                    )
                                  : const Text(
                                      'Надіслати відгук',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                            ),
                          ),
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
}
