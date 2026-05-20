import 'dart:async';
import 'package:flutter/material.dart';

import 'walk_api_service.dart';
import 'complete_walk_screen.dart';
import 'dog_behavior_screen.dart';
import 'dog_profile_screen.dart';

class ActiveWalkScreen extends StatefulWidget {
  final int walkId;

  const ActiveWalkScreen({super.key, required this.walkId});

  @override
  State<ActiveWalkScreen> createState() => _ActiveWalkScreenState();
}

class _ActiveWalkScreenState extends State<ActiveWalkScreen> {
  final WalkApiService _apiService = WalkApiService();

  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  Map<String, dynamic>? walk;
  bool isLoading = true;
  String? errorText;

  Timer? timer;
  Duration elapsed = Duration.zero;
  bool hourWarningShown = false;

  @override
  void initState() {
    super.initState();
    loadWalk();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> loadWalk() async {
    setState(() {
      isLoading = true;
      errorText = null;
    });

    try {
      final result = await _apiService.getWalkDetail(widget.walkId);

      setState(() {
        walk = result;
      });

      _startTimerFromStartedAt();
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

  void _startTimerFromStartedAt() {
    timer?.cancel();

    final startedAtString = walk?['started_at']?.toString();
    if (startedAtString == null || startedAtString.isEmpty) return;

    final startedAt = DateTime.tryParse(startedAtString);
    if (startedAt == null) return;

    void tick() {
      final now = DateTime.now().toUtc();
      final newElapsed = now.difference(startedAt.toUtc());

      if (newElapsed.inMinutes >= 60 && !hourWarningShown) {
        hourWarningShown = true;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showHourWarning();
          }
        });
      }

      if (mounted) {
        setState(() {
          elapsed = newElapsed;
        });
      }
    }

    tick();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  void _showHourWarning() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Увага'),
        content: const Text(
          'Прогулянка триває більше години. У Вас все гаразд?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Так'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'За потреби напишіть адміну в чат або завершіть прогулянку.',
                  ),
                ),
              );
            },
            child: const Text('Ні', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  String formatElapsed(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  String formatDate(String? value) {
    if (value == null || value.isEmpty) return '-';

    final parts = value.split('-');
    if (parts.length == 3) {
      return '${parts[2]}.${parts[1]}.${parts[0]}';
    }

    return value;
  }

  String formatTime(String? value) {
    if (value == null || value.isEmpty) return '-';
    return value.length >= 5 ? value.substring(0, 5) : value;
  }

  String formatDateTime(String? value) {
    if (value == null || value.isEmpty) return '-';

    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;

    final local = parsed.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');

    return '$day.$month.$year  $hour:$minute';
  }

  Future<void> openCompleteWalkScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CompleteWalkScreen(
          walkId: widget.walkId,
          animalName: walk?['animal_name']?.toString() ?? 'Песик',
        ),
      ),
    );

    if (result == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> openCharacterScreen() async {
    final animalId = walk?['animal'];

    if (animalId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Не знайдено ID песика')));
      return;
    }

    try {
      final dog = await _apiService.getDogDetail(animalId as int);

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DogBehaviorScreen(
            animalId: animalId,
            dogName:
                dog['name']?.toString() ??
                walk?['animal_name']?.toString() ??
                'Песик',
            behaviorStats: Map<String, dynamic>.from(
              dog['behavior_stats'] ?? {},
            ),
            showReviewButton: true,
            walkId: widget.walkId,
            volunteerId: walk?['volunteer'] as int?,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не вдалося завантажити характер песика: $e')),
      );
    }
  }

  void openDogProfile() {
    final animalId = walk?['animal'];
    if (animalId == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DogProfileScreen(dogId: animalId as int),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final animalName = walk?['animal_name']?.toString() ?? 'Без імені';
    final plannedDate = walk?['planned_date']?.toString();
    final plannedStart = walk?['planned_start_time']?.toString();
    final plannedEnd = walk?['planned_end_time']?.toString();
    final animalPhotoUrl = walk?['animal_photo_url']?.toString();

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: pageBg,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Активна прогулянка',
          style: TextStyle(color: textDark, fontWeight: FontWeight.w700),
        ),
        iconTheme: const IconThemeData(color: textDark),
      ),

      bottomNavigationBar: walk == null || isLoading || errorText != null
          ? null
          : SafeArea(
              child: Container(
                color: pageBg,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: openCompleteWalkScreen,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentBlue,
                      foregroundColor: cardWhite,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    child: const Text(
                      'Завершити прогулянку',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 650
                ? 540.0
                : constraints.maxWidth;

            if (isLoading) {
              return const Center(
                child: CircularProgressIndicator(color: accentBlue),
              );
            }

            if (errorText != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    errorText!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: textDark),
                  ),
                ),
              );
            }

            if (walk == null) {
              return const Center(
                child: Text(
                  'Дані не знайдено',
                  style: TextStyle(fontSize: 16, color: textDark),
                ),
              );
            }

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 12),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _timerCard(formatElapsed(elapsed)),
                            const SizedBox(height: 16),

                            _dogCard(
                              dogName: animalName,
                              photoUrl: animalPhotoUrl,
                              subtitle:
                                  (walk?['short_description'] ?? '')
                                      .toString()
                                      .trim()
                                      .isEmpty
                                  ? 'Прогулянка триває. Можна переглянути профіль песика або оцінки характеру.'
                                  : walk!['short_description'].toString(),
                            ),

                            const SizedBox(height: 16),

                            _infoCard(
                              children: [
                                _infoRow(
                                  Icons.calendar_today_outlined,
                                  'Дата: ${formatDate(plannedDate)}',
                                ),
                                _divider(),
                                _infoRow(
                                  Icons.access_time,
                                  'Запланований час: ${formatTime(plannedStart)} - ${formatTime(plannedEnd)}',
                                ),
                                _divider(),
                                _infoRow(
                                  Icons.play_circle_outline,
                                  'Фактичний початок: ${formatDateTime(walk?['started_at']?.toString())}',
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

                            Row(
                              children: [
                                Expanded(
                                  child: _secondaryActionButton(
                                    text: 'Профіль песика',
                                    icon: Icons.pets,
                                    onTap: openDogProfile,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _secondaryActionButton(
                                    text: 'Характер',
                                    icon: Icons.psychology_alt_outlined,
                                    onTap: openCharacterScreen,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),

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
                                'Після завершення відкриється форма, де можна оцінити прогулянку та залишити відгук про характер песика.',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: textMuted,
                                  height: 1.35,
                                ),
                              ),
                            ),

                            const SizedBox(height: 90),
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

  Widget _timerCard(String time) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: softBlue.withOpacity(0.55),
        borderRadius: BorderRadius.circular(26),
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
        children: [
          const Text(
            'Таймер прогулянки',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textDark,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            time,
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
              color: textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dogCard({
    required String dogName,
    required String subtitle,
    String? photoUrl,
  }) {
    final hasPhoto = photoUrl != null && photoUrl.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accentBlue.withOpacity(0.16)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: softBlue.withOpacity(0.65),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: accentBlue.withOpacity(0.15)),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasPhoto
                ? Image.network(
                    photoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(
                        Icons.pets,
                        size: 42,
                        color: accentBlue,
                      );
                    },
                  )
                : const Icon(Icons.pets, size: 42, color: accentBlue),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dogName,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.35,
                    color: textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard({required List<Widget> children}) {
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
      child: Column(children: children),
    );
  }

  Widget _secondaryActionButton({
    required String text,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 56,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 20),
        label: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: cardWhite,
          foregroundColor: textDark,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: accentBlue.withOpacity(0.18)),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: textMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 15.5,
              color: textDark,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _divider() {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 12),
      color: accentBlue.withOpacity(0.16),
    );
  }
}
