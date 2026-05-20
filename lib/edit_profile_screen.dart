import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'api_config.dart';

import 'auth_storage.dart';
import 'start_screen.dart';
import 'walk_api_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);
  static const Color dangerColor = Color(0xFFD96B6B);

  int? profileId;

  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final birthDateController = TextEditingController();

  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool isLoading = true;
  bool isSaving = false;
  bool isChangingPassword = false;
  bool isDeletingProfile = false;

  String? photoUrl;
  XFile? pickedImage;

  final ImagePicker picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    loadProfileIdAndFetch();
  }

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    birthDateController.dispose();
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> loadProfileIdAndFetch() async {
    final savedProfileId = await AuthStorage.getProfileId();

    if (savedProfileId == null) {
      setState(() => isLoading = false);
      return;
    }

    profileId = savedProfileId;
    await fetchProfile();
  }

  Future<void> fetchProfile() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/users/$profileId/'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          firstNameController.text = data['first_name'] ?? '';
          lastNameController.text = data['last_name'] ?? '';
          emailController.text = data['email'] ?? '';
          phoneController.text = data['phone'] ?? '';
          birthDateController.text = data['birth_date'] ?? '';
          photoUrl = data['profile_photo_url'];
          isLoading = false;
        });
      } else {
        throw Exception('Не вдалося завантажити профіль');
      }
    } catch (e) {
      setState(() => isLoading = false);

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  Future<void> pickPhoto() async {
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null) return;

      setState(() {
        pickedImage = image;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Не вдалося вибрати фото: $e')));
    }
  }

  Future<void> deletePhoto() async {
    if (profileId == null) return;

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/api/users/$profileId/photo/'),
      );

      if (response.statusCode != 200) {
        throw Exception('Не вдалося видалити фото');
      }

      setState(() {
        photoUrl = null;
        pickedImage = null;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Фото видалено')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  Future<void> uploadPhotoMultipart(http.MultipartRequest request) async {
    if (pickedImage == null) return;

    if (kIsWeb) {
      final bytes = await pickedImage!.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes(
          'profile_photo',
          bytes,
          filename: pickedImage!.name,
        ),
      );
    } else {
      request.files.add(
        await http.MultipartFile.fromPath('profile_photo', pickedImage!.path),
      );
    }
  }

  Future<void> updateProfile() async {
    if (profileId == null) return;

    setState(() => isSaving = true);

    try {
      final request = http.MultipartRequest(
        'PATCH',
        Uri.parse('${ApiConfig.baseUrl}/api/users/$profileId/update/'),
      );

      request.fields['first_name'] = firstNameController.text.trim();
      request.fields['last_name'] = lastNameController.text.trim();
      request.fields['email'] = emailController.text.trim();
      request.fields['phone'] = phoneController.text.trim();

      if (birthDateController.text.trim().isNotEmpty) {
        request.fields['birth_date'] = birthDateController.text.trim();
      }

      await uploadPhotoMultipart(request);

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : null;

      if (response.statusCode != 200) {
        throw Exception(data?.toString() ?? 'Не вдалося оновити профіль');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Профіль оновлено')));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  Future<void> changePassword() async {
    if (profileId == null) return;

    if (currentPasswordController.text.trim().isEmpty ||
        newPasswordController.text.trim().isEmpty ||
        confirmPasswordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Заповни всі поля пароля')));
      return;
    }

    if (newPasswordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нові паролі не співпадають')),
      );
      return;
    }

    setState(() => isChangingPassword = true);

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/users/$profileId/change-password/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'current_password': currentPasswordController.text,
          'new_password': newPasswordController.text,
        }),
      );

      final data = response.body.isNotEmpty ? jsonDecode(response.body) : null;

      if (response.statusCode != 200) {
        throw Exception(data?['detail'] ?? 'Не вдалося змінити пароль');
      }

      currentPasswordController.clear();
      newPasswordController.clear();
      confirmPasswordController.clear();

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Пароль змінено')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    } finally {
      if (mounted) {
        setState(() => isChangingPassword = false);
      }
    }
  }

  Future<void> deleteProfile() async {
    if (profileId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Видалити профіль?'),
          content: const Text(
            'Цю дію не можна скасувати. Профіль буде видалено назавжди.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Скасувати'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Видалити',
                style: TextStyle(color: dangerColor),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() => isDeletingProfile = true);

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/api/users/$profileId/delete/'),
      );

      if (response.statusCode != 204) {
        throw Exception('Не вдалося видалити профіль');
      }

      await AuthStorage.clearLogin();

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const StartScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    } finally {
      if (mounted) {
        setState(() => isDeletingProfile = false);
      }
    }
  }

  Future<void> pickBirthDate() async {
    DateTime initialDate = DateTime(2000, 1, 1);

    if (birthDateController.text.isNotEmpty) {
      final parsed = DateTime.tryParse(birthDateController.text);
      if (parsed != null) {
        initialDate = parsed;
      }
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      final formatted =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';

      setState(() {
        birthDateController.text = formatted;
      });
    }
  }

  Widget inputField(
    String label,
    TextEditingController controller, {
    bool obscureText = false,
    TextInputType? keyboardType,
    VoidCallback? onTap,
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        onTap: onTap,
        readOnly: readOnly,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: textMuted),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: accentBlue.withOpacity(0.15)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: accentBlue, width: 1.4),
          ),
          suffixIcon: onTap != null
              ? const Icon(Icons.calendar_today_outlined, color: textMuted)
              : null,
        ),
      ),
    );
  }

  Widget profilePhotoBlock() {
    Widget avatarChild;

    if (pickedImage != null) {
      if (kIsWeb) {
        avatarChild = FutureBuilder<Uint8List>(
          future: pickedImage!.readAsBytes(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return ClipOval(
              child: Image.memory(
                snapshot.data!,
                fit: BoxFit.cover,
                width: 104,
                height: 104,
              ),
            );
          },
        );
      } else {
        avatarChild = ClipOval(
          child: Image.file(
            File(pickedImage!.path),
            fit: BoxFit.cover,
            width: 104,
            height: 104,
          ),
        );
      }
    } else if (photoUrl != null && photoUrl!.isNotEmpty) {
      avatarChild = ClipOval(
        child: Image.network(
          photoUrl!,
          fit: BoxFit.cover,
          width: 104,
          height: 104,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(Icons.person, size: 50, color: accentBlue);
          },
        ),
      );
    } else {
      avatarChild = const Icon(Icons.person, size: 50, color: accentBlue);
    }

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
        children: [
          CircleAvatar(
            radius: 52,
            backgroundColor: softBlue,
            child: avatarChild,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton(
                onPressed: pickPhoto,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  photoUrl == null && pickedImage == null
                      ? 'Додати фото'
                      : 'Змінити фото',
                ),
              ),
              if (photoUrl != null || pickedImage != null)
                OutlinedButton(
                  onPressed: deletePhoto,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: dangerColor,
                    side: const BorderSide(color: dangerColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('Видалити фото'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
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
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textDark,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        title: const Text(
          'Редагування профілю',
          style: TextStyle(color: textDark, fontWeight: FontWeight.w700),
        ),
        backgroundColor: pageBg,
        elevation: 0,
        iconTheme: const IconThemeData(color: textDark),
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

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: Column(
                        children: [
                          profilePhotoBlock(),
                          const SizedBox(height: 16),
                          sectionCard(
                            title: 'Основна інформація',
                            child: Column(
                              children: [
                                inputField('Імʼя', firstNameController),
                                inputField('Прізвище', lastNameController),
                                inputField(
                                  'Email',
                                  emailController,
                                  keyboardType: TextInputType.emailAddress,
                                ),
                                inputField(
                                  'Номер телефону',
                                  phoneController,
                                  keyboardType: TextInputType.phone,
                                ),
                                inputField(
                                  'Дата народження',
                                  birthDateController,
                                  readOnly: true,
                                  onTap: pickBirthDate,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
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
                            child: Theme(
                              data: Theme.of(
                                context,
                              ).copyWith(dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                tilePadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 4,
                                ),
                                title: const Text(
                                  'Зміна пароля',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: textDark,
                                  ),
                                ),
                                childrenPadding: const EdgeInsets.fromLTRB(
                                  18,
                                  0,
                                  18,
                                  18,
                                ),
                                children: [
                                  inputField(
                                    'Поточний пароль',
                                    currentPasswordController,
                                    obscureText: true,
                                  ),
                                  inputField(
                                    'Новий пароль',
                                    newPasswordController,
                                    obscureText: true,
                                  ),
                                  inputField(
                                    'Підтверди новий пароль',
                                    confirmPasswordController,
                                    obscureText: true,
                                  ),

                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: isChangingPassword
                                          ? null
                                          : changePassword,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: softBlue,
                                        foregroundColor: textDark,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        isChangingPassword
                                            ? 'Зачекай...'
                                            : 'Змінити пароль',
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          sectionCard(
                            title: 'Небезпечні дії',
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: isDeletingProfile
                                    ? null
                                    : deleteProfile,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: dangerColor,
                                  side: const BorderSide(color: dangerColor),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                child: Text(
                                  isDeletingProfile
                                      ? 'Зачекай...'
                                      : 'Видалити профіль',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: isSaving ? null : updateProfile,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 17,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: Text(
                                isSaving
                                    ? 'Збереження...'
                                    : 'Застосувати зміни',
                                style: const TextStyle(fontSize: 18),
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
