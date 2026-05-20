import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'dog_behavior_screen.dart';
import 'api_config.dart';

class DogProfileScreen extends StatefulWidget {
  final int dogId;

  const DogProfileScreen({super.key, required this.dogId});

  @override
  State<DogProfileScreen> createState() => _DogProfileScreenState();
}

class _DogProfileScreenState extends State<DogProfileScreen> {
  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  Map<String, dynamic>? dog;
  bool isLoading = true;
  String? errorText;

  @override
  void initState() {
    super.initState();
    fetchDogProfile();
  }

  Future<void> fetchDogProfile() async {
    setState(() {
      isLoading = true;
      errorText = null;
    });

    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/api/animals/${widget.dogId}/'))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception('Не вдалося завантажити профіль песика');
      }

      setState(() {
        dog = jsonDecode(response.body) as Map<String, dynamic>;
      });
    } catch (e) {
      setState(() {
        errorText = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  String _valueOrFallback(dynamic value, String fallback) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  String _ageLabel(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'Не вказано';
    }
    return '$value р.';
  }

  String _dogPhotoUrl() {
    return (dog?['photo_url'] ?? '').toString();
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
          'Профіль песика',
          style: TextStyle(
            color: textDark,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchDogProfile,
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
                        child: isLoading
                            ? const Padding(
                                padding: EdgeInsets.only(top: 120),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            : errorText != null
                            ? _errorCard()
                            : dog == null
                            ? const Center(child: Text('Дані не знайдено'))
                            : _content(),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _content() {
    final photoUrl = _dogPhotoUrl();
    final dogName = _valueOrFallback(dog!['name'], 'Без імені');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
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
              Container(
                height: 250,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: softBlue,
                  borderRadius: BorderRadius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: photoUrl.isNotEmpty
                    ? Image.network(
                        photoUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(
                            child: Icon(
                              Icons.pets,
                              size: 70,
                              color: accentBlue,
                            ),
                          );
                        },
                      )
                    : const Center(
                        child: Icon(Icons.pets, size: 70, color: accentBlue),
                      ),
              ),
              const SizedBox(height: 18),
              Text(
                dogName,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _valueOrFallback(dog!['breed'], 'Порода не вказана'),
                style: const TextStyle(fontSize: 15, color: textMuted),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _infoChip('Вік', _ageLabel(dog!['age'])),
                  _infoChip(
                    'Стать',
                    _valueOrFallback(dog!['sex_display'], 'Не вказано'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionCard(
          title: 'Основна інформація',
          icon: Icons.info_outline,
          child: Column(
            children: [
              _detailRow(
                'Стан здоровʼя',
                _valueOrFallback(dog!['health_status'], 'Не вказано'),
              ),
              const SizedBox(height: 10),
              _detailRow(
                'Опис',
                _valueOrFallback(dog!['short_description'], 'Опис відсутній'),
                isMultiline: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionCard(
          title: 'Характер і особливості',
          icon: Icons.favorite_border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Переглянь аналітику рис характеру цього песика.',
                style: TextStyle(fontSize: 14.5, height: 1.4, color: textDark),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DogBehaviorScreen(
                          animalId: widget.dogId,
                          dogName: dogName,
                          behaviorStats: Map<String, dynamic>.from(
                            dog!['behavior_stats'] ?? {},
                          ),
                          specificTraitStats: List<dynamic>.from(
                            dog!['specific_trait_stats'] ?? [],
                          ),
                          showReviewButton: false,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text(
                    'Відкрити сторінку характеру',
                    style: TextStyle(fontSize: 15.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: softBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 14, color: textDark),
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

  Widget _detailRow(String label, String value, {bool isMultiline = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: softBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: textDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: isMultiline ? 15 : 14.5,
              height: 1.35,
              color: textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 36, color: Colors.redAccent),
          const SizedBox(height: 10),
          Text(
            errorText ?? 'Сталася помилка',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14.5, color: textDark),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: fetchDogProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: accentBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Спробувати ще раз'),
          ),
        ],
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
