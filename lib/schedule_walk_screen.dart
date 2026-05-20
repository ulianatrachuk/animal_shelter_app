import 'package:flutter/material.dart';
import 'walk_api_service.dart';

class ScheduleWalkScreen extends StatefulWidget {
  final int volunteerId;

  const ScheduleWalkScreen({super.key, required this.volunteerId});

  @override
  State<ScheduleWalkScreen> createState() => _ScheduleWalkScreenState();
}

class _ScheduleWalkScreenState extends State<ScheduleWalkScreen> {
  final WalkApiService _apiService = WalkApiService();

  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);
  static const Color inactiveGrey = Color(0xFFF7F4EF);

  DateTime? selectedDate;
  TimeOfDay? selectedTime;
  int selectedDuration = 30;

  List<Map<String, dynamic>> availableAnimals = [];
  Map<String, dynamic>? selectedAnimal;

  bool isLoadingAnimals = false;
  bool isCreatingWalk = false;

  String? animalsError;

  Future<void> pickDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 1),
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
        selectedAnimal = null;
        availableAnimals = [];
        animalsError = null;
      });

      await loadAvailableAnimals();
    }
  }

  Future<void> pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? const TimeOfDay(hour: 10, minute: 0),
    );

    if (picked != null) {
      final valid = _isTimeAllowed(picked, selectedDuration);

      if (!valid) {
        _showMessage(
          'Час має бути в межах 10:00–17:00, а прогулянка тривати 30 або 40 хв.',
        );
        return;
      }

      setState(() {
        selectedTime = picked;
      });
    }
  }

  Future<void> loadAvailableAnimals() async {
    if (selectedDate == null) return;

    setState(() {
      isLoadingAnimals = true;
      animalsError = null;
    });

    try {
      final date = _formatDateForApi(selectedDate!);
      final animals = await _apiService.getAvailableAnimals(date);

      setState(() {
        availableAnimals = animals;
      });
    } catch (e) {
      setState(() {
        animalsError = e.toString();
      });
    } finally {
      setState(() {
        isLoadingAnimals = false;
      });
    }
  }

  Future<void> createWalk() async {
    if (selectedDate == null) {
      _showMessage('Оберіть дату');
      return;
    }

    if (selectedAnimal == null) {
      _showMessage('Оберіть песика');
      return;
    }

    if (selectedTime == null) {
      _showMessage('Оберіть час');
      return;
    }

    final isAllowed = _isTimeAllowed(selectedTime!, selectedDuration);

    if (!isAllowed) {
      _showMessage(
        'Обраний час не підходить. Прогулянка має бути в межах 10:00–17:00.',
      );
      return;
    }

    setState(() {
      isCreatingWalk = true;
    });

    try {
      final result = await _apiService.createWalk(
        volunteerId: widget.volunteerId,
        animalId: selectedAnimal!['id'],
        plannedDate: _formatDateForApi(selectedDate!),
        plannedStartTime: _formatTimeForApi(selectedTime!),
        durationMinutes: selectedDuration,
      );

      if (!mounted) return;
      Navigator.pop(context, result);
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          isCreatingWalk = false;
        });
      }
    }
  }

  bool _isTimeAllowed(TimeOfDay time, int durationMinutes) {
    final totalMinutes = time.hour * 60 + time.minute;
    const startBoundary = 10 * 60;
    const endBoundary = 17 * 60;

    final endMinutes = totalMinutes + durationMinutes;

    if (totalMinutes < startBoundary) return false;
    if (endMinutes > endBoundary) return false;

    return true;
  }

  String _formatDateForApi(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String _formatDateForUi(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  String _formatTimeForApi(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute:00';
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  int get _completedSteps {
    int count = 0;
    if (selectedDate != null) count++;
    if (selectedAnimal != null) count++;
    if (selectedTime != null) count++;
    if (selectedDuration == 30 || selectedDuration == 40) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: pageBg,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: textDark),
        title: const Text(
          'Планування прогулянки',
          style: TextStyle(color: textDark, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 650
                ? 540.0
                : constraints.maxWidth;

            return Center(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _headerCard(),
                            const SizedBox(height: 16),
                            _stepCard(
                              title: '1. Оберіть дату',
                              icon: Icons.calendar_today_outlined,
                              child: _datePickerCard(),
                            ),
                            const SizedBox(height: 16),
                            _stepCard(
                              title: '2. Оберіть вільного песика',
                              icon: Icons.pets,
                              child: _animalSelector(),
                            ),
                            const SizedBox(height: 16),
                            _stepCard(
                              title: '3. Оберіть час',
                              icon: Icons.access_time,
                              child: _timePickerCard(),
                            ),
                            const SizedBox(height: 16),
                            _stepCard(
                              title: '4. Тривалість',
                              icon: Icons.timer_outlined,
                              child: _durationSelector(),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: isCreatingWalk ? null : createWalk,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: accentBlue,
                                  foregroundColor: cardWhite,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 18,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                ),
                                child: isCreatingWalk
                                    ? const SizedBox(
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: cardWhite,
                                        ),
                                      )
                                    : const Text(
                                        'Запланувати прогулянку',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: cardWhite,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: accentBlue.withOpacity(0.18),
                                ),
                              ),
                              child: const Text(
                                'Прогулянки доступні лише з 10:00 до 17:00. Один песик може мати тільки одну прогулянку на день.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: textMuted,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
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

  Widget _headerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: softBlue.withOpacity(0.55),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accentBlue.withOpacity(0.18)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 9,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Створи нову прогулянку',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Крок $_completedSteps із 4',
            style: const TextStyle(
              fontSize: 14,
              color: textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: _completedSteps / 4,
              minHeight: 8,
              backgroundColor: cardWhite,
              valueColor: const AlwaysStoppedAnimation<Color>(accentBlue),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepCard({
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
        border: Border.all(color: accentBlue.withOpacity(0.16)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 8,
            offset: Offset(0, 3),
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
                    fontWeight: FontWeight.w800,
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

  Widget _datePickerCard() {
    return InkWell(
      onTap: pickDate,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: cardWhite,
          border: Border.all(color: accentBlue.withOpacity(0.18)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.event, color: accentBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                selectedDate == null
                    ? 'Оберіть дату прогулянки'
                    : _formatDateForUi(selectedDate!),
                style: TextStyle(
                  fontSize: 16,
                  color: selectedDate == null ? textMuted : textDark,
                  fontWeight: selectedDate == null
                      ? FontWeight.w400
                      : FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: textMuted),
          ],
        ),
      ),
    );
  }

  Widget _animalSelector() {
    if (selectedDate == null) {
      return _hintBox('Спочатку обери дату');
    }

    if (isLoadingAnimals) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator(color: accentBlue)),
      );
    }

    if (animalsError != null) {
      return _hintBox(animalsError!.replaceFirst('Exception: ', ''));
    }

    if (availableAnimals.isEmpty) {
      return _hintBox('На цю дату немає доступних песиків');
    }

    return Column(
      children: availableAnimals.map((animal) {
        final isSelected = selectedAnimal?['id'] == animal['id'];
        final breed = (animal['breed'] ?? '').toString().trim();

        return GestureDetector(
          onTap: () {
            setState(() {
              selectedAnimal = animal;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isSelected ? softBlue.withOpacity(0.75) : cardWhite,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected ? accentBlue : accentBlue.withOpacity(0.18),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: cardWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accentBlue.withOpacity(0.15)),
                  ),
                  child: const Icon(Icons.pets, color: accentBlue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        animal['name'].toString(),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: textDark,
                        ),
                      ),
                      if (breed.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          breed,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.check_circle, color: accentBlue),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _timePickerCard() {
    return InkWell(
      onTap: pickTime,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: cardWhite,
          border: Border.all(color: accentBlue.withOpacity(0.18)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.schedule, color: accentBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                selectedTime == null
                    ? 'Оберіть час'
                    : selectedTime!.format(context),
                style: TextStyle(
                  fontSize: 16,
                  color: selectedTime == null ? textMuted : textDark,
                  fontWeight: selectedTime == null
                      ? FontWeight.w400
                      : FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: textMuted),
          ],
        ),
      ),
    );
  }

  Widget _durationSelector() {
    return Row(
      children: [
        Expanded(child: _durationChip(value: 30, label: '30 хв')),
        const SizedBox(width: 12),
        Expanded(child: _durationChip(value: 40, label: '40 хв')),
      ],
    );
  }

  Widget _durationChip({required int value, required String label}) {
    final isSelected = selectedDuration == value;

    return InkWell(
      onTap: () {
        setState(() {
          selectedDuration = value;
        });

        if (selectedTime != null &&
            !_isTimeAllowed(selectedTime!, selectedDuration)) {
          setState(() {
            selectedTime = null;
          });

          _showMessage(
            'Поточний час більше не підходить для нової тривалості. Обери час ще раз.',
          );
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? accentBlue : inactiveGrey,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? accentBlue : accentBlue.withOpacity(0.18),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isSelected ? cardWhite : textDark,
            ),
          ),
        ),
      ),
    );
  }

  Widget _hintBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentBlue.withOpacity(0.18)),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 15, color: textDark, height: 1.35),
      ),
    );
  }
}
