import 'package:flutter/material.dart';
import 'package:json_annotation/json_annotation.dart';
import '../../core/utils/app_date_utils.dart';

part 'court_model.g.dart';

double _parseDouble(dynamic value, [double defaultValue = 0.0]) {
  if (value == null) return defaultValue;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? defaultValue;
  return defaultValue;
}

class ClubModel {
  final String id;
  final String name;
  final String city;
  final String address;

  ClubModel({
    required this.id,
    required this.name,
    required this.city,
    required this.address,
  });

  factory ClubModel.fromJson(Map<String, dynamic> json) {
    return ClubModel(
      id: (json['id'] ?? json['club_id'] ?? '').toString(),
      name: (json['name'] ?? json['club_name'] ?? 'Smash Up India').toString(),
      city: (json['city'] ?? 'Raipur').toString(),
      address: (json['address'] ?? 'VIP Road, Raipur').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'city': city,
        'address': address,
      };
}

@JsonSerializable(createFactory: false)
class CourtModel {
  final String id;
  final String clubId;
  final String clubName;
  final String name;
  final String surfaceType;
  final double basePricePerHour;
  final String status;
  final String city;
  final String address;

  CourtModel({
    required this.id,
    required this.clubId,
    required this.clubName,
    required this.name,
    required this.surfaceType,
    required this.basePricePerHour,
    required this.status,
    required this.city,
    required this.address,
  });

  static String formatCourtName(String rawName, String id) {
    String nameStr = rawName
        .replaceAll(
            RegExp(r'\s*\(?3G\s*Turf\)?|\s*Turf', caseSensitive: false), '')
        .trim();
    final nameLower = nameStr.toLowerCase();
    final idLower = id.toLowerCase().trim();

    if (nameLower.contains('padel') || idLower.contains('padel')) {
      return nameStr.isNotEmpty ? nameStr : 'Padel Court 1';
    }
    if (nameLower.contains('pickle')) {
      return nameStr;
    }
    if (nameLower == 'court 1' ||
        idLower == 'pickle_court_1' ||
        idLower == 'court_1') {
      return 'Pickle Court 1';
    }
    if (nameLower == 'court 2' ||
        idLower == 'pickle_court_2' ||
        idLower == 'court_2') {
      return 'Pickle Court 2';
    }
    if (nameLower == 'court 3' ||
        idLower == 'pickle_court_3' ||
        idLower == 'court_3') {
      return 'Pickle Court 3';
    }
    if (nameLower.startsWith('court ')) {
      return nameStr.replaceFirst(
          RegExp(r'^court ', caseSensitive: false), 'Pickle Court ');
    }
    return nameStr.isNotEmpty ? nameStr : 'Pickle Court 1';
  }

  String get displayName => formatCourtName(name, id);

  factory CourtModel.fromJson(Map<String, dynamic> json) {
    final rawId = (json['id'] ?? json['court_id'] ?? '').toString();
    final rawName =
        (json['name'] ?? json['court_name'] ?? 'Court 1').toString();
    final parsedName = formatCourtName(rawName, rawId);

    final rawSurface =
        (json['surfaceType'] ?? json['surface'] ?? 'Court').toString();
    final cleanSurface = rawSurface
        .replaceAll(
            RegExp(r'\s*\(?3G\s*Turf\)?|\s*3G\s*Court|\s*Turf',
                caseSensitive: false),
            '')
        .trim();
    final finalSurface = cleanSurface.isEmpty ? 'Court' : cleanSurface;

    return CourtModel(
      id: rawId,
      clubId: (json['clubId'] ?? json['club_id'] ?? '').toString(),
      clubName:
          (json['clubName'] ?? json['club_name'] ?? 'Arena Court').toString(),
      name: parsedName,
      surfaceType: finalSurface,
      basePricePerHour: _parseDouble(
          json['basePricePerHour'] ??
              json['base_price'] ??
              json['base_price_per_hour'],
          0.0),
      status: (json['status'] ?? 'AVAILABLE').toString(),
      city: (json['city'] ?? 'Raipur').toString(),
      address: (json['address'] ?? '').toString(),
    );
  }

  CourtModel copyWith({
    String? id,
    String? clubId,
    String? clubName,
    String? name,
    String? surfaceType,
    double? basePricePerHour,
    String? status,
    String? city,
    String? address,
  }) {
    return CourtModel(
      id: id ?? this.id,
      clubId: clubId ?? this.clubId,
      clubName: clubName ?? this.clubName,
      name: name ?? this.name,
      surfaceType: surfaceType ?? this.surfaceType,
      basePricePerHour: basePricePerHour ?? this.basePricePerHour,
      status: status ?? this.status,
      city: city ?? this.city,
      address: address ?? this.address,
    );
  }

  Map<String, dynamic> toJson() => _$CourtModelToJson(this);
}

class BookedMatchModel {
  final String id;
  final String title;
  final String hostId;
  final String hostName;
  final String hostAvatarUrl;
  final String courtId;
  final String courtName;
  final String sport;
  final String format;
  final String matchDate;
  final String startTime;
  final String endTime;
  final String formattedTime;
  final int totalMaxSlots;
  final int totalJoinedSlots;
  final int availableSlots;
  final int teamAMax;
  final int teamAJoined;
  final int teamASlotsLeft;
  final int teamBMax;
  final int teamBJoined;
  final int teamBSlotsLeft;
  final String status;
  final double entryFee;

  BookedMatchModel({
    required this.id,
    required this.title,
    required this.hostId,
    required this.hostName,
    required this.hostAvatarUrl,
    required this.courtId,
    required this.courtName,
    required this.sport,
    required this.format,
    required this.matchDate,
    required this.startTime,
    required this.endTime,
    required this.formattedTime,
    required this.totalMaxSlots,
    required this.totalJoinedSlots,
    required this.availableSlots,
    required this.teamAMax,
    required this.teamAJoined,
    required this.teamASlotsLeft,
    required this.teamBMax,
    required this.teamBJoined,
    required this.teamBSlotsLeft,
    required this.status,
    required this.entryFee,
  });

  factory BookedMatchModel.fromJson(Map<String, dynamic> json) {
    return BookedMatchModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Match').toString(),
      hostId: (json['hostId'] ?? json['host_id'] ?? json['creator_id'] ?? '')
          .toString(),
      hostName: (json['hostName'] ??
              json['host_name'] ??
              json['creator_name'] ??
              'Host')
          .toString(),
      hostAvatarUrl: (json['hostAvatarUrl'] ??
              json['host_avatar_url'] ??
              json['avatar_url'] ??
              '')
          .toString(),
      courtId: (json['courtId'] ?? json['court_id'] ?? '').toString(),
      courtName: (json['courtName'] ?? json['court_name'] ?? 'Pickle Court')
          .toString(),
      sport: (json['sport'] ?? 'PICKLEBALL').toString(),
      format: (json['format'] ?? 'Doubles').toString(),
      matchDate: (json['matchDate'] ?? json['match_date'] ?? '').toString(),
      startTime: (json['startTime'] ?? json['start_time'] ?? '').toString(),
      endTime: (json['endTime'] ?? json['end_time'] ?? '').toString(),
      formattedTime:
          (json['formattedTime'] ?? json['formatted_time'] ?? '').toString(),
      totalMaxSlots: json['totalMaxSlots'] ?? json['total_max_slots'] ?? 4,
      totalJoinedSlots:
          json['totalJoinedSlots'] ?? json['total_joined_slots'] ?? 0,
      availableSlots: json['availableSlots'] ?? json['available_slots'] ?? 4,
      teamAMax: json['teamAMax'] ?? json['team_a_max'] ?? 2,
      teamAJoined: json['teamAJoined'] ?? json['team_a_joined'] ?? 0,
      teamASlotsLeft: json['teamASlotsLeft'] ?? json['team_a_slots_left'] ?? 2,
      teamBMax: json['teamBMax'] ?? json['team_b_max'] ?? 2,
      teamBJoined: json['teamBJoined'] ?? json['team_b_joined'] ?? 0,
      teamBSlotsLeft: json['teamBSlotsLeft'] ?? json['team_b_slots_left'] ?? 2,
      status: (json['status'] ?? 'OPEN_FOR_JOINING').toString(),
      entryFee: _parseDouble(json['entryFee'] ?? json['entry_fee'], 0.0),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'hostId': hostId,
        'hostName': hostName,
        'hostAvatarUrl': hostAvatarUrl,
        'courtId': courtId,
        'courtName': courtName,
        'sport': sport,
        'format': format,
        'matchDate': matchDate,
        'startTime': startTime,
        'endTime': endTime,
        'formattedTime': formattedTime,
        'totalMaxSlots': totalMaxSlots,
        'totalJoinedSlots': totalJoinedSlots,
        'availableSlots': availableSlots,
        'teamAMax': teamAMax,
        'teamAJoined': teamAJoined,
        'teamASlotsLeft': teamASlotsLeft,
        'teamBMax': teamBMax,
        'teamBJoined': teamBJoined,
        'teamBSlotsLeft': teamBSlotsLeft,
        'status': status,
        'entryFee': entryFee,
      };
}

class CourtSlotModel {
  final String id;
  final String courtId;
  final String bookingDate;
  final String startTime;
  final String endTime;
  final String status;
  final String title;
  final String source;

  CourtSlotModel({
    required this.id,
    required this.courtId,
    required this.bookingDate,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.title,
    required this.source,
  });

  factory CourtSlotModel.fromJson(Map<String, dynamic> json) {
    return CourtSlotModel(
      id: (json['id'] ?? '').toString(),
      courtId: (json['courtId'] ?? json['court_id'] ?? '').toString(),
      bookingDate:
          (json['bookingDate'] ?? json['booking_date'] ?? '').toString(),
      startTime: (json['startTime'] ?? json['start_time'] ?? '').toString(),
      endTime: (json['endTime'] ?? json['end_time'] ?? '').toString(),
      status: (json['status'] ?? 'CONFIRMED').toString(),
      title: (json['title'] ?? 'Court Booking').toString(),
      source: (json['source'] ?? 'BOOKING').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'courtId': courtId,
        'bookingDate': bookingDate,
        'startTime': startTime,
        'endTime': endTime,
        'status': status,
        'title': title,
        'source': source,
      };

  int get startMinutes {
    final parts = startTime.split(':');
    if (parts.length >= 2) {
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      return h * 60 + m;
    }
    return 0;
  }

  int get endMinutes {
    final parts = endTime.split(':');
    if (parts.length >= 2) {
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      return h * 60 + m;
    }
    return 0;
  }
}

class SlotGroupModel {
  final int startMinutes;
  final int endMinutes;
  final DateTime date;

  SlotGroupModel({
    required this.startMinutes,
    required this.endMinutes,
    required this.date,
  });

  int get durationMinutes => endMinutes - startMinutes;

  TimeOfDay get startTime => TimeOfDay(
        hour: (startMinutes ~/ 60) % 24,
        minute: startMinutes % 60,
      );

  TimeOfDay get endTime => TimeOfDay(
        hour: (endMinutes ~/ 60) % 24,
        minute: endMinutes % 60,
      );

  String get formattedStartTime => AppDateUtils.formatTime(startTime);
  String get formattedEndTime => AppDateUtils.formatTime(endTime);

  String get formattedTimeRange => '$formattedStartTime - $formattedEndTime';
  String get formattedDate => AppDateUtils.formatDate(date, format: 'EEE, dd MMM yyyy');
  String get matchDateIso => AppDateUtils.formatIsoDate(date);

  String get formattedDuration {
    final mins = durationMinutes;
    if (mins % 60 == 0) {
      final hrs = mins ~/ 60;
      return '$hrs ${hrs == 1 ? "hr" : "hrs"}';
    }
    return '$mins mins';
  }

  Map<String, dynamic> toGroupJson() {
    final sH = (startTime.hour).toString().padLeft(2, '0');
    final sM = (startTime.minute).toString().padLeft(2, '0');
    final eH = (endTime.hour).toString().padLeft(2, '0');
    final eM = (endTime.minute).toString().padLeft(2, '0');
    return {
      'matchDate': matchDateIso,
      'startTime': '$sH:$sM:00',
      'endTime': '$eH:$eM:00',
    };
  }
}

