import 'dart:async';
import 'package:flutter/material.dart';
import 'active_walk_screen.dart';
import 'schedule_walk_screen.dart';
import 'walk_api_service.dart';
import 'auth_storage.dart';

class WalksScreen extends StatefulWidget {
  const WalksScreen({super.key});

  @override
  State<WalksScreen> createState() => _WalksScreenState();
}

class _WalksScreenState extends State<WalksScreen> {
  final WalkApiService _apiService = WalkApiService();

  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  int? currentVolunteerId;
  String selectedFilter = 'all';

  List<dynamic> walks = [];
  bool isLoading = true;
  String? errorText;

  Timer? _liveTimer;

  @override
  void initState() {
    super.initState();
    loadWalks();

    _liveTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }

  Future<void> loadWalks() async {
    setState(() {
      isLoading = true;
      errorText = null;
    });

    try {
      final savedProfileId = await AuthStorage.getProfileId();

      if (savedProfileId == null) {
        throw Exception('Користувача не знайдено. Увійдіть в акаунт ще раз.');
      }

      currentVolunteerId = savedProfileId;

      final apiStatus = selectedFilter == 'all' ? null : selectedFilter;

      final result = await _apiService.getWalks(
        profileId: savedProfileId,
        status: apiStatus,
      );

      result.sort((a, b) => _sortWalks(a, b));

      setState(() {
        walks = result;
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

  int _sortWalks(dynamic a, dynamic b) {
    final aStatus = a['status']?.toString() ?? '';
    final bStatus = b['status']?.toString() ?? '';

    final statusPriority = {'active': 0, 'planned': 1, 'completed': 2};

    final aPriority = statusPriority[aStatus] ?? 99;
    final bPriority = statusPriority[bStatus] ?? 99;

    if (aPriority != bPriority) {
      return aPriority.compareTo(bPriority);
    }

    if (aStatus == 'planned') {
      final aDate = _plannedDateTime(
        a['planned_date']?.toString(),
        a['planned_start_time']?.toString(),
      );
      final bDate = _plannedDateTime(
        b['planned_date']?.toString(),
        b['planned_start_time']?.toString(),
      );

      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;

      return aDate.compareTo(bDate);
    }

    if (aStatus == 'active') {
      final aStart = DateTime.tryParse(a['started_at']?.toString() ?? '');
      final bStart = DateTime.tryParse(b['started_at']?.toString() ?? '');

      if (aStart == null && bStart == null) return 0;
      if (aStart == null) return 1;
      if (bStart == null) return -1;

      return bStart.compareTo(aStart);
    }

    if (aStatus == 'completed') {
      final aDate = _plannedDateTime(
        a['planned_date']?.toString(),
        a['planned_start_time']?.toString(),
      );
      final bDate = _plannedDateTime(
        b['planned_date']?.toString(),
        b['planned_start_time']?.toString(),
      );

      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;

      return bDate.compareTo(aDate);
    }

    return 0;
  }

  DateTime? _plannedDateTime(String? date, String? time) {
    if (date == null || date.isEmpty || time == null || time.isEmpty) {
      return null;
    }

    try {
      final dateParts = date.split('-');
      final timeParts = time.split(':');

      if (dateParts.length < 3 || timeParts.length < 2) return null;

      return DateTime(
        int.parse(dateParts[0]),
        int.parse(dateParts[1]),
        int.parse(dateParts[2]),
        int.parse(timeParts[0]),
        int.parse(timeParts[1]),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> openScheduleScreen() async {
    final volunteerId = currentVolunteerId ?? await AuthStorage.getProfileId();

    if (volunteerId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Користувача не знайдено')));
      return;
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScheduleWalkScreen(volunteerId: volunteerId),
      ),
    );

    if (result != null) {
      await loadWalks();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Прогулянку успішно заплановано')),
      );
    }
  }

  Future<void> startWalk(int walkId) async {
    try {
      await _apiService.startWalk(walkId);
      await loadWalks();

      if (!mounted) return;

      final result = await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ActiveWalkScreen(walkId: walkId)),
      );

      if (result == true) {
        await loadWalks();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> openActiveWalk(int walkId) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ActiveWalkScreen(walkId: walkId)),
    );

    if (result == true) {
      await loadWalks();
    }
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

  Color _statusAccentColor(String? status) {
    switch (status) {
      case 'planned':
        return const Color(0xFFB8844A);
      case 'active':
        return const Color(0xFF4F8A6D);
      case 'completed':
        return accentBlue;
      default:
        return textMuted;
    }
  }

  String formatTimeLeft(String? date, String? startTime) {
    final scheduled = _plannedDateTime(date, startTime);
    if (scheduled == null) return '-';

    final now = DateTime.now();
    final diff = scheduled.difference(now);

    if (diff.isNegative) return 'вже можна починати';

    if (diff.inDays >= 1) {
      final hours = diff.inHours % 24;
      return hours > 0
          ? 'через ${diff.inDays} дн ${hours} год'
          : 'через ${diff.inDays} дн';
    }

    if (diff.inHours >= 1) {
      final minutes = diff.inMinutes % 60;
      return minutes > 0
          ? 'через ${diff.inHours} год ${minutes} хв'
          : 'через ${diff.inHours} год';
    }

    if (diff.inMinutes >= 1) return 'через ${diff.inMinutes} хв';

    return 'менше ніж за хвилину';
  }

  String formatWalkResult(dynamic score) {
    final intValue = int.tryParse(score?.toString() ?? '');

    switch (intValue) {
      case 5:
        return 'Чудово';
      case 4:
        return 'Добре';
      case 3:
        return 'Нормально';
      case 2:
        return 'Складно';
      case 1:
        return 'Дуже складно';
      default:
        return 'Немає оцінки';
    }
  }

  Color walkResultColor(dynamic score) {
    final intValue = int.tryParse(score?.toString() ?? '');

    switch (intValue) {
      case 5:
        return const Color(0xFF4F8A6D);
      case 4:
        return const Color(0xFF6F9F7A);
      case 3:
        return const Color(0xFFB8844A);
      case 2:
        return const Color(0xFFC77A4A);
      case 1:
        return const Color(0xFFD96B6B);
      default:
        return textMuted;
    }
  }

  String _formatStartedAtShort(String? value) {
    if (value == null || value.isEmpty) return '-';

    try {
      final parsed = DateTime.parse(value).toLocal();
      final hour = parsed.hour.toString().padLeft(2, '0');
      final minute = parsed.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    } catch (_) {
      return value;
    }
  }

  String _liveDuration(String? startedAt) {
    if (startedAt == null || startedAt.isEmpty) return '-';

    try {
      final start = DateTime.parse(startedAt).toLocal();
      final now = DateTime.now();
      final diff = now.difference(start);

      final hours = diff.inHours.toString().padLeft(2, '0');
      final minutes = (diff.inMinutes % 60).toString().padLeft(2, '0');
      final seconds = (diff.inSeconds % 60).toString().padLeft(2, '0');

      return '$hours:$minutes:$seconds';
    } catch (_) {
      return '-';
    }
  }

  Widget _statusChip(String? status) {
    final color = _statusAccentColor(status);

    final label = status == 'planned'
        ? 'Запланована'
        : status == 'active'
        ? 'Активна'
        : status == 'completed'
        ? 'Завершена'
        : '-';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 15, color: textDark, height: 1.3),
          ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    final items = [
      {'value': 'all', 'label': 'Усі'},
      {'value': 'planned', 'label': 'Заплановані'},
      {'value': 'active', 'label': 'Активні'},
      {'value': 'completed', 'label': 'Завершені'},
    ];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = items[index];
          final isSelected = selectedFilter == item['value'];

          return ChoiceChip(
            label: Text(item['label']!),
            selected: isSelected,
            onSelected: (_) async {
              setState(() {
                selectedFilter = item['value']!;
              });
              await loadWalks();
            },
            selectedColor: softBlue,
            backgroundColor: cardWhite,
            side: BorderSide(
              color: isSelected
                  ? accentBlue.withOpacity(0.35)
                  : accentBlue.withOpacity(0.18),
            ),
            labelStyle: TextStyle(
              color: textDark,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          );
        },
      ),
    );
  }

  int _countByStatus(String status) {
    return walks.where((w) => w['status']?.toString() == status).length;
  }

  Widget _summaryStatCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: cardWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accentBlue.withOpacity(0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                color: textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      padding: const EdgeInsets.all(18),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Твої прогулянки',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _summaryStatCard(
                title: 'Активні',
                value: _countByStatus('active').toString(),
                color: const Color(0xFF4F8A6D),
                icon: Icons.play_circle,
              ),
              const SizedBox(width: 8),
              _summaryStatCard(
                title: 'План',
                value: _countByStatus('planned').toString(),
                color: const Color(0xFFB8844A),
                icon: Icons.calendar_today,
              ),
              const SizedBox(width: 8),
              _summaryStatCard(
                title: 'Заверш',
                value: _countByStatus('completed').toString(),
                color: accentBlue,
                icon: Icons.check_circle,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWalkCard(Map<String, dynamic> walk, String? status) {
    final walkId = walk['id'] as int;
    final animalName = (walk['animal_name'] ?? 'Без імені').toString();
    final plannedDate = walk['planned_date']?.toString();
    final plannedStart = walk['planned_start_time']?.toString();
    final plannedEnd = walk['planned_end_time']?.toString();
    final color = _statusAccentColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withOpacity(0.2)),
                ),
                child: Icon(Icons.pets, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  animalName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: textDark,
                  ),
                ),
              ),
              _statusChip(status),
            ],
          ),
          const SizedBox(height: 16),

          if (status == 'planned') ...[
            _infoRow(Icons.calendar_today, formatDate(plannedDate)),
            const SizedBox(height: 7),
            _infoRow(
              Icons.access_time,
              '${formatTime(plannedStart)} - ${formatTime(plannedEnd)}',
            ),
            const SizedBox(height: 7),
            _infoRow(Icons.timer, formatTimeLeft(plannedDate, plannedStart)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => startWalk(walkId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentBlue,
                  foregroundColor: cardWhite,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text(
                  'Почати прогулянку',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],

          if (status == 'active') ...[
            _infoRow(
              Icons.play_circle,
              'Початок: ${_formatStartedAtShort(walk['started_at']?.toString())}',
            ),
            const SizedBox(height: 7),
            _infoRow(
              Icons.timer_outlined,
              'Триває: ${_liveDuration(walk['started_at']?.toString())}',
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => openActiveWalk(walkId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentBlue,
                  foregroundColor: cardWhite,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text(
                  'Продовжити прогулянку',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],

          if (status == 'completed') ...[
            _infoRow(Icons.calendar_today, formatDate(plannedDate)),
            const SizedBox(height: 7),
            _infoRow(
              Icons.access_time,
              '${formatTime(plannedStart)} - ${formatTime(plannedEnd)}',
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: walkResultColor(
                  walk['overall_impression'],
                ).withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: walkResultColor(
                    walk['overall_impression'],
                  ).withOpacity(0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.mood,
                    color: walkResultColor(walk['overall_impression']),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Як пройшла прогулянка: ${formatWalkResult(walk['overall_impression'])}',
                      style: TextStyle(
                        color: walkResultColor(walk['overall_impression']),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: accentBlue));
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

    if (walks.isEmpty) {
      return const Center(
        child: Text(
          'Ще немає прогулянок',
          style: TextStyle(
            fontSize: 18,
            color: textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: accentBlue,
      onRefresh: loadWalks,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        itemCount: walks.length,
        itemBuilder: (context, index) {
          final walk = walks[index] as Map<String, dynamic>;
          final status = walk['status']?.toString();
          return _buildWalkCard(walk, status);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const expandedHeight = 245.0;

    return Scaffold(
      backgroundColor: pageBg,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: openScheduleScreen,
        backgroundColor: accentBlue,
        foregroundColor: cardWhite,
        elevation: 3,
        icon: const Icon(Icons.add),
        label: const Text(
          'Нова прогулянка',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 650
                ? 540.0
                : constraints.maxWidth;

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: NestedScrollView(
                  headerSliverBuilder: (context, innerBoxIsScrolled) {
                    return [
                      SliverAppBar(
                        backgroundColor: pageBg,
                        surfaceTintColor: pageBg,
                        elevation: 0,
                        pinned: true,
                        floating: false,
                        expandedHeight: expandedHeight,
                        collapsedHeight: 0,
                        toolbarHeight: 0,
                        automaticallyImplyLeading: false,
                        title: null,
                        flexibleSpace: FlexibleSpaceBar(
                          collapseMode: CollapseMode.parallax,
                          background: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: _buildHeroHeader(),
                          ),
                        ),
                        bottom: PreferredSize(
                          preferredSize: const Size.fromHeight(58),
                          child: Container(
                            color: pageBg,
                            padding: const EdgeInsets.only(bottom: 10, top: 4),
                            child: _buildFilters(),
                          ),
                        ),
                      ),
                    ];
                  },
                  body: _buildBody(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
