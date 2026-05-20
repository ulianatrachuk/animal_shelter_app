import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'auth_storage.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  int? profileId;

  List preferences = [];
  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadProfileId();
  }

  Future<void> loadProfileId() async {
    final savedId = await AuthStorage.getProfileId();

    if (savedId == null) {
      setState(() => isLoading = false);
      return;
    }

    profileId = savedId;
    await fetchPreferences();
  }

  Future<void> fetchPreferences() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/users/$profileId/preferences/'),
      );

      if (response.statusCode == 200) {
        setState(() {
          preferences = jsonDecode(response.body);
          isLoading = false;
        });
      } else {
        throw Exception('Не вдалося завантажити критерії');
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  Future<void> savePreferences() async {
    setState(() => isSaving = true);

    try {
      for (final pref in preferences) {
        final response = await http.patch(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/users/preferences/${pref["id"]}/update/',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'is_enabled': pref['is_enabled']}),
        );

        if (response.statusCode != 200) {
          throw Exception('Не вдалося зберегти критерії');
        }
      }

      setState(() => isSaving = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Критерії збережено')));

      Navigator.pop(context, true);
    } catch (e) {
      setState(() => isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EFE8),
      appBar: AppBar(
        title: const Text(
          'Профіль',
          style: TextStyle(
            color: Color(0xFF2F4156),
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF2F4156)),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 600
                ? 500.0
                : constraints.maxWidth;

            if (isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Чи комфортно Вам працювати з песиком,\nякий має наступні характеристики?',
                        textAlign: TextAlign.left,
                        style: TextStyle(
                          fontSize: 22,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2F4156),
                        ),
                      ),

                      const SizedBox(height: 24),

                      Expanded(
                        child: SingleChildScrollView(
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFC8D9E6),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                color: const Color(
                                  0xFF567C8D,
                                ).withOpacity(0.18),
                              ),
                            ),
                            child: preferences.isEmpty
                                ? const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 18),
                                    child: Text(
                                      'Критерії не знайдено',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Color(0xFF567C8D),
                                      ),
                                    ),
                                  )
                                : Column(
                                    children: List.generate(preferences.length, (
                                      index,
                                    ) {
                                      final pref = preferences[index];

                                      final String criterionName =
                                          pref['criterion_name'] ?? 'Без назви';

                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                criterionName,
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  height: 1.25,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF2F4156),
                                                ),
                                              ),
                                            ),
                                            Switch(
                                              value: pref['is_enabled'] == true,
                                              onChanged: (value) {
                                                setState(() {
                                                  preferences[index]['is_enabled'] =
                                                      value;
                                                });
                                              },

                                              activeColor: const Color(
                                                0xFF567C8D,
                                              ),
                                              activeTrackColor: Colors.white,

                                              inactiveThumbColor: const Color(
                                                0xFF567C8D,
                                              ),
                                              inactiveTrackColor: Colors.white,

                                              trackOutlineColor:
                                                  MaterialStateProperty.resolveWith<
                                                    Color
                                                  >(
                                                    (states) =>
                                                        const Color(0xFF7A8288),
                                                  ),

                                              trackOutlineWidth:
                                                  MaterialStateProperty.all(2),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: ElevatedButton(
                          onPressed: isSaving ? null : savePreferences,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFFFFF),
                            foregroundColor: const Color(0xFF2F4156),
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF567C8D),
                                  ),
                                )
                              : const Text(
                                  'Застосувати зміни',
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
            );
          },
        ),
      ),
    );
  }
}
