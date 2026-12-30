import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../controllers/courts_controller.dart';
import '../../../data/models/court_model.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/error_handler.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/utils/image_utils.dart';

class CourtsListView extends GetView<CourtsController> {
  const CourtsListView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Available Slots',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.courts.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primary,
              ),
            );
          }

          final filtered = controller.filteredCourts;

          return RefreshIndicator(
            onRefresh: () async {
              await controller.fetchCourts();
              await controller
                  .fetchScheduleForDate(controller.chartSelectedDate.value);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 850),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Filter Bar Section
                      _buildFilterBarSection(context),

                      // Court Time Slots Cards Body
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (filtered.isEmpty) ...[
                              _buildEmptyCourtsView(context),
                            ] else ...[
                              ...filtered.map((court) =>
                                  _buildCourtTimeSlotCard(
                                      context, court, isDark)),
                            ],

                            const SizedBox(height: 12),

                            // Booked Matches List Section
                            _buildBookedMatchesSection(context, isDark),

                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildFilterBarSection(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search TextField
          TextField(
            onChanged: (val) => controller.setSearchQuery(val),
            style: TextStyle(
              fontSize: 14,
              color: isDark ? AppColors.textPrimaryDark : Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: 'Search court name, surface or city...',
              hintStyle: TextStyle(
                fontSize: 13,
                color:
                    isDark ? AppColors.textSecondaryDark : Colors.grey.shade500,
              ),
              prefixIcon: const Center(
                widthFactor: 1.0,
                child: Text('🔍', style: TextStyle(fontSize: 16)),
              ),
              filled: true,
              fillColor:
                  isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Horizontal Date Selector Strip
          _buildHorizontalDateStrip(context),
          const SizedBox(height: 12),

          // Sport Category Tabs
          _buildSportTabs(context),

          // Court Sub-filter Pills (Court 1, Court 2, Court 3 for Pickleball)
          _buildPickleCourtSubTabs(context),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildHorizontalDateStrip(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final dates = List.generate(
      14,
      (index) => today.add(Duration(days: index)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Select Date',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
            Obx(() {
              final selected = controller.chartSelectedDate.value;
              final formattedStr = DateFormat('EEE, d MMM').format(selected);
              return Text(
                formattedStr,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 6),
        Obx(() {
          final selectedDate = controller.chartSelectedDate.value;

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...dates.map((date) {
                  final isSelected = _isSameDay(date, selectedDate);
                  final dayName = DateFormat('EEE').format(date);
                  final dayNumber = date.day.toString();
                  final monthName = DateFormat('MMM').format(date);

                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          controller.chartSelectedDate.value =
                              DateTime(date.year, date.month, date.day);
                          controller.fetchScheduleForDate(
                              controller.chartSelectedDate.value);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 58,
                          height: 72,
                          padding: const EdgeInsets.symmetric(
                              vertical: 4, horizontal: 2),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : (isDark
                                    ? const Color(0xFF1E293B)
                                    : const Color(0xFFF1F5F9)),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : (isDark
                                      ? const Color(0xFF334155)
                                      : const Color(0xFFE2E8F0)),
                              width: isSelected ? 1.5 : 1.0,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.35),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    )
                                  ]
                                : null,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  dayName,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.grey.shade300
                                            : const Color(0xFF334155)),
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  dayNumber,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.white
                                            : const Color(0xFF0F172A)),
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  monthName,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.9)
                                        : (isDark
                                            ? Colors.grey.shade400
                                            : Colors.grey.shade600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                // Custom Date Picker button
                Padding(
                  padding: const EdgeInsets.only(right: 4.0),
                  child: InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: controller.chartSelectedDate.value,
                        firstDate:
                            DateTime.now().subtract(const Duration(days: 30)),
                        lastDate: DateTime.now().add(const Duration(days: 90)),
                      );
                      if (picked != null) {
                        controller.chartSelectedDate.value = picked;
                        controller.fetchScheduleForDate(picked);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 58,
                      height: 72,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E293B)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                          width: 1.0,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.calendar_month_rounded,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'More',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSportTabs(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final selectedSport = controller.selectedSportFilter.value;
      final isPickleball = selectedSport == 'PICKLEBALL';

      return Container(
        height: 44,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(25),
        ),
        child: Stack(
          children: [
            // Smooth Sliding Green Pill Indicator
            AnimatedAlign(
              alignment:
                  isPickleball ? Alignment.centerLeft : Alignment.centerRight,
              duration: const Duration(milliseconds: 250),
              curve: Curves.fastOutSlowIn,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1.0,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Tab Buttons & Text Layer
            Row(
              children: [
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => controller.setSportFilter('PICKLEBALL'),
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('🏓', style: TextStyle(fontSize: 14)),
                            const SizedBox(width: 6),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: isPickleball
                                    ? Colors.white
                                    : (isDark
                                        ? Colors.grey.shade400
                                        : const Color(0xFF475569)),
                              ),
                              child: const Text('Pickleball'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => controller.setSportFilter('PADEL'),
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('🎾', style: TextStyle(fontSize: 14)),
                            const SizedBox(width: 6),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: !isPickleball
                                    ? Colors.white
                                    : (isDark
                                        ? Colors.grey.shade400
                                        : const Color(0xFF475569)),
                              ),
                              child: const Text('Padel'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildPickleCourtSubTabs(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final selectedSport = controller.selectedSportFilter.value;
      // Padel has only 1 court so no sub-tabs needed for Padel!
      if (selectedSport == 'PADEL') {
        return const SizedBox.shrink();
      }

      final selectedCourt = controller.selectedPickleCourtFilter.value;

      final options = [
        {'id': 'pickle_court_1', 'label': 'Court 1'},
        {'id': 'pickle_court_2', 'label': 'Court 2'},
        {'id': 'pickle_court_3', 'label': 'Court 3'},
      ];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Row(
            children: options.asMap().entries.map((entry) {
              final idx = entry.key;
              final opt = entry.value;
              final isSelected = selectedCourt == opt['id'];

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: idx == 0 ? 0 : 4.0,
                    right: idx == options.length - 1 ? 0 : 4.0,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        controller.selectedPickleCourtFilter.value = opt['id']!;
                        controller.chartCourtId.value = opt['id']!;
                        controller.fetchScheduleForDate(
                            controller.chartSelectedDate.value);
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : (isDark
                                  ? const Color(0xFF1E293B)
                                  : const Color(0xFFF1F5F9)),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : (isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFE2E8F0)),
                            width: isSelected ? 1.5 : 1.0,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.35),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            opt['label']!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark
                                      ? Colors.grey.shade300
                                      : const Color(0xFF334155)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      );
    });
  }

  Widget _buildCourtTimeSlotCard(
      BuildContext context, CourtModel court, bool isDark) {
    final slots = controller.getSlotsForCourt(court);
    final isPickleball = !court.name.toLowerCase().contains('padel') &&
        !court.id.toLowerCase().contains('padel');

    final String cStatus = court.status.trim().toUpperCase();
    final bool isMaintenance =
        cStatus == 'MAINTENANCE' || cStatus == 'UNDER_MAINTENANCE';
    final bool isBlocked =
        cStatus == 'BLOCKED' || cStatus == 'CLOSED' || cStatus == 'DISABLED';
    final bool isCourtDisabled = isMaintenance || isBlocked;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isCourtDisabled
            ? (isDark
                ? const Color(0xFF1E293B).withValues(alpha: 0.65)
                : const Color(0xFFF8FAFC))
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isCourtDisabled
              ? (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1))
              : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
          width: 1,
        ),
        boxShadow: isCourtDisabled
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Court Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Icon Container
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isCourtDisabled
                      ? Colors.grey.withValues(alpha: 0.2)
                      : (isPickleball
                          ? const Color(0xFF22C55E).withValues(alpha: 0.15)
                          : const Color(0xFF3B82F6).withValues(alpha: 0.15)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    isPickleball ? '🏓' : '🎾',
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Title & Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            court.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isCourtDisabled
                                  ? (isDark
                                      ? Colors.grey.shade400
                                      : Colors.grey.shade600)
                                  : (isDark
                                      ? AppColors.textPrimaryDark
                                      : const Color(0xFF0F172A)),
                            ),
                          ),
                        ),
                        if (isCourtDisabled) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isMaintenance
                                  ? (isDark
                                      ? const Color(0xFFD97706)
                                          .withValues(alpha: 0.2)
                                      : const Color(0xFFFEF3C7))
                                  : (isDark
                                      ? const Color(0xFFDC2626)
                                          .withValues(alpha: 0.2)
                                      : const Color(0xFFFEE2E2)),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isMaintenance
                                    ? const Color(0xFFD97706)
                                    : const Color(0xFFDC2626),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              isMaintenance ? 'MAINTENANCE' : 'BLOCKED',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                color: isMaintenance
                                    ? const Color(0xFFD97706)
                                    : const Color(0xFFDC2626),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${court.surfaceType} • ${court.city}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // Top Right Indicators (Available, Booked, N/A)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: _buildTopRightLegendIndicators(context, isDark),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Time Slot Chips Grid (Dynamic Aspect Ratio & Cross Axis Count)
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final crossCount = w > 600 ? 4 : 3;
              final aspect = w > 600 ? 2.6 : (w < 340 ? 1.95 : 2.25);

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossCount,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 7,
                  childAspectRatio: aspect,
                ),
                itemCount: slots.length,
                itemBuilder: (context, index) {
                  return _buildTimeSlotChip(
                      context, court, slots[index], isDark);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  String _formatShortSlotRange(String startTimeStr, String endTimeStr) {
    final sParts = startTimeStr.split(':');
    final eParts = endTimeStr.split(':');
    final startH = int.tryParse(sParts[0]) ?? 6;
    final startM = sParts.length > 1 ? (int.tryParse(sParts[1]) ?? 0) : 0;
    final endH = int.tryParse(eParts[0]) ?? 6;
    final endM = eParts.length > 1 ? (int.tryParse(eParts[1]) ?? 0) : 0;

    final start12 = startH == 0 ? 12 : (startH > 12 ? startH - 12 : startH);
    final end12 = endH == 0 ? 12 : (endH > 12 ? endH - 12 : endH);

    final startMinStr = startM > 0 ? ':${startM.toString().padLeft(2, '0')}' : '';
    final endMinStr = endM > 0 ? ':${endM.toString().padLeft(2, '0')}' : '';
    final period = (endH >= 12 && endH < 24) ? 'pm' : 'am';

    return '$start12$startMinStr - $end12$endMinStr $period';
  }

  Widget _buildTimeSlotChip(
    BuildContext context,
    CourtModel court,
    SlotAvailabilityItem slot,
    bool isDark,
  ) {
    Color bgColor;
    Color borderColor;
    Color textColor;

    if (slot.isAvailable) {
      bgColor = isDark ? const Color(0xFF143823) : const Color(0xFFE8F5E9);
      borderColor = isDark ? const Color(0xFF22C55E) : const Color(0xFF4CAF50);
      textColor = isDark ? const Color(0xFF4ADE80) : const Color(0xFF1B5E20);
    } else if (slot.isBooked) {
      bgColor = isDark ? const Color(0xFF3B151E) : const Color(0xFFFFEBEE);
      borderColor = isDark ? const Color(0xFFF43F5E) : const Color(0xFFEF5350);
      textColor = isDark ? const Color(0xFFFB7185) : const Color(0xFFC62828);
    } else {
      bgColor = isDark ? const Color(0xFF1E293B) : const Color(0xFFF5F5F5);
      borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE0E0E0);
      textColor = isDark ? Colors.grey.shade500 : Colors.grey.shade600;
    }

    final rangeStr = _formatShortSlotRange(slot.startTime, slot.endTime);

    return InkWell(
      onTap: () {
        if (slot.isAvailable) {
          final selectedDate = controller.chartSelectedDate.value;
          final dateStr =
              '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
          Get.toNamed(
            Routes.bookSlot,
            arguments: {
              'court': court,
              'selectedDate': dateStr,
              'slotTime': slot.startTime,
              'durationMinutes': controller.selectedDurationMinutes.value,
            },
          );
        } else if (slot.isBooked) {
          ErrorHandler.showWarningSnackBar(
            'Slot Booked',
            'This slot ($rangeStr) is already booked. Please choose an available green slot.',
          );
        } else {
          ErrorHandler.showWarningSnackBar(
            'Slot Unavailable',
            'This slot ($rangeStr) is not available for booking.',
          );
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            rangeStr,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: textColor,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopRightLegendIndicators(BuildContext context, bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildCompactLegendDot(
          label: 'Available',
          color: isDark ? const Color(0xFF22C55E) : const Color(0xFF16A34A),
          bgColor: isDark ? const Color(0xFF143823) : const Color(0xFFDCFCE7),
        ),
        const SizedBox(width: 4),
        _buildCompactLegendDot(
          label: 'Booked',
          color: isDark ? const Color(0xFFF43F5E) : const Color(0xFFDC2626),
          bgColor: isDark ? const Color(0xFF3B151E) : const Color(0xFFFEE2E2),
        ),
        const SizedBox(width: 4),
        _buildCompactLegendDot(
          label: 'N/A',
          color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
          bgColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        ),
      ],
    );
  }

  Widget _buildCompactLegendDot({
    required String label,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCourtsView(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        children: [
          const Text('🏟️', style: TextStyle(fontSize: 42)),
          const SizedBox(height: 12),
          Text(
            'No Courts Available',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'No court pitches match your selected filter criteria.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color:
                  isDark ? AppColors.textSecondaryDark : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookedMatchesSection(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text('🏓', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Text(
                  'Booked Matches',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            Obx(() {
              final count = controller.bookedMatches.length;
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: Text(
                  '$count ${count == 1 ? "Match" : "Matches"}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 12),
        Obx(() {
          if (controller.isBookedMatchesLoading.value &&
              controller.bookedMatches.isEmpty) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color:
                    isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primary,
                  ),
                ),
              ),
            );
          }

          final matches = controller.bookedMatches;

          if (matches.isEmpty) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                color:
                    isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                children: [
                  const Text('🏟️', style: TextStyle(fontSize: 32)),
                  const SizedBox(height: 8),
                  Text(
                    'No Booked Matches Scheduled',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'There are no booked matches on this date for the selected sport.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color:
                          isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: matches
                .map((match) => _buildBookedMatchCard(context, match, isDark))
                .toList(),
          );
        }),
      ],
    );
  }

  Widget _buildBookedMatchCard(
      BuildContext context, BookedMatchModel match, bool isDark) {
    final currentUserId = AuthService.to.currentUser.value?.id;
    final isHost = currentUserId != null &&
        currentUserId.isNotEmpty &&
        match.hostId.isNotEmpty &&
        (currentUserId == match.hostId);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Get.toNamed(
            Routes.gameDetails,
            arguments: match.id,
          );
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header: Timing & Sport/Format Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('⏰', style: TextStyle(fontSize: 10.5)),
                        const SizedBox(width: 4),
                        Text(
                          match.formattedTime.isNotEmpty
                              ? match.formattedTime
                              : '${match.startTime} - ${match.endTime}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${match.sport} • ${match.format}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Title & Court Name
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          match.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color:
                                isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '📍 ${match.courtName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? Colors.grey.shade400
                                : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '🟢 ${match.availableSlots} Slots Left',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Host Info & Join Action
              Row(
                children: [
                  ClipOval(
                    child: ImageUtils.isValidNetworkUrl(match.hostAvatarUrl)
                        ? CachedNetworkImage(
                            imageUrl: ImageUtils.resolveImageUrl(
                                match.hostAvatarUrl)!,
                            width: 26,
                            height: 26,
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) => Container(
                              width: 26,
                              height: 26,
                              color: AppColors.primary.withValues(alpha: 0.2),
                              child: const Center(
                                child:
                                    Text('👤', style: TextStyle(fontSize: 12)),
                              ),
                            ),
                          )
                        : Container(
                            width: 26,
                            height: 26,
                            color: AppColors.primary.withValues(alpha: 0.2),
                            child: const Center(
                              child: Text('👤', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isHost ? 'Hosted by You' : match.hostName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.grey.shade300
                                : const Color(0xFF334155),
                          ),
                        ),
                        if (match.entryFee > 0)
                          Text(
                            '₹${match.entryFee.toStringAsFixed(0)} / slot',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? AppColors.primaryLight
                                  : AppColors.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color:
                          isHost ? const Color(0xFF64748B) : AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        if (!isHost)
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                      ],
                    ),
                    child: Text(
                      isHost ? 'Manage' : 'View Match',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
