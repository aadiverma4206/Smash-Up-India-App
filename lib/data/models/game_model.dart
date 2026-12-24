import 'package:json_annotation/json_annotation.dart';
import '../../core/utils/image_utils.dart';

part 'game_model.g.dart';

double _parseDouble(dynamic value, [double defaultValue = 0.0]) {
  if (value == null) return defaultValue;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? defaultValue;
  return defaultValue;
}

int _parseInt(dynamic value, [int defaultValue = 0]) {
  if (value == null) return defaultValue;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? defaultValue;
  return defaultValue;
}

String _parseCourtName(dynamic rawName, dynamic rawCourtId) {
  final nameStr = rawName?.toString().trim() ?? '';
  final idStr = rawCourtId?.toString().trim() ?? '';
  final nameLower = nameStr.toLowerCase();
  final idLower = idStr.toLowerCase();

  if (nameLower.contains('padel') || idLower.contains('padel')) {
    return nameStr.isNotEmpty ? nameStr : 'Padel Court 1';
  }
  if (nameLower.contains('court 3') ||
      idLower.contains('pickle_court_3') ||
      idLower.contains('court_3') ||
      idLower.endsWith('3')) {
    return 'Court 3';
  }
  if (nameLower.contains('court 2') ||
      idLower.contains('pickle_court_2') ||
      idLower.contains('court_2') ||
      idLower.endsWith('2')) {
    return 'Court 2';
  }
  if (nameLower.contains('court 1') ||
      idLower.contains('pickle_court_1') ||
      idLower.contains('court_1') ||
      idLower.endsWith('1')) {
    return 'Court 1';
  }
  if (nameLower.contains('pitch 1')) {
    return 'Court 1';
  }
  if (nameLower.contains('pitch 2')) {
    return 'Court 2';
  }
  if (nameStr.isNotEmpty) {
    return nameStr;
  }
  return 'Court 1';
}

@JsonSerializable(createFactory: false)
class GameRosterPlayerModel {
  final String userId;
  final String name;
  final String? profileImageUrl;
  final String team;
  final String position;
  final int ovr;
  final String paymentStatus;
  final String? phone;

  GameRosterPlayerModel({
    required this.userId,
    required this.name,
    this.profileImageUrl,
    required this.team,
    this.position = 'ST',
    this.ovr = 75,
    this.paymentStatus = 'PAID',
    this.phone,
  });

  factory GameRosterPlayerModel.fromJson(Map<String, dynamic> json) {
    return GameRosterPlayerModel(
      userId: (json['userId'] ?? json['user_id'] ?? '').toString(),
      name: (json['name'] ?? 'Player').toString(),
      profileImageUrl: (json['profileImageUrl'] ??
              json['profile_image_url'] ??
              json['avatar_url'])
          ?.toString()
          .sanitizedNetworkUrl,
      team: (json['team'] ?? 'TEAM_A').toString(),
      position:
          (json['position'] ?? json['player_position'] ?? 'ST').toString(),
      ovr: _parseInt(json['ovr'] ?? json['ovr_rating'], 75),
      paymentStatus: (json['paymentStatus'] ?? json['payment_status'] ?? 'PAID')
          .toString()
          .toUpperCase(),
      phone: json['phone']?.toString(),
    );
  }

  bool get isTeamA {
    final t = team.trim().toUpperCase();
    return t == 'TEAM_A' ||
        t == 'TEAM A' ||
        t == 'A' ||
        (t.endsWith('A') && !t.contains('TEAM_B') && !t.contains('B'));
  }

  bool get isTeamB {
    final t = team.trim().toUpperCase();
    return t == 'TEAM_B' ||
        t == 'TEAM B' ||
        t == 'B' ||
        (t.endsWith('B') && !t.contains('TEAM_A') && !t.contains('A'));
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'name': name,
        'profileImageUrl': profileImageUrl,
        'team': team,
        'position': position,
        'ovr': ovr,
        'paymentStatus': paymentStatus,
        'phone': phone,
      };
}

@JsonSerializable(createFactory: false)
class GameModel {
  final String id;
  final String title;
  final String clubId;
  final String clubName;
  final String? courtId;
  final String courtName;
  final String matchDate;
  final String startTime;
  final String endTime;
  final String status;
  final String format;
  final double perPlayerFee;
  final int maxPlayers;
  final int currentPlayers;
  final String skillRequirement;
  final String privacy;
  final String? creatorId;
  final String? creatorRoleName;
  final bool createdByPlayer;
  final String? creatorName;
  final int teamAScore;
  final int teamBScore;
  final String? winnerTeam;
  final String? userTeam;
  final String? userPosition;
  final String? description;
  final int? waitlistPosition;
  final List<GameRosterPlayerModel>? roster;
  final String? videoPlaybackUrl;
  final String? cancellationReason;
  final String? cancelledBy;
  final String? rejectionReason;
  final bool cctvRecordingEnabled;

  GameModel({
    required this.id,
    required this.title,
    required this.clubId,
    required this.clubName,
    this.courtId,
    required this.courtName,
    required this.matchDate,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.format = '11v11',
    required this.perPlayerFee,
    required this.maxPlayers,
    required this.currentPlayers,
    this.skillRequirement = 'INTERMEDIATE',
    this.privacy = 'PUBLIC',
    this.creatorId,
    this.creatorName,
    this.creatorRoleName,
    this.createdByPlayer = false,
    this.teamAScore = 0,
    this.teamBScore = 0,
    this.winnerTeam,
    this.userTeam,
    this.userPosition,
    this.description,
    this.waitlistPosition,
    this.roster,
    this.videoPlaybackUrl,
    this.cancellationReason,
    this.cancelledBy,
    this.rejectionReason,
    this.cctvRecordingEnabled = false,
  });

  String get hostDisplayName {
    if (creatorName != null && creatorName!.trim().isNotEmpty) {
      return creatorName!.trim();
    }
    if (roster != null && roster!.isNotEmpty) {
      if (creatorId != null && creatorId!.trim().isNotEmpty) {
        final creatorInRoster = roster!.firstWhere(
          (p) => p.userId == creatorId,
          orElse: () => roster!.first,
        );
        if (creatorInRoster.name.trim().isNotEmpty &&
            creatorInRoster.name.trim().toLowerCase() != 'player') {
          return creatorInRoster.name.trim();
        }
      }
      final firstPlayer = roster!.first;
      if (firstPlayer.name.trim().isNotEmpty &&
          firstPlayer.name.trim().toLowerCase() != 'player') {
        return firstPlayer.name.trim();
      }
    }
    if (createdByPlayer) {
      return 'Player';
    }
    return 'Manager';
  }

  double get entryFee => perPlayerFee;

  List<GameRosterPlayerModel> get teamA {
    if (roster == null) return [];
    return roster!.where((p) => p.isTeamA).toList();
  }

  List<GameRosterPlayerModel> get teamB {
    if (roster == null) return [];
    return roster!.where((p) => p.isTeamB).toList();
  }

  bool get isCancelled => status.toUpperCase() == 'CANCELLED';

  String get cancellationDisplayText {
    if (cancelledBy != null && cancelledBy!.trim().isNotEmpty) {
      final cb = cancelledBy!.trim().toUpperCase();
      if (cb == 'HOST' || cb == 'PLAYER') return 'Cancelled by Host Player';
      if (cb == 'MANAGER') return 'Cancelled by Court Manager';
      if (cb == 'ADMIN') return 'Cancelled by Admin';
      if (cb == 'SYSTEM') return 'Auto-Cancelled by System';
    }
    final reason = cancellationReason ?? rejectionReason ?? '';
    final reasonLower = reason.toLowerCase();
    if (reasonLower.contains('host') || reasonLower.contains('player')) {
      return 'Cancelled by Host Player';
    }
    if (reasonLower.contains('manager') || reasonLower.contains('Court')) {
      return 'Cancelled by Court Manager';
    }
    if (reasonLower.contains('auto')) {
      return 'Auto-Cancelled by System';
    }
    return 'Cancelled';
  }

  String get effectiveCancellationReason {
    final reason = cancellationReason ?? rejectionReason;
    if (reason != null && reason.trim().isNotEmpty) {
      return reason.trim();
    }
    return cancellationDisplayText;
  }

  factory GameModel.fromJson(Map<String, dynamic> json) {
    return GameModel(
      id: (json['id'] ?? json['game_id'] ?? '').toString(),
      title: (json['title'] ?? 'Pickle Match').toString(),
      clubId: (json['clubId'] ?? json['club_id'] ?? '').toString(),
      clubName: (json['clubName'] ?? json['club_name'] ?? 'Smash Up India')
          .toString(),
      courtId: json['courtId']?.toString() ?? json['court_id']?.toString(),
      courtName: _parseCourtName(
        json['courtName'] ?? json['court_name'],
        json['courtId'] ?? json['court_id'],
      ),
      matchDate: (json['matchDate'] ?? json['match_date'] ?? '').toString(),
      startTime: (json['startTime'] ?? json['start_time'] ?? '').toString(),
      endTime: (json['endTime'] ?? json['end_time'] ?? '').toString(),
      status: (json['status'] ?? 'OPEN_FOR_JOINING').toString(),
      format: (json['format'] ?? '11v11').toString(),
      perPlayerFee: _parseDouble(
          json['perPlayerFee'] ??
              json['entry_fee'] ??
              json['per_player_fee'] ??
              json['my_entry_fee'] ??
              json['entryFee'] ??
              json['fee'],
          200.0),
      maxPlayers: _parseInt(json['maxPlayers'] ?? json['max_players'], 22),
      currentPlayers:
          _parseInt(json['currentPlayers'] ?? json['current_players_count'], 0),
      skillRequirement: (json['skillRequirement'] ??
              json['skill_requirement'] ??
              'INTERMEDIATE')
          .toString(),
      privacy: (json['privacy'] ?? 'PUBLIC').toString(),
      creatorId:
          json['creatorId']?.toString() ?? json['creator_id']?.toString(),
      creatorName: json['creatorName']?.toString() ??
          json['creator_name']?.toString() ??
          json['hostName']?.toString() ??
          json['host_name']?.toString() ??
          json['playerName']?.toString() ??
          json['player_name']?.toString(),
      creatorRoleName: json['creatorRoleName']?.toString() ??
          json['creator_role_name']?.toString(),
      createdByPlayer:
          json['createdByPlayer'] ?? json['created_by_player'] ?? false,
      teamAScore: _parseInt(json['teamAScore'] ?? json['team_a_score'], 0),
      teamBScore: _parseInt(json['teamBScore'] ?? json['team_b_score'], 0),
      winnerTeam:
          json['winnerTeam']?.toString() ?? json['winner_team']?.toString(),
      userTeam: json['userTeam']?.toString() ?? json['user_team']?.toString(),
      userPosition:
          json['userPosition']?.toString() ?? json['user_position']?.toString(),
      description: json['description']?.toString(),
      waitlistPosition:
          json['waitlistPosition'] != null || json['waitlist_position'] != null
              ? _parseInt(json['waitlistPosition'] ?? json['waitlist_position'])
              : null,
      roster: json['roster'] != null
          ? (json['roster'] as List)
              .map((e) =>
                  GameRosterPlayerModel.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
      videoPlaybackUrl: json['videoPlaybackUrl']?.toString() ??
          json['video_playback_url']?.toString(),
      cancellationReason: json['cancellationReason']?.toString() ??
          json['cancellation_reason']?.toString(),
      cancelledBy:
          json['cancelledBy']?.toString() ?? json['cancelled_by']?.toString(),
      rejectionReason: json['rejectionReason']?.toString() ??
          json['rejection_reason']?.toString(),
      cctvRecordingEnabled: json['cctvRecordingEnabled'] == true ||
          json['cctv_recording_enabled'] == true,
    );
  }

  Map<String, dynamic> toJson() => _$GameModelToJson(this);
}
