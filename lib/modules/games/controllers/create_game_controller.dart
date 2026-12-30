import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../repositories/games_repository.dart';
import '../datasources/games_remote_datasource.dart';
import '../../wallet/repositories/wallet_repository.dart';
import '../../wallet/datasources/wallet_remote_datasource.dart';
import '../../../data/models/court_model.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/errors/error_handler.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/constants/api_constants.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';

class CreateGameController extends GetxController {
  GamesRepository get repository {
    if (Get.isRegistered<GamesRepository>()) {
      return Get.find<GamesRepository>();
    }
    final dio = Get.find<DioClient>();
    final ds = GamesRemoteDataSource(dioClient: dio);
    return GamesRepository(remoteDataSource: ds);
  }

  bool get isOnline {
    if (Get.isRegistered<ConnectivityService>()) {
      return ConnectivityService.to.isConnected.value;
    }
    return true;
  }

  bool checkInternetConnection({String actionName = 'Pitch booking'}) {
    if (!isOnline) {
      ErrorHandler.showErrorSnackBar(
        'No Internet Connection',
        '$actionName requires an active internet connection to check court availability and proceed. Please turn on your mobile data or Wi-Fi and try again.',
      );
      return false;
    }
    return true;
  }

  WalletRepository get _walletRepo {
    if (Get.isRegistered<WalletRepository>()) {
      return Get.find<WalletRepository>();
    } else {
      final dio = Get.find<DioClient>();
      final ds = WalletRemoteDataSource(dioClient: dio);
      return WalletRepository(remoteDataSource: ds);
    }
  }

  late Razorpay _razorpay;

  final RxnString currentPaymentOrderId = RxnString();
  final RxnString currentRazorpayOrderId = RxnString();

  final formKey = GlobalKey<FormState>();

  final descriptionController = TextEditingController();

  final availableClubs = <ClubModel>[].obs;
  final Rx<ClubModel> selectedClub = ClubModel(
    id: 'smash_up_india_club',
    name: 'Smash Up India',
    city: 'Raipur',
    address: 'VIP Road, Raipur',
  ).obs;

  final availableCourts = <CourtModel>[].obs;
  final Rxn<CourtModel> selectedCourt = Rxn<CourtModel>();
  final RxString selectedGameTitle = 'Pickle'.obs;

  final Rxn<DateTime> selectedDate = Rxn<DateTime>();
  final Rxn<TimeOfDay> startTime = Rxn<TimeOfDay>();
  final Rxn<TimeOfDay> endTime = Rxn<TimeOfDay>();

  final selected30MinSlotsByDate = <String, Set<int>>{}.obs;

  List<SlotGroupModel> get slotGroups {
    if (selected30MinSlotsByDate.isEmpty) {
      return [];
    }

    final List<SlotGroupModel> allGroups = [];
    final sortedDateKeys = selected30MinSlotsByDate.keys.toList()..sort();

    for (final dateKey in sortedDateKeys) {
      final minsSet = selected30MinSlotsByDate[dateKey];
      if (minsSet == null || minsSet.isEmpty) continue;

      final dateParts = dateKey.split('-');
      if (dateParts.length != 3) continue;
      final slotDate = DateTime(
        int.parse(dateParts[0]),
        int.parse(dateParts[1]),
        int.parse(dateParts[2]),
      );

      final sortedMins = minsSet.toList()..sort();
      int groupStart = sortedMins.first;
      int groupEnd = groupStart + 30;

      for (int i = 1; i < sortedMins.length; i++) {
        final curr = sortedMins[i];
        if (curr == groupEnd) {
          // Continuous contiguous slot! Merge into current group
          groupEnd = curr + 30;
        } else {
          // Gap detected! Close previous group & start new group
          allGroups.add(SlotGroupModel(
            startMinutes: groupStart,
            endMinutes: groupEnd,
            date: slotDate,
          ));
          groupStart = curr;
          groupEnd = curr + 30;
        }
      }
      allGroups.add(SlotGroupModel(
        startMinutes: groupStart,
        endMinutes: groupEnd,
        date: slotDate,
      ));
    }

    return allGroups;
  }

  final isLoading = false.obs;
  final isLoadingCourts = false.obs;
  final isProcessing = false.obs;
  final paymentStatus = ''.obs;
  final errorMessage = ''.obs;

  final occupiedCourtSlots = <CourtSlotModel>[].obs;
  final isFetchingSlots = false.obs;
  final slotConflictWarning = RxnString();
  final conflictingSlot = Rxn<CourtSlotModel>();

  final selectedPaymentMethod = 'RAZORPAY'.obs;
  final walletBalance = 0.0.obs;

  static const double cctvRecordingExtraFee = 100.0;
  final RxBool recordVideoWithCctv = false.obs;

  int get durationMinutes {
    final groups = slotGroups;
    if (groups.isNotEmpty) {
      return groups.fold<int>(0, (sum, g) => sum + g.durationMinutes);
    }
    if (startTime.value != null && endTime.value != null) {
      final startM = startTime.value!.hour * 60 + startTime.value!.minute;
      var endM = endTime.value!.hour * 60 + endTime.value!.minute;
      if (endM <= startM) endM += 24 * 60;
      return endM - startM;
    }
    return 0;
  }

  double get basePitchAmount {
    final court = selectedCourt.value;
    final hourlyRate = court?.basePricePerHour ?? 1200.0;
    return (hourlyRate * (durationMinutes / 60.0)).roundToDouble();
  }

  double get cctvExtraAmount =>
      recordVideoWithCctv.value ? cctvRecordingExtraFee : 0.0;

  double get pitchBookingAmount => basePitchAmount + cctvExtraAmount;

  @override
  void onInit() {
    super.onInit();
    _initRazorpay();
    _populateCourts();
    loadVenues();
    fetchWalletBalance();

    if (Get.isRegistered<ConnectivityService>()) {
      ever(ConnectivityService.to.isConnected, (bool online) {
        if (online) {
          AppLogger.info(
              '📶 Connection restored in CreateGameController: Syncing venues and slots');
          loadVenues();
          fetchWalletBalance();
          fetchCourtAvailability();
        }
      });
    }

    selectedGameTitle.value = 'Pickle';
    resetBookingSelection();

    if (Get.arguments is Map) {
      final args = Get.arguments as Map;
      if (args['sport'] != null && args['sport'].toString().isNotEmpty) {
        selectedGameTitle.value = args['sport'].toString();
      }

      final targetId = args['courtId']?.toString().toLowerCase() ?? '';
      final targetName = args['courtName']?.toString().toLowerCase() ?? '';
      if (targetId.isNotEmpty || targetName.isNotEmpty) {
        final match = availableCourts.firstWhereOrNull(
          (c) =>
              (targetId.isNotEmpty && c.id.toLowerCase() == targetId) ||
              (targetName.isNotEmpty && c.name.toLowerCase() == targetName) ||
              (targetId.isNotEmpty && c.name.toLowerCase().contains(targetId)),
        );
        if (match != null) {
          selectedCourt.value = match;
        }
      }
    }
  }

  @override
  void onClose() {
    _razorpay.clear();
    descriptionController.dispose();
    super.onClose();
  }

  void _initRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  Future<void> loadVenues() async {
    if (!isOnline) {
      AppLogger.info('Offline mode: Using default Court courts');
      _populateCourts([]);
      return;
    }
    try {
      final fetchedClubs = await repository.getClubs();
      if (fetchedClubs.isNotEmpty) {
        availableClubs.assignAll(fetchedClubs);
        selectedClub.value = fetchedClubs.first;
      }
      final fetchedCourts =
          await repository.getCourts(clubId: selectedClub.value.id);
      _populateCourts(fetchedCourts);
    } catch (e) {
      AppLogger.warning('Error loading venues: $e');
      _populateCourts([]);
    }
  }

  Future<void> fetchFreshCourtsForBooking() async {
    isLoadingCourts.value = true;
    try {
      if (isOnline) {
        final fetchedCourts =
            await repository.getCourts(clubId: selectedClub.value.id);
        _populateCourts(fetchedCourts);
      } else {
        _populateCourts([]);
      }
    } catch (e) {
      AppLogger.warning('Error fetching fresh courts: $e');
      _populateCourts([]);
    } finally {
      await Future.delayed(const Duration(milliseconds: 600));
      isLoadingCourts.value = false;
    }
  }

  Future<void> onClubChanged(ClubModel club) async {
    selectedClub.value = club;
    try {
      final fetchedCourts = await repository.getCourts(clubId: club.id);
      _populateCourts(fetchedCourts);
    } catch (e) {
      AppLogger.warning('Error loading courts: $e');
      _populateCourts([]);
    }
  }

  void _populateCourts([List<CourtModel>? fetchedCourts]) {
    if (fetchedCourts != null && fetchedCourts.isNotEmpty) {
      availableCourts.assignAll(fetchedCourts);
    } else if (availableCourts.isEmpty) {
      final clubId = selectedClub.value.id.isNotEmpty
          ? selectedClub.value.id
          : 'smash_up_india_club';
      final clubName = selectedClub.value.name.isNotEmpty
          ? selectedClub.value.name
          : 'Smash Up India';

      final court1 = CourtModel(
        id: 'pickle_court_1',
        clubId: clubId,
        clubName: clubName,
        name: 'Court 1',
        surfaceType: 'Court',
        basePricePerHour: 1200.0,
        status: 'AVAILABLE',
        city: 'Raipur',
        address: 'VIP Road, Raipur',
      );

      final court2 = CourtModel(
        id: 'pickle_court_2',
        clubId: clubId,
        clubName: clubName,
        name: 'Court 2',
        surfaceType: 'Court',
        basePricePerHour: 1200.0,
        status: 'AVAILABLE',
        city: 'Raipur',
        address: 'VIP Road, Raipur',
      );

      final court3 = CourtModel(
        id: 'pickle_court_3',
        clubId: clubId,
        clubName: clubName,
        name: 'Court 3',
        surfaceType: 'Court',
        basePricePerHour: 1200.0,
        status: 'AVAILABLE',
        city: 'Raipur',
        address: 'VIP Road, Raipur',
      );

      final padel1 = CourtModel(
        id: 'padel_court_1',
        clubId: clubId,
        clubName: clubName,
        name: 'Padel Court 1',
        surfaceType: 'Court',
        basePricePerHour: 1200.0,
        status: 'AVAILABLE',
        city: 'Raipur',
        address: 'VIP Road, Raipur',
      );

      availableCourts.assignAll([court1, court2, court3, padel1]);
    }

    if (availableCourts.isNotEmpty) {
      final activeAvailable = availableCourts.firstWhereOrNull(
        (c) => c.status.toUpperCase() == 'AVAILABLE',
      );

      if (selectedCourt.value == null) {
        selectedCourt.value = activeAvailable ?? availableCourts.first;
      } else {
        final match = availableCourts.firstWhereOrNull(
          (c) =>
              (c.id == selectedCourt.value!.id ||
                  c.name == selectedCourt.value!.name) &&
              c.status.toUpperCase() == 'AVAILABLE',
        );
        selectedCourt.value = match ?? activeAvailable ?? availableCourts.first;
      }
      fetchCourtAvailability();
    }
  }

  Future<void> fetchWalletBalance() async {
    if (Get.isRegistered<AuthService>() && !AuthService.to.isPlayer) {
      walletBalance.value = 0.0;
      return;
    }
    if (!isOnline) {
      return;
    }
    try {
      final w = await _walletRepo.getWallet();
      walletBalance.value = w.balance;
    } catch (_) {
      walletBalance.value = 0.0;
    }
  }

  void selectCourt(CourtModel court) {
    final cStatus = court.status.toUpperCase();
    if (cStatus == 'MAINTENANCE' || cStatus == 'BLOCKED') {
      ErrorHandler.showWarningSnackBar(
        'Court Unavailable',
        '${court.name} is currently in $cStatus status and cannot be selected.',
      );
      return;
    }
    selectedCourt.value = court;
    fetchCourtAvailability();
  }

  String _resolveCourtId(CourtModel? court) {
    if (court == null) return 'pickle_court_1';
    final idLower = court.id.toLowerCase().trim();
    final nameLower = court.name.toLowerCase().trim();
    if (idLower.contains('padel') || nameLower.contains('padel')) {
      return idLower.contains('padel') ? court.id : 'padel_court_1';
    }
    if (idLower == 'pickle_court_3' ||
        idLower == 'court_3' ||
        idLower.contains('3') ||
        nameLower.contains('3')) {
      return 'pickle_court_3';
    }
    if (idLower == 'pickle_court_2' ||
        idLower == 'court_2' ||
        idLower.contains('2') ||
        nameLower.contains('2')) {
      return 'pickle_court_2';
    }
    if (idLower == 'pickle_court_1' ||
        idLower == 'court_1' ||
        idLower.contains('1') ||
        nameLower.contains('1')) {
      return 'pickle_court_1';
    }
    return court.id.isNotEmpty ? court.id : 'pickle_court_1';
  }

  String _resolveCourtName(CourtModel? court, String resolvedCourtId) {
    if (court != null && court.name.trim().isNotEmpty) {
      return court.name.trim();
    }
    switch (resolvedCourtId) {
      case 'padel_court_1':
        return 'Padel Court 1';
      case 'pickle_court_3':
        return 'Court 3';
      case 'pickle_court_2':
        return 'Court 2';
      case 'pickle_court_1':
      default:
        return 'Court 1';
    }
  }

  void switchToAlternateCourt() {
    final current = selectedCourt.value;
    final isPadelSelected =
        selectedGameTitle.value.trim().toLowerCase() == 'padel';

    final sameSportAlt = availableCourts.firstWhereOrNull(
      (c) {
        final isPadel = c.id.toLowerCase().contains('padel') ||
            c.name.toLowerCase().contains('padel');
        return isPadel == isPadelSelected &&
            c.id != current?.id &&
            c.name.toLowerCase() != current?.name.toLowerCase() &&
            c.status.toUpperCase() == 'AVAILABLE';
      },
    );

    final alt = sameSportAlt ??
        availableCourts.firstWhereOrNull(
          (c) =>
              c.id != current?.id &&
              c.name.toLowerCase() != current?.name.toLowerCase() &&
              c.status.toUpperCase() == 'AVAILABLE',
        );
    if (alt != null) {
      final isAltPadel = alt.id.toLowerCase().contains('padel') ||
          alt.name.toLowerCase().contains('padel');
      selectedGameTitle.value = isAltPadel ? 'Padel' : 'Pickle';
      selectCourt(alt);
    }
  }

  Future<void> fetchCourtAvailability() async {
    final court = selectedCourt.value;
    final date = selectedDate.value;
    if (court == null || date == null) {
      occupiedCourtSlots.clear();
      slotConflictWarning.value = null;
      conflictingSlot.value = null;
      return;
    }

    if (!isOnline) {
      occupiedCourtSlots.clear();
      slotConflictWarning.value = null;
      conflictingSlot.value = null;
      return;
    }

    final courtId = _resolveCourtId(court);
    final dateStr = AppDateUtils.formatIsoDate(date);

    isFetchingSlots.value = true;
    try {
      final slots = await repository.getCourtAvailability(courtId, dateStr);
      occupiedCourtSlots.assignAll(slots);
      recheckSlotCollision();
    } catch (e) {
      AppLogger.warning('Error fetching court slots: $e');
    } finally {
      isFetchingSlots.value = false;
    }
  }

  void recheckSlotCollision() {
    final court = selectedCourt.value;
    if (court != null) {
      final cStatus = court.status.toUpperCase();
      if (cStatus == 'MAINTENANCE' || cStatus == 'BLOCKED') {
        conflictingSlot.value = null;
        slotConflictWarning.value =
            '${court.name} is currently in $cStatus status and cannot be booked. Please select an active available court.';
        return;
      }
    }

    if (startTime.value == null ||
        endTime.value == null ||
        selectedDate.value == null) {
      slotConflictWarning.value = null;
      conflictingSlot.value = null;
      return;
    }

    final dateStr = AppDateUtils.formatIsoDate(selectedDate.value!);
    final startM = startTime.value!.hour * 60 + startTime.value!.minute;
    var endM = endTime.value!.hour * 60 + endTime.value!.minute;
    if (endM <= startM) {
      endM += 24 * 60;
    }

    CourtSlotModel? conflict;
    for (final slot in occupiedCourtSlots) {
      // Ignore slots from other dates or cancelled/rejected status
      if (slot.bookingDate.isNotEmpty && slot.bookingDate != dateStr) {
        continue;
      }
      final statusUpper = slot.status.toUpperCase();
      if (statusUpper == 'CANCELLED' ||
          statusUpper == 'REJECTED' ||
          statusUpper == 'EXPIRED') {
        continue;
      }

      final sStart = slot.startMinutes;
      final sEnd = slot.endMinutes;

      // Strict interval overlap test: start < sEnd && end > sStart
      // Back-to-back (start == sEnd or end == sStart) is allowed!
      if (startM < sEnd && endM > sStart) {
        conflict = slot;
        break;
      }
    }

    if (conflict != null) {
      conflictingSlot.value = conflict;
      final courtName = selectedCourt.value?.name ?? 'Court';
      final alt = availableCourts.firstWhereOrNull(
        (c) =>
            c.id != selectedCourt.value?.id &&
            c.name.toLowerCase() != selectedCourt.value?.name.toLowerCase(),
      );
      final altName = alt?.name ?? 'Court 2';

      slotConflictWarning.value =
          '$courtName is already booked (${conflict.startTime} - ${conflict.endTime}). '
          'Overlapping times cannot be booked on the same court. You can switch to $altName (separate court) or select a non-overlapping time slot (e.g. from ${conflict.endTime}).';
    } else {
      conflictingSlot.value = null;
      slotConflictWarning.value = null;
    }
  }

  bool get isSelectedTimeInPast {
    if (selectedDate.value == null || startTime.value == null) return false;
    final now = DateTime.now();
    final d = selectedDate.value!;
    final s = startTime.value!;
    final slotStart = DateTime(d.year, d.month, d.day, s.hour, s.minute);
    return slotStart.isBefore(now.subtract(const Duration(minutes: 1)));
  }

  void setToNextAvailableHour() {
    final now = DateTime.now();
    final nextStartHour = (now.hour + 1) % 24;
    startTime.value = TimeOfDay(hour: nextStartHour, minute: 0);
    final autoEndMinutes = (nextStartHour * 60 + 90) % (24 * 60);
    endTime.value =
        TimeOfDay(hour: autoEndMinutes ~/ 60, minute: autoEndMinutes % 60);
    recheckSlotCollision();
  }

  void updateDate(DateTime pickedDate) {
    selectedDate.value = pickedDate;
    fetchCourtAvailability();
  }

  void setSlotRange(TimeOfDay? newStart, TimeOfDay? newEnd) {
    startTime.value = newStart;
    endTime.value = newEnd;
    selected30MinSlotsByDate.clear();
    if (newStart != null && newEnd != null && selectedDate.value != null) {
      final dateIso = AppDateUtils.formatIsoDate(selectedDate.value!);
      final sM = newStart.hour * 60 + newStart.minute;
      var eM = newEnd.hour * 60 + newEnd.minute;
      if (eM <= sM) eM += 24 * 60;
      final set = <int>{};
      for (int m = sM; m < eM; m += 30) {
        set.add(m);
      }
      selected30MinSlotsByDate[dateIso] = set;
    }
    recheckSlotCollision();
  }

  void toggle30MinSlot(int startM, {required DateTime date}) {
    final dateIso = AppDateUtils.formatIsoDate(date);
    selectedDate.value = date;

    final dateSet = selected30MinSlotsByDate[dateIso] ?? <int>{};

    if (dateSet.contains(startM)) {
      dateSet.remove(startM);
      if (dateSet.isEmpty) {
        selected30MinSlotsByDate.remove(dateIso);
      } else {
        selected30MinSlotsByDate[dateIso] = Set<int>.from(dateSet);
      }
    } else {
      if (!isSlotAvailable(startM, startM + 30, date)) {
        return;
      }
      dateSet.add(startM);
      selected30MinSlotsByDate[dateIso] = Set<int>.from(dateSet);
    }

    final groups = slotGroups;
    if (groups.isNotEmpty) {
      startTime.value = groups.first.startTime;
      endTime.value = groups.last.endTime;
    } else {
      startTime.value = null;
      endTime.value = null;
    }
    recheckSlotCollision();
  }

  bool isSlotAvailable(int startM, int endM, DateTime date) {
    final now = DateTime.now();
    final isToday = date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
    final slotStartDt =
        DateTime(date.year, date.month, date.day, startM ~/ 60, startM % 60);

    if (isToday && slotStartDt.isBefore(now.subtract(const Duration(minutes: 1)))) {
      return false;
    }

    final dateIsoStr = AppDateUtils.formatIsoDate(date);
    for (final occ in occupiedCourtSlots) {
      if (occ.bookingDate.isNotEmpty && occ.bookingDate != dateIsoStr) {
        continue;
      }
      final sUpper = occ.status.toUpperCase();
      if (sUpper == 'CANCELLED' || sUpper == 'REJECTED' || sUpper == 'EXPIRED') {
        continue;
      }
      if (startM < occ.endMinutes && endM > occ.startMinutes) {
        return false;
      }
    }
    return true;
  }

  void clearSelectedSlots() {
    selected30MinSlotsByDate.clear();
    startTime.value = null;
    endTime.value = null;
    recheckSlotCollision();
  }

  void resetBookingSelection() {
    selected30MinSlotsByDate.clear();
    startTime.value = null;
    endTime.value = null;
    selectedDate.value = DateTime.now();
    recordVideoWithCctv.value = false;
    descriptionController.clear();
    slotConflictWarning.value = null;
    conflictingSlot.value = null;
  }

  void setDurationInMinutes(int minutes) {
    if (startTime.value == null) {
      final now = DateTime.now();
      final nextStartHour = (now.hour + 1) % 24;
      startTime.value = TimeOfDay(hour: nextStartHour, minute: 0);
    }
    final startM = startTime.value!.hour * 60 + startTime.value!.minute;
    final endM = (startM + minutes) % (24 * 60);
    endTime.value = TimeOfDay(hour: endM ~/ 60, minute: endM % 60);
    recheckSlotCollision();
  }

  void updateStartTime(TimeOfDay newStart, {bool autoAdjustEndTime = false}) {
    final startM = newStart.hour * 60 + newStart.minute;
    if (startM > 0 && startM < 6 * 60) {
      ErrorHandler.showErrorSnackBar(
        'Closed Hours',
        'Bookings are not allowed between 12:01 AM and 5:59 AM. Court open hours are 6:00 AM to 12:00 AM (midnight).',
      );
      return;
    }

    startTime.value = newStart;

    if (endTime.value == null || autoAdjustEndTime) {
      final autoEndMinutes = (startM + 60) % (24 * 60);
      endTime.value =
          TimeOfDay(hour: autoEndMinutes ~/ 60, minute: autoEndMinutes % 60);
    } else {
      final endM = endTime.value!.hour * 60 + endTime.value!.minute;
      if (endM <= startM) {
        final autoEndMinutes = (startM + 60) % (24 * 60);
        endTime.value =
            TimeOfDay(hour: autoEndMinutes ~/ 60, minute: autoEndMinutes % 60);
      }
    }
    recheckSlotCollision();
  }

  void updateEndTime(TimeOfDay newEnd) {
    if (startTime.value == null) {
      endTime.value = newEnd;
      recheckSlotCollision();
      return;
    }

    final startMinutes = startTime.value!.hour * 60 + startTime.value!.minute;
    var endMinutes = newEnd.hour * 60 + newEnd.minute;
    if (endMinutes == 0 && startMinutes >= 6 * 60) {
      endMinutes = 24 * 60; // 12:00 AM midnight
    }

    if (endMinutes > 0 && endMinutes < 6 * 60 && endMinutes != 24 * 60) {
      ErrorHandler.showErrorSnackBar(
        'Closed Hours',
        'Bookings are not allowed between 12:01 AM and 5:59 AM. Court open hours are 6:00 AM to 12:00 AM (midnight).',
      );
      return;
    }

    if (endMinutes <= startMinutes) {
      ErrorHandler.showErrorSnackBar(
        'Invalid End Time',
        'Pitch booking end time must be after start time (${AppDateUtils.formatTime(startTime.value!)})',
      );
      final autoEndMinutes = (startMinutes + 60) % (24 * 60);
      endTime.value =
          TimeOfDay(hour: autoEndMinutes ~/ 60, minute: autoEndMinutes % 60);
      recheckSlotCollision();
      return;
    }
    endTime.value = newEnd;
    recheckSlotCollision();
  }

  bool validateForm() {
    if (selectedGameTitle.value.trim().isEmpty) {
      ErrorHandler.showErrorSnackBar(
          'Validation Error', 'Please select a sport (Pickle or Padel)');
      return false;
    }

    if (selectedCourt.value == null) {
      ErrorHandler.showErrorSnackBar(
          'Validation Error', 'Please select a court');
      return false;
    }

    final court = selectedCourt.value!;
    final cStatus = court.status.toUpperCase();
    if (cStatus == 'MAINTENANCE' || cStatus == 'BLOCKED') {
      ErrorHandler.showErrorSnackBar(
        'Court Unavailable',
        '${court.name} is currently in $cStatus status and cannot be booked. Please select an active available court pitch.',
      );
      return false;
    }

    if (selectedDate.value == null && selected30MinSlotsByDate.isEmpty) {
      ErrorHandler.showErrorSnackBar(
          'Validation Error', 'Please select a booking date');
      return false;
    }

    if (selected30MinSlotsByDate.isEmpty && (startTime.value == null || endTime.value == null)) {
      ErrorHandler.showErrorSnackBar(
          'Validation Error', 'Please select at least one time slot');
      return false;
    }

    final err = AppDateUtils.validateGameTimes(
      selectedDate.value!,
      startTime.value!,
      endTime.value!,
    );

    if (err != null) {
      ErrorHandler.showErrorSnackBar('Validation Error', err);
      return false;
    }

    if (isSelectedTimeInPast) {
      ErrorHandler.showErrorSnackBar(
        'Past Time Selected',
        'Cannot book a court slot in the past. Match date and start time must be in the future.',
      );
      return false;
    }

    recheckSlotCollision();
    if (slotConflictWarning.value != null) {
      ErrorHandler.showErrorSnackBar(
        'Court Slot Conflict',
        slotConflictWarning.value!,
      );
      return false;
    }

    return true;
  }

  Future<void> proceedToCheckout() async {
    if (!checkInternetConnection(actionName: 'Pitch booking')) return;
    isProcessing.value = true;
    try {
      await fetchCourtAvailability();
      if (!validateForm()) return;
      Get.toNamed('/games/checkout');
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> executePaymentAndCreateGame() async {
    if (!checkInternetConnection(actionName: 'Pitch booking payment')) return;
    isProcessing.value = true;

    final court = selectedCourt.value;
    if (court != null) {
      final cStatus = court.status.toUpperCase();
      if (cStatus == 'MAINTENANCE' || cStatus == 'BLOCKED') {
        isProcessing.value = false;
        ErrorHandler.showErrorSnackBar(
          'Court Unavailable',
          '${court.name} is currently in $cStatus status and cannot be booked. Please select an active available court pitch.',
        );
        return;
      }
    }
    final userRole =
        AuthService.to.currentUser.value?.roleName?.toUpperCase() ?? '';
    final isManagerOrAdmin = userRole == 'MANAGER' || userRole == 'ADMIN';
    final fee = pitchBookingAmount;

    // Free booking or Manager/Admin
    if (fee <= 0 || isManagerOrAdmin) {
      paymentStatus.value = 'Confirming Pitch Booking...';
      await _createGameOnServer();
      return;
    }

    // Payment via Wallet
    if (selectedPaymentMethod.value == 'WALLET') {
      if (walletBalance.value < fee) {
        isProcessing.value = false;
        ErrorHandler.showErrorSnackBar(
          'Insufficient Wallet Balance',
          'Your wallet balance is ₹${walletBalance.value.toStringAsFixed(0)}. Please choose Razorpay to pay ₹${fee.toStringAsFixed(0)}.',
        );
        return;
      }
      isProcessing.value = false;
      _promptPinAndAuthorizeWalletPayment(fee: fee);
      return;
    }

    // Payment via Razorpay
    if (selectedPaymentMethod.value == 'RAZORPAY') {
      paymentStatus.value = 'Creating Razorpay Order...';

      try {
        final order = await repository.createMatchOrder(fee);

        currentRazorpayOrderId.value = order.orderId;

        final user = AuthService.to.currentUser.value;
        final contact =
            (user != null && user.phone.isNotEmpty) ? user.phone : '9876543210';
        final email = (user != null && user.email.isNotEmpty)
            ? user.email
            : 'player@smashupindia.com';

        final key =
            order.keyId.isNotEmpty ? order.keyId : ApiConstants.razorpayKey;

        final courtTitle = selectedCourt.value?.name ?? 'Court';
        final sportTitle = selectedGameTitle.value.trim().isNotEmpty
            ? selectedGameTitle.value.trim()
            : 'Pitch Reservation';
        final options = {
          'key': key,
          'amount':
              order.amountPaisa > 0 ? order.amountPaisa : (fee * 100).toInt(),
          'name': 'SMASH UP INDIA',
          'description': '$sportTitle Booking - $courtTitle',
          if (order.orderId.isNotEmpty &&
              !order.orderId.startsWith('rzp_order_mock_'))
            'order_id': order.orderId,
          'retry': {'enabled': true, 'max_count': 1},
          'prefill': {
            'contact': contact,
            'email': email,
          },
          'theme': {'color': '#2EA44F'},
        };

        paymentStatus.value = 'Opening Razorpay Gateway...';
        _razorpay.open(options);
      } catch (e) {
        isProcessing.value = false;
        ErrorHandler.showErrorSnackBar('Razorpay Order Failed', e);
      }
      return;
    }

    paymentStatus.value = 'Confirming Pitch Booking...';
    await _createGameOnServer();
  }

  void _promptPinAndAuthorizeWalletPayment({required double fee}) {
    final pinController = TextEditingController();

    Get.dialog(
      Builder(
        builder: (context) {
          return AlertDialog(
            backgroundColor: context.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: context.borderColor),
            ),
            title: Row(
              children: [
                const Icon(Icons.shield_rounded,
                    color: AppColors.primary, size: 24),
                const SizedBox(width: 8),
                Text('Authorize Payment',
                    style: TextStyle(color: context.textPrimary, fontSize: 18)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enter your 6-digit Wallet PIN to authorize pitch booking fee of ₹${fee.toStringAsFixed(0)}.',
                    style:
                        TextStyle(color: context.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: pinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    autofocus: true,
                    style: TextStyle(
                      color: context.textPrimary,
                      letterSpacing: 8,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: '••••••',
                      counterText: '',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: context.borderColor, width: 1.2),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: AppColors.primary, width: 1.8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: Text('Cancel',
                    style: TextStyle(color: context.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  final pin = pinController.text.trim();
                  if (pin.length != 6) {
                    ErrorHandler.showErrorSnackBar('Invalid PIN',
                        'Please enter your complete 6-digit PIN');
                    return;
                  }
                  Get.back();
                  isProcessing.value = true;
                  paymentStatus.value = 'Debiting Wallet & Confirming...';
                  _createGameOnServer(walletPin: pin);
                },
                child: const Text('Confirm Pay',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
      barrierDismissible: false,
    );
  }

  Future<void> processTestModePayment() async {
    isProcessing.value = true;
    paymentStatus.value = 'Preparing Quick Pitch Booking...';
    await Future.delayed(const Duration(milliseconds: 300));

    paymentStatus.value = 'Opening Razorpay Gateway (Test Mode)...';
    await Future.delayed(const Duration(milliseconds: 500));

    paymentStatus.value = 'Verifying Payment...';
    await Future.delayed(const Duration(milliseconds: 400));

    paymentStatus.value = 'Finalizing Pitch Booking...';
    await Future.delayed(const Duration(milliseconds: 400));

    final mockPaymentId = 'pay_mock_${DateTime.now().millisecondsSinceEpoch}';
    final mockOrderId =
        'rzp_order_mock_${DateTime.now().millisecondsSinceEpoch}';

    await _createGameOnServer(
      paymentId: mockPaymentId,
      razorpayOrderId: mockOrderId,
      razorpaySignature: 'mock_signature',
    );
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    paymentStatus.value = 'Payment Verified! Confirming Booking...';

    try {
      final razorpayOrderIdToUse =
          (response.orderId != null && response.orderId!.isNotEmpty)
              ? response.orderId!
              : (currentRazorpayOrderId.value ?? '');

      paymentStatus.value = 'Finalizing Pitch Booking...';
      await _createGameOnServer(
        paymentId: response.paymentId,
        razorpayOrderId: razorpayOrderIdToUse,
        razorpaySignature: response.signature,
      );
    } catch (e) {
      isProcessing.value = false;
      ErrorHandler.showErrorSnackBar('Booking Error', e);
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    isProcessing.value = false;
    AppLogger.error(
        '❌ Razorpay Payment Error: ${response.code} - ${response.message}');
    ErrorHandler.showErrorSnackBar(
      'Payment Failed',
      response.message ?? 'Payment was cancelled or failed.',
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    AppLogger.info('External wallet selected: ${response.walletName}');
  }

  Future<void> _createGameOnServer({
    String? paymentId,
    String? walletPin,
    String? razorpayOrderId,
    String? razorpaySignature,
  }) async {
    if (!checkInternetConnection(actionName: 'Pitch booking')) {
      isProcessing.value = false;
      return;
    }

    final court = selectedCourt.value;
    final courtId = _resolveCourtId(court);
    final courtName = _resolveCourtName(court, courtId);

    final dateStr = selectedDate.value != null
        ? AppDateUtils.formatIsoDate(selectedDate.value!)
        : AppDateUtils.formatIsoDate(
            DateTime.now().add(const Duration(days: 1)));
    final startStr = startTime.value != null
        ? AppDateUtils.format24HourTime(startTime.value!)
        : '18:00';
    final endStr = endTime.value != null
        ? AppDateUtils.format24HourTime(endTime.value!)
        : '19:30';

    final fee = pitchBookingAmount;
    final sportTitle = selectedGameTitle.value.trim().isNotEmpty
        ? selectedGameTitle.value.trim()
        : 'Pickle';
    final formatKey = sportTitle.toLowerCase() == 'padel' ? '5v5' : '11v11';

    final groups = slotGroups;
    final groupsPayload = groups.map((g) => g.toGroupJson()).toList();

    try {
      final newGame = await repository.createGame({
        'title': sportTitle,
        'clubId': selectedClub.value.id.isNotEmpty
            ? selectedClub.value.id
            : 'smash_up_india_club',
        'courtId': courtId,
        'courtName': courtName,
        'format': formatKey,
        'entryFee': fee,
        'matchDate': dateStr,
        'startTime': startStr,
        'endTime': endStr,
        if (groupsPayload.isNotEmpty) 'slotGroups': groupsPayload,
        'description': descriptionController.text.trim(),
        'cctvRecordingEnabled': recordVideoWithCctv.value,
        'paymentMethod': selectedPaymentMethod.value,
        if (walletPin != null && walletPin.isNotEmpty) 'walletPin': walletPin,
        if (paymentId != null) 'paymentReference': paymentId,
        if (paymentId != null) 'razorpayPaymentId': paymentId,
        if (razorpayOrderId != null) 'razorpayOrderId': razorpayOrderId,
        if (razorpaySignature != null) 'razorpaySignature': razorpaySignature,
      });

      await fetchWalletBalance();
      isProcessing.value = false;

      Get.offAllNamed(Routes.home);
      Get.toNamed('/payment/result', arguments: {
        'success': true,
        'amount': fee.toStringAsFixed(0),
        'gameTitle': newGame.title,
        'gameId': newGame.id,
      });
    } catch (e) {
      isProcessing.value = false;
      final msg = ErrorHandler.getErrorMessage(e);
      errorMessage.value = msg;
      if (msg.contains('already booked') ||
          msg.contains('Overlapping time slots') ||
          msg.contains('time slot')) {
        _showConflictDialogOnCheckout(msg);
      } else {
        ErrorHandler.showErrorSnackBar('Pitch Booking Error', e);
      }
    }
  }

  void _showConflictDialogOnCheckout(String errorMsg) {
    final courtName = selectedCourt.value?.name ?? 'Court';
    final alt = availableCourts.firstWhereOrNull(
      (c) =>
          c.id != selectedCourt.value?.id &&
          c.name.toLowerCase() != selectedCourt.value?.name.toLowerCase(),
    );
    final altName = alt?.name ?? 'Court 1';

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Pitch Already Booked',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
        ),
        content: Text(
          '$courtName is already booked for a match at your selected time slot.\n\nWould you like to switch to $altName or choose a different time?',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back(); // Close dialog
              Get.back(); // Return to CreateGameView
            },
            child: const Text('Change Booking Time'),
          ),
          if (alt != null)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () async {
                Get.back(); // Close dialog
                switchToAlternateCourt();
                await fetchCourtAvailability();
                Get.back(); // Return to CreateGameView
                ErrorHandler.showSuccessSnackBar(
                  'Court Updated to ${alt.name}',
                  'Switched to ${alt.name}. Please select an available time or proceed to checkout.',
                );
              },
              child: Text('Switch to ${alt.name}'),
            ),
        ],
      ),
      barrierDismissible: false,
    );
  }
}
