import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'dog_profile_screen.dart';
import 'walk_api_service.dart';
import 'api_config.dart';

class DogsScreen extends StatefulWidget {
  const DogsScreen({super.key});

  @override
  State<DogsScreen> createState() => _DogsScreenState();
}

class _DogsScreenState extends State<DogsScreen> {
  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  final TextEditingController searchController = TextEditingController();

  List<dynamic> dogs = [];
  List<dynamic> filteredDogs = [];

  bool isLoading = true;
  String? errorText;

  @override
  void initState() {
    super.initState();
    fetchDogs();
    searchController.addListener(filterDogs);
  }

  @override
  void dispose() {
    searchController.removeListener(filterDogs);
    searchController.dispose();
    super.dispose();
  }

  Future<void> fetchDogs() async {
    setState(() {
      isLoading = true;
      errorText = null;
    });

    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/api/animals/'))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception('Не вдалося завантажити список собак');
      }

      final data = jsonDecode(response.body) as List<dynamic>;

      setState(() {
        dogs = data;
        filteredDogs = data;
      });

      filterDogs();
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

  void filterDogs() {
    final query = searchController.text.trim().toLowerCase();

    setState(() {
      if (query.isEmpty) {
        filteredDogs = List.from(dogs);
        return;
      }

      filteredDogs = dogs.where((dog) {
        final name = (dog['name'] ?? '').toString().toLowerCase();
        final breed = (dog['breed'] ?? '').toString().toLowerCase();
        return name.contains(query) || breed.contains(query);
      }).toList();
    });
  }

  String _sexLabel(dynamic value) {
    final sex = (value ?? '').toString().toLowerCase();
    if (sex == 'male') return 'Хлопчик';
    if (sex == 'female') return 'Дівчинка';
    return 'Не вказано';
  }

  String _ageLabel(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return 'Вік не вказано';
    }
    return '$value р.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchDogs,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                /// SEARCH
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: 'Пошук за іменем або породою',
                    prefixIcon: const Icon(Icons.search, color: accentBlue),
                    filled: true,
                    fillColor: cardWhite,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                /// STATES
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: CircularProgressIndicator(),
                  )
                else if (errorText != null)
                  _errorCard()
                else if (filteredDogs.isEmpty)
                  const Text('Нічого не знайдено')
                else
                  ListView.separated(
                    itemCount: filteredDogs.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final dog = filteredDogs[index];
                      final photoUrl = (dog['photo_url'] ?? '').toString();

                      return InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DogProfileScreen(dogId: dog['id']),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: softBlue,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              /// 🔥 PHOTO
                              Container(
                                width: 78,
                                height: 78,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: photoUrl.isNotEmpty
                                    ? Image.network(
                                        photoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                              Icons.pets,
                                              size: 34,
                                              color: accentBlue,
                                            ),
                                      )
                                    : const Icon(
                                        Icons.pets,
                                        size: 34,
                                        color: accentBlue,
                                      ),
                              ),

                              const SizedBox(width: 14),

                              /// INFO
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dog['name'] ?? 'Без імені',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      (dog['breed'] ?? '').toString().isEmpty
                                          ? 'Порода не вказана'
                                          : dog['breed'],
                                      style: const TextStyle(color: textMuted),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        _miniChip(_ageLabel(dog['age'])),
                                        const SizedBox(width: 6),
                                        _miniChip(_sexLabel(dog['sex'])),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              const Icon(Icons.arrow_forward),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(text),
    );
  }

  Widget _errorCard() {
    return Column(
      children: [
        const Icon(Icons.error, color: Colors.red),
        Text(errorText ?? 'Помилка'),
        ElevatedButton(
          onPressed: fetchDogs,
          child: const Text('Спробувати ще раз'),
        ),
      ],
    );
  }
}
