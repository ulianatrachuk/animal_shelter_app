import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'walk_api_service.dart';

class CompleteWalkScreen extends StatefulWidget {
  final int walkId;
  final String animalName;

  const CompleteWalkScreen({
    super.key,
    required this.walkId,
    required this.animalName,
  });

  @override
  State<CompleteWalkScreen> createState() => _CompleteWalkScreenState();
}

class _CompleteWalkScreenState extends State<CompleteWalkScreen> {
  final WalkApiService _apiService = WalkApiService();
  final ImagePicker picker = ImagePicker();

  static const Color pageBg = Color(0xFFFFFFFF);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  double activityValue = 4;
  int overallImpression = 4;
  bool isSubmitting = false;

  XFile? pickedImage;

  final TextEditingController unexpectedController = TextEditingController();
  final TextEditingController characterController = TextEditingController();

  @override
  void dispose() {
    unexpectedController.dispose();
    characterController.dispose();
    super.dispose();
  }

  Future<void> pickPhoto() async {
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (image == null) return;

    setState(() {
      pickedImage = image;
    });
  }

  Future<void> submitForm() async {
    setState(() {
      isSubmitting = true;
    });

    try {
      await _apiService.completeWalk(
        walkId: widget.walkId,
        finalActivityScore: activityValue.round(),
        overallImpression: overallImpression,
        unexpectedSituationsComment: unexpectedController.text.trim(),
        characterMatchComment: characterController.text.trim(),

        // якщо в API вже додаси фото, тоді треба буде
        // ще передати pickedImage у WalkApiService
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  Widget photoBlock() {
    return GestureDetector(
      onTap: pickPhoto,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardWhite,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: accentBlue.withOpacity(0.18)),
        ),
        child: Column(
          children: [
            if (pickedImage == null) ...[
              const Icon(
                Icons.add_photo_alternate_outlined,
                size: 64,
                color: accentBlue,
              ),
              const SizedBox(height: 8),
              const Text(
                'Додати фото',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textDark,
                ),
              ),
            ] else if (kIsWeb) ...[
              const Icon(Icons.image, size: 64, color: accentBlue),
              const SizedBox(height: 8),
              Text(
                pickedImage!.name,
                textAlign: TextAlign.center,
                style: const TextStyle(color: textDark),
              ),
            ] else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.file(
                  File(pickedImage!.path),
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Натисніть, щоб змінити фото',
                style: TextStyle(
                  fontSize: 14,
                  color: textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildBoneRating() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final rating = index + 1;
        final selected = rating <= overallImpression;

        return IconButton(
          onPressed: () {
            setState(() {
              overallImpression = rating;
            });
          },
          icon: Icon(
            Icons.pets,
            size: 34,
            color: selected ? accentBlue : softBlue,
          ),
        );
      }),
    );
  }

  Widget textInput({
    required String title,
    required String hint,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, color: textDark)),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: textMuted),
            filled: true,
            fillColor: cardWhite,
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(color: accentBlue.withOpacity(0.18)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide(color: accentBlue.withOpacity(0.18)),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              borderSide: BorderSide(color: accentBlue, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget activitySlider() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accentBlue.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Наскільки активною була прогулянка?',
            style: TextStyle(fontSize: 18, color: textDark),
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accentBlue,
              inactiveTrackColor: softBlue,
              thumbColor: accentBlue,
              overlayColor: accentBlue.withOpacity(0.15),
            ),
            child: Slider(
              value: activityValue,
              min: 1,
              max: 5,
              divisions: 4,
              label: activityValue.round().toString(),
              onChanged: (value) {
                setState(() {
                  activityValue = value;
                });
              },
            ),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('1', style: TextStyle(color: textMuted)),
              Text('2', style: TextStyle(color: textMuted)),
              Text('3', style: TextStyle(color: textMuted)),
              Text('4', style: TextStyle(color: textMuted)),
              Text('5', style: TextStyle(color: textMuted)),
            ],
          ),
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
          'Завершення прогулянки',
          style: TextStyle(color: textDark, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.animalName,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Заповніть коротку форму після прогулянки',
                style: TextStyle(
                  fontSize: 15,
                  color: textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 20),

              photoBlock(),

              const SizedBox(height: 18),

              activitySlider(),

              const SizedBox(height: 20),

              textInput(
                title: '\tЧи траплялись непередбачувані \tситуації?',
                hint: 'Якщо так — повідомте, що саме сталося',
                controller: unexpectedController,
              ),

              const SizedBox(height: 20),

              textInput(
                title: '\tЧи підійшов Вам песик по характеру?',
                hint: 'Вкажіть, ми візьмемо це до уваги',
                controller: characterController,
              ),

              const SizedBox(height: 24),

              const Center(
                child: Text(
                  'Загальне враження',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: textDark,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              buildBoneRating(),

              const SizedBox(height: 28),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : submitForm,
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
                          'Надіслати форму',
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
  }
}
