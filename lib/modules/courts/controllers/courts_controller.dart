import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/network/dio_client.dart';
import '../../../data/models/court_model.dart';
import '../../../data/models/booking_model.dart';
import '../../../core/errors/error_handler.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/storage/preferences_service.dart';

class SlotAvailabilityItem {
  final int hour;
  final String startTime;
  final String endTime;
  final String status; // "AVAILABLE", "BOOKED", "PENDING", "UNAVAILABLE"
  final String? title;
  final String? source;
  final double price;
  final String? exactStartTime;
  final String? exactEndTime;
  final int? exactDurationMinutes;

  SlotAvailabilityItem({
    required this.hour,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.title,
    this.source,
    required this.price,
    this.exactStartTime,
    this.exactEndTime,
    this.exactDurationMinutes,
  });

  bool get isAvailable => status == 'AVAILABLE';
  bool get isBooked => status == 'BOOKED';
  bool get isPending => status == 'PENDING';
  bool get isUnavailable => status == 'UNAVAILABLE';

  String get formattedExactTimeRange {
    final startToUse = exactStartTime ?? startTime;
    final endToUse = exactEndTime ?? endTime;
    final formattedStart = AppDateUtils.formatTime(startToUse);
    final formattedEnd = AppDateUtils.formatTime(endToUse);

    if (exactDurationMinutes != null && exactDurationMinutes! > 0) {
      if (exactDurationMinutes! % 60 == 0) {
        final hrs = exactDurationMinutes! ~/ 60;
        return '$formattedStart - $formattedEnd ($hrs ${hrs == 1 ? "hr" : "hrs"})';
      }
      return '$formattedStart - $formattedEnd ($exactDurationMinutes mins)';
    }
    return '$formattedStart - $formattedEnd';
  }

  String get formattedDurationText {
    if (exactDurationMinutes != null && exactDurationMinutes! > 0) {
      if (exactDurationMinutes! % 60 == 0) {
        final hrs = exactDurationMinutes! ~/ 60;
        return '$hrs ${hrs == 1 ? "hr" : "hrs"} (${exactDurationMinutes!}m)';
      }
      return '${exactDurationMinutes!} mins';
    }
    return '30 mins (30m)';
  }
}

class CourtsController extends GetxController {
  final DioClient dioClient = Get.find<DioClient>();

  final RxList<CourtModel> courts = <CourtModel>[].obs;
  final RxList<BookingModel> bookings = <BookingModel>[].obs;
  final RxBool isLoading = false.obs;

  // Filter state
  final RxString selectedStatusFilter =
      'ALL'.obs; // ALL, AVAILABLE, MAINTENANCE, BLOCKED
  final RxString searchQuery = ''.obs;
  final RxString selectedSportFilter =
      'PICKLEBALL'.obs; // PICKLEBALL, PADEL, ALL
  final RxString selectedPickleCourtFilter =
      'pickle_court_1'.obs; // pickle_court_1, pickle_court_2, pickle_court_3
  final RxInt selectedDurationMinutes = 60.obs;

  static final List<CourtModel> officialCourts = [
    CourtModel(
      id: 'pickle_court_1',
      clubId: 'smash_up_india_club',
      name: 'Pickleball Court 1',
      surfaceType: 'Court',
      basePricePerHour: 1200.0,
      status: 'AVAILABLE',
      clubName: 'Smash Up India Sports Arena',
      address: 'Near Tech Park, Central Avenue',
      city: 'Mumbai',
    ),
    CourtModel(
      id: 'pickle_court_2',
      clubId: 'smash_up_india_club',
      name: 'Pickleball Court 2',
      surfaceType: 'Court',
      basePricePerHour: 1200.0,
      status: 'AVAILABLE',
      clubName: 'Smash Up India Sports Arena',
      address: 'Near Tech Park, Central Avenue',
      city: 'Mumbai',
    ),
    CourtModel(
      id: 'pickle_court_3',
      clubId: 'smash_up_india_club',
      name: 'Pickleball Court 3',
      surfaceType: 'Court',
      basePricePerHour: 1200.0,
      status: 'AVAILABLE',
      clubName: 'Smash Up India Sports Arena',
      address: 'Near Tech Park, Central Avenue',
      city: 'Mumbai',
    ),
    CourtModel(
      id: 'padel_court_1',
      clubId: 'smash_up_india_club',
      name: 'Padel Court 1',
      surfaceType: 'Court',
      basePricePerHour: 1200.0,
      status: 'AVAILABLE',
      clubName: 'Smash Up India Sports Arena',
      address: 'Near Tech Park, Central Avenue',
      city: 'Mumbai',
    ),
  ];

  // Schedule Chart state
  final RxString chartCourtId = 'pickle_court_1'.obs;
  final RxString chartDateFilter = 'TODAY'.obs; // TODAY, TOMORROW, CUSTOM
  final Rx<DateTime> chartSelectedDate = DateTime.now().obs;
  final RxList<Map<String, dynamic>> availabilityData =
      <Map<String, dynamic>>[].obs;
  final RxList<BookedMatchModel> bookedMatchesList = <BookedMatchModel>[].obs;
  final RxBool isScheduleLoading = false.obs;

  RxList<BookedMatchModel> get bookedMatches => bookedMatchesList;
  RxBool get isBookedMatchesLoading => isScheduleLoading;

  @override
  void onInit() {
    super.onInit();
    courts.assignAll(officialCourts);
    _loadCachedBookedMatches();
    fetchCourts();
    fetchScheduleForDate(DateTime.now());
  }

  void _loadCachedBookedMatches() {
    try {
      if (Get.isRegistered<PreferencesService>()) {
        final prefs = Get.find<PreferencesService>();
        final jsonStr = prefs.getString('cached_booked_matches');
        if (jsonStr != null && jsonStr.isNotEmpty) {
          final List<dynamic> raw = jsonDecode(jsonStr);
          bookedMatchesList.assignAll(
            raw.map((e) => BookedMatchModel.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
          );
        }
      }
    } catch (e) {
      AppLogger.warning('Failed to load cached booked matches: $e');
    }
  }

  Future<void> fetchCourts() async {
    isLoading.value = true;
    try {
      final response = await dioClient.dio.get('/courts');
      final rawData = response.data is Map ? response.data['data'] : response.data;
      if (rawData is List && rawData.isNotEmpty) {
        final parsed = rawData
            .map((e) => CourtModel.fromJson(e as Map<String, dynamic>))
            .toList();
        courts.assignAll(parsed);
      } else {
        courts.assignAll(officialCourts);
      }
    } catch (e) {
      AppLogger.warning('Error fetching courts, using 4 official courts: $e');
      courts.assignAll(officialCourts);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchScheduleForDate(DateTime date) async {
    isScheduleLoading.value = true;
    final dateStr = AppDateUtils.formatIsoDate(date);
    final activeCourt = chartCourtId.value;

    try {
      final response = await dioClient.dio.get(
        '/courts/schedule',
        queryParameters: {'date': dateStr, 'courtId': activeCourt},
      );
      final raw = response.data is Map ? response.data['data'] : response.data;
      if (raw is List) {
        availabilityData.assignAll(
            raw.map((e) => Map<String, dynamic>.from(e as Map)).toList());
      } else {
        availabilityData.clear();
      }
    } catch (e) {
      AppLogger.warning('Error fetching court schedule: $e');
      availabilityData.clear();
    }

    try {
      final response = await dioClient.dio.get(
        '/courts/booked-matches',
        queryParameters: {
          'date': dateStr,
          'sport': selectedSportFilter.value,
        },
      );
      final raw = response.data is Map ? response.data['data'] : response.data;
      if (raw is List) {
        final parsed = raw
            .map((e) => BookedMatchModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        bookedMatchesList.assignAll(parsed);
        _cacheBookedMatches(raw);
      }
    } catch (e) {
      AppLogger.warning('Error fetching booked matches: $e');
    } finally {
      isScheduleLoading.value = false;
    }
  }

  void _cacheBookedMatches(List<dynamic> raw) {
    try {
      if (Get.isRegistered<PreferencesService>()) {
        final prefs = Get.find<PreferencesService>();
        prefs.setString('cached_booked_matches', jsonEncode(raw));
      }
    } catch (_) {}
  }

  void setChartDateFilter(String filter, BuildContext context) async {
    chartDateFilter.value = filter;
    final now = DateTime.now();
    if (filter == 'TODAY') {
      chartSelectedDate.value = DateTime(now.year, now.month, now.day);
    } else if (filter == 'TOMORROW') {
      chartSelectedDate.value =
          DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    } else if (filter == 'CUSTOM') {
      final picked = await showDatePicker(
        context: context,
        initialDate: chartSelectedDate.value,
        firstDate: DateTime(2020),
        lastDate: DateTime(2030),
      );
      if (picked != null) {
        chartSelectedDate.value = picked;
      }
    }
    fetchScheduleForDate(chartSelectedDate.value);
  }

  void setChartCourt(String courtId) {
    chartCourtId.value = courtId;
    fetchScheduleForDate(chartSelectedDate.value);
  }

  List<SlotAvailabilityItem> getSlotsForActiveCourt() {
    final activeCourtId = chartCourtId.value;
    final CourtModel? courtModel = courts.firstWhereOrNull(
      (c) => c.id.toLowerCase() == activeCourtId.toLowerCase(),
    );

    final courtStatus = courtModel?.status.toUpperCase() ?? 'AVAILABLE';
    final hourlyRate = courtModel?.basePricePerHour ?? 1200.0;
    final halfHourlyRate = hourlyRate / 2;

    final List<SlotAvailabilityItem> items = [];
    const slotsCount = 36; // 6 AM to 11:30 PM (36 half-hour slots)

    for (int i = 0; i < slotsCount; i++) {
      final hour = 6 + (i ~/ 2);
      final min = (i % 2) * 30;
      final actualHour = hour % 24;
      final startStr =
          '${actualHour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
      final endMins = actualHour * 60 + min + 30;
      final endH = (endMins ~/ 60) % 24;
      final endM = endMins % 60;
      final endStr =
          '${endH.toString().padLeft(2, '0')}:${endM.toString().padLeft(2, '0')}';

      if (courtStatus == 'MAINTENANCE' || courtStatus == 'BLOCKED') {
        items.add(SlotAvailabilityItem(
          hour: actualHour,
          startTime: startStr,
          endTime: endStr,
          status: 'UNAVAILABLE',
          title: courtStatus == 'MAINTENANCE'
              ? 'Court Maintenance'
              : 'Court Blocked',
          price: halfHourlyRate,
        ));
        continue;
      }

      Map<String, dynamic>? matchFound;
      final currentSlotStartM = actualHour * 60 + min;
      final currentSlotEndM = currentSlotStartM + 30;

      for (final slot in availabilityData) {
        final sCourt = (slot['courtId'] ?? slot['court_id'] ?? '')
            .toString()
            .toLowerCase();
        if (sCourt.isNotEmpty && sCourt != activeCourtId.toLowerCase()) {
          continue;
        }

        final status = (slot['status'] ?? '').toString().toUpperCase();
        final approval =
            (slot['approvalStatus'] ?? slot['approval_status'] ?? '')
                .toString()
                .toUpperCase();
        if (status == 'CANCELLED' || approval == 'REJECTED') continue;

        final rawStart =
            (slot['startTime'] ?? slot['start_time'] ?? '').toString();
        final rawEnd = (slot['endTime'] ?? slot['end_time'] ?? '').toString();

        if (rawStart.isNotEmpty) {
          final sParts = rawStart.split(':');
          final sH = int.tryParse(sParts[0]) ?? 0;
          final sMin = sParts.length > 1 ? (int.tryParse(sParts[1]) ?? 0) : 0;
          final apiStartM = sH * 60 + sMin;

          var apiEndM = apiStartM + 60;
          if (rawEnd.isNotEmpty) {
            final eParts = rawEnd.split(':');
            final eH = int.tryParse(eParts[0]) ?? (sH + 1);
            final eMin = eParts.length > 1 ? (int.tryParse(eParts[1]) ?? 0) : 0;
            apiEndM = eH * 60 + eMin;
          }

          if (currentSlotStartM < apiEndM && currentSlotEndM > apiStartM) {
            matchFound = slot;
            break;
          }
        }
      }

      if (matchFound != null) {
        final st = (matchFound['status'] ?? '').toString().toUpperCase();
        final title = (matchFound['title'] ?? 'Booked').toString();
        final isPending = st == 'PENDING';

        final rawStart =
            (matchFound['startTime'] ?? matchFound['start_time'] ?? '')
                .toString();
        final rawEnd =
            (matchFound['endTime'] ?? matchFound['end_time'] ?? '').toString();

        int? durationMins;
        if (rawStart.isNotEmpty && rawEnd.isNotEmpty) {
          try {
            final sParts = rawStart.split(':');
            final eParts = rawEnd.split(':');
            final sH = int.parse(sParts[0]);
            final sM = sParts.length > 1 ? int.parse(sParts[1]) : 0;
            final eH = int.parse(eParts[0]);
            final eM = eParts.length > 1 ? int.parse(eParts[1]) : 0;

            final startTotalMins = sH * 60 + sM;
            var endTotalMins = eH * 60 + eM;
            if (endTotalMins <= startTotalMins) {
              endTotalMins += 24 * 60;
            }
            durationMins = endTotalMins - startTotalMins;
          } catch (_) {}
        }

        items.add(SlotAvailabilityItem(
          hour: actualHour,
          startTime: startStr,
          endTime: endStr,
          status: isPending ? 'PENDING' : 'BOOKED',
          title: title,
          source: matchFound['source']?.toString(),
          price: halfHourlyRate,
          exactStartTime: rawStart.isNotEmpty ? rawStart : startStr,
          exactEndTime: rawEnd.isNotEmpty ? rawEnd : endStr,
          exactDurationMinutes: durationMins,
        ));
      } else {
        items.add(SlotAvailabilityItem(
          hour: actualHour,
          startTime: startStr,
          endTime: endStr,
          status: 'AVAILABLE',
          price: halfHourlyRate,
        ));
      }
    }

    return items;
  }

  int get activeCourtAvailableSlotsCount =>
      getSlotsForActiveCourt().where((s) => s.isAvailable).length;

  int get activeCourtBookedSlotsCount =>
      getSlotsForActiveCourt().where((s) => s.isBooked || s.isPending).length;

  int get activeCourtUnavailableSlotsCount =>
      getSlotsForActiveCourt().where((s) => s.isUnavailable).length;

  void setStatusFilter(String status) {
    selectedStatusFilter.value = status;
  }

  void setSearchQuery(String query) {
    searchQuery.value = query;
  }

  void setSportFilter(String sport) {
    selectedSportFilter.value = sport;
    if (sport == 'PICKLEBALL') {
      selectedPickleCourtFilter.value = 'pickle_court_1';
      chartCourtId.value = 'pickle_court_1';
    } else if (sport == 'PADEL') {
      chartCourtId.value = 'padel_court_1';
    }
    fetchScheduleForDate(chartSelectedDate.value);
  }

  void setDurationFilter(int minutes) {
    selectedDurationMinutes.value = minutes;
  }

  List<SlotAvailabilityItem> getSlotsForCourt(CourtModel court) {
    final courtStatus = court.status.toUpperCase();
    final hourlyRate = court.basePricePerHour;
    final halfHourlyRate = hourlyRate / 2;
    final courtId = court.id.toLowerCase();

    // 6 AM to 11:30 PM -> 36 half-hour slots (30-minute intervals)
    const slotsCount = 36;
    final List<SlotAvailabilityItem> slots = [];

    for (int i = 0; i < slotsCount; i++) {
      final hour = 6 + (i ~/ 2);
      final min = (i % 2) * 30;
      final actualHour = hour % 24;
      final startStr =
          '${actualHour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')}';
      final endMins = actualHour * 60 + min + 30;
      final endH = (endMins ~/ 60) % 24;
      final endM = endMins % 60;
      final endStr =
          '${endH.toString().padLeft(2, '0')}:${endM.toString().padLeft(2, '0')}';

      if (courtStatus == 'MAINTENANCE' || courtStatus == 'BLOCKED') {
        slots.add(SlotAvailabilityItem(
          hour: actualHour,
          startTime: startStr,
          endTime: endStr,
          status: 'UNAVAILABLE',
          price: halfHourlyRate,
        ));
        continue;
      }

      String slotStatus = 'AVAILABLE';
      bool isBookedInApi = false;

      final currentSlotStartM = actualHour * 60 + min;
      final currentSlotEndM = currentSlotStartM + 30;

      for (final slot in availabilityData) {
        final sCourt = (slot['courtId'] ?? slot['court_id'] ?? '')
            .toString()
            .toLowerCase();
        if (sCourt.isNotEmpty &&
            !courtId.contains(sCourt) &&
            !sCourt.contains(courtId)) {
          continue;
        }

        final status = (slot['status'] ?? '').toString().toUpperCase();
        final approval =
            (slot['approvalStatus'] ?? slot['approval_status'] ?? '')
                .toString()
                .toUpperCase();
        if (status == 'CANCELLED' || approval == 'REJECTED') continue;

        final rawStart =
            (slot['startTime'] ?? slot['start_time'] ?? '').toString();
        final rawEnd = (slot['endTime'] ?? slot['end_time'] ?? '').toString();

        if (rawStart.isNotEmpty) {
          final sParts = rawStart.split(':');
          final sH = int.tryParse(sParts[0]) ?? 0;
          final sMin = sParts.length > 1 ? (int.tryParse(sParts[1]) ?? 0) : 0;
          final apiStartM = sH * 60 + sMin;

          var apiEndM = apiStartM + 60;
          if (rawEnd.isNotEmpty) {
            final eParts = rawEnd.split(':');
            final eH = int.tryParse(eParts[0]) ?? (sH + 1);
            final eMin = eParts.length > 1 ? (int.tryParse(eParts[1]) ?? 0) : 0;
            apiEndM = eH * 60 + eMin;
          }

          if (currentSlotStartM < apiEndM && currentSlotEndM > apiStartM) {
            isBookedInApi = true;
            break;
          }
        }
      }

      if (isBookedInApi) {
        slotStatus = 'BOOKED';
      } else {
        slotStatus = 'AVAILABLE';
      }

      slots.add(SlotAvailabilityItem(
        hour: actualHour,
        startTime: startStr,
        endTime: endStr,
        status: slotStatus,
        price: halfHourlyRate,
      ));
    }

    return slots;
  }

  List<CourtModel> get filteredCourts {
    return courts.where((court) {
      final statusMatch = selectedStatusFilter.value == 'ALL' ||
          court.status.toUpperCase() == selectedStatusFilter.value;

      final sport = selectedSportFilter.value;
      bool sportMatch = true;
      if (sport == 'PICKLEBALL') {
        final name = court.name.toLowerCase();
        final id = court.id.toLowerCase();
        sportMatch = name.contains('pickle') ||
            id.contains('pickle') ||
            (!name.contains('padel') && !id.contains('padel'));

        if (sportMatch && selectedPickleCourtFilter.value != 'ALL') {
          final target = selectedPickleCourtFilter.value.toLowerCase();
          sportMatch =
              id.contains(target) || name.toLowerCase().contains(target);
        }
      } else if (sport == 'PADEL') {
        final name = court.name.toLowerCase();
        final id = court.id.toLowerCase();
        sportMatch = name.contains('padel') || id.contains('padel');
      }

      final query = searchQuery.value.trim().toLowerCase();
      final searchMatch = query.isEmpty ||
          court.name.toLowerCase().contains(query) ||
          court.surfaceType.toLowerCase().contains(query) ||
          court.clubName.toLowerCase().contains(query) ||
          court.city.toLowerCase().contains(query);

      return statusMatch && sportMatch && searchMatch;
    }).toList();
  }

  int get totalCount => courts.length;
  int get availableCount =>
      courts.where((c) => c.status.toUpperCase() == 'AVAILABLE').length;
  int get maintenanceCount =>
      courts.where((c) => c.status.toUpperCase() == 'MAINTENANCE').length;
  int get blockedCount =>
      courts.where((c) => c.status.toUpperCase() == 'BLOCKED').length;

  Future<void> bookCourt(
      String courtId, String date, String startTime, String endTime) async {
    final court = courts.firstWhereOrNull(
      (c) => c.id.toLowerCase() == courtId.toLowerCase(),
    );
    final status = (court?.status ?? '').toUpperCase();
    if (status == 'MAINTENANCE' || status == 'BLOCKED') {
      ErrorHandler.showWarningSnackBar(
        'Court Unavailable',
        '${court?.name ?? "Selected court"} is currently in $status status and cannot be booked.',
      );
      return;
    }

    isLoading.value = true;
    try {
      await dioClient.dio.post(
        '/bookings',
        data: {
          'courtId': courtId,
          'bookingDate': date,
          'startTime': startTime,
          'endTime': endTime,
        },
      );
      ErrorHandler.showSuccessSnackBar(
          'Booking Confirmed', 'Court pitch booked successfully!');
      fetchScheduleForDate(chartSelectedDate.value);
    } catch (e) {
      ErrorHandler.showErrorSnackBar('Booking Failed', e);
    } finally {
      isLoading.value = false;
    }
  }
}
