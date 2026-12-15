int _safeInt(dynamic val) {
  if (val == null) return 0;
  if (val is int) return val;
  if (val is num) return val.toInt();
  final s = val.toString().trim();
  return int.tryParse(s) ?? 0;
}

double _safeDouble(dynamic val) {
  if (val == null) return 0.0;
  if (val is double) return val;
  if (val is num) return val.toDouble();
  final s = val.toString().trim();
  return double.tryParse(s) ?? 0.0;
}

String _safeString(dynamic val) {
  if (val == null) return '';
  final s = val.toString().trim();
  if (s.toLowerCase() == 'null') return '';
  return s;
}

bool _safeBool(dynamic val) {
  if (val == null) return false;
  if (val is bool) return val;
  if (val is num) return val == 1;
  final s = val.toString().trim().toLowerCase();
  return s == 'true' || s == '1' || s == 'yes';
}

List<String> _parseStringList(dynamic val) {
  if (val == null) return [];
  if (val is List) {
    return val
        .map((e) => e?.toString().trim() ?? '')
        .where((e) => e.isNotEmpty && e.toLowerCase() != 'null')
        .toList();
  }
  if (val is String) {
    final s = val.trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return [];
    if (s.startsWith('[') && s.endsWith(']')) {
      return s
          .substring(1, s.length - 1)
          .split(',')
          .map((e) => e.replaceAll('"', '').replaceAll("'", '').trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [s];
  }
  return [];
}

class AllCoachesResponse {
  final bool success;
  final String message;
  final List<AllCoachModel> coaches;
  final int currentPage;
  final int lastPage;
  final int total;
  final int perPage;

  AllCoachesResponse({
    required this.success,
    required this.message,
    required this.coaches,
    this.currentPage = 1,
    this.lastPage = 1,
    this.total = 0,
    this.perPage = 10,
  });

  factory AllCoachesResponse.fromJson(Map<String, dynamic> json) {
    final dynamic rawData = json['data'] ?? json;
    dynamic coachesSource;
    int currentPage = 1;
    int lastPage = 1;
    int total = 0;
    int perPage = 10;

    if (rawData is Map<String, dynamic>) {
      coachesSource = rawData['coaches'] ?? rawData['data'] ?? rawData;
    } else if (rawData is List) {
      coachesSource = rawData;
    }

    List<dynamic> list = [];

    if (coachesSource is Map<String, dynamic>) {
      currentPage = _safeInt(coachesSource['current_page']);
      lastPage = _safeInt(coachesSource['last_page']);
      total = _safeInt(coachesSource['total']);
      perPage = _safeInt(coachesSource['per_page']);

      if (coachesSource['data'] is List) {
        list = coachesSource['data'] as List;
      }
    } else if (coachesSource is List) {
      list = coachesSource;
      total = list.length;
    }

    final List<AllCoachModel> parsedCoaches = [];
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        try {
          parsedCoaches.add(AllCoachModel.fromJson(item));
        } catch (e, stack) {
          print('⚠️ [AllCoachesResponse] Error parsing coach: $e\nData: $item\n$stack');
        }
      } else if (item is Map) {
        try {
          parsedCoaches.add(AllCoachModel.fromJson(Map<String, dynamic>.from(item)));
        } catch (e, stack) {
          print('⚠️ [AllCoachesResponse] Error parsing coach: $e\nData: $item\n$stack');
        }
      }
    }

    return AllCoachesResponse(
      success: json['success'] == true || parsedCoaches.isNotEmpty,
      message: _safeString(json['message']),
      coaches: parsedCoaches,
      currentPage: currentPage > 0 ? currentPage : 1,
      lastPage: lastPage > 0 ? lastPage : 1,
      total: total > 0 ? total : parsedCoaches.length,
      perPage: perPage > 0 ? perPage : 10,
    );
  }
}

class AllCoachModel {
  final int coachId;
  final int userId;
  final String coachName;
  final String coachImageUrl;
  final double rating;
  final int totalReviews;
  final List<String> genderPreference;
  final List<String> specialization;
  final String coachingExperienceSummary;
  final String certificationSummary;
  final String certificateUrl;
  final List<String> languageSpoken;
  final String availabilitySummary;
  final String distance;
  final String location;
  final double? hourlySessionRate;
  final String? currency;
  final String hourlySessionRateDisplay;
  final bool blocked;

  AllCoachModel({
    required this.coachId,
    required this.userId,
    required this.coachName,
    required this.coachImageUrl,
    required this.rating,
    required this.totalReviews,
    required this.genderPreference,
    required this.specialization,
    required this.coachingExperienceSummary,
    required this.certificationSummary,
    this.certificateUrl = '',
    required this.languageSpoken,
    required this.availabilitySummary,
    required this.distance,
    required this.location,
    this.hourlySessionRate,
    this.currency,
    required this.hourlySessionRateDisplay,
    this.blocked = false,
  });

  factory AllCoachModel.fromJson(Map<String, dynamic> json) {
    final double parsedRating = _safeDouble(json['rating']);
    final int parsedReviews = _safeInt(json['total_reviews']);
    final double? parsedRate = json['hourly_session_rate'] != null
        ? _safeDouble(json['hourly_session_rate'])
        : null;

    final String dist = _safeString(json['distance']);

    String rateDisplay = _safeString(json['hourly_session_rate_display']);
    if (rateDisplay.isEmpty && parsedRate != null) {
      final cur = _safeString(json['currency']).isNotEmpty ? _safeString(json['currency']) : '\$';
      rateDisplay = '$cur ${parsedRate.toStringAsFixed(parsedRate.truncateToDouble() == parsedRate ? 0 : 2)}';
    }

    // Fallback for experience and certification
    String expSummary = _safeString(json['coaching_experience_summary']);
    String certSummary = _safeString(
      json['certificate_name'] ?? json['certi_filename'],
    );
    String certUrl = _safeString(
      json['certi_filename_url'] ??
          json['certificate_url'] ??
          json['certificate_file_url'] ??
          json['certi_url'],
    );
    if (json['coaching_experience'] is List &&
        (json['coaching_experience'] as List).isNotEmpty) {
      final firstExp = (json['coaching_experience'] as List).first;
      if (firstExp is Map) {
        if (expSummary.isEmpty || expSummary == '-') {
          expSummary = _safeString(firstExp['exp_level_name']);
        }
        if (certSummary.isEmpty || certSummary == '-') {
          certSummary = _safeString(
            firstExp['certificate_name'] ??
                firstExp['certi_filename'] ??
                firstExp['certificate_file'],
          );
        }
        if (certUrl.isEmpty) {
          certUrl = _safeString(
            firstExp['certi_filename_url'] ??
                firstExp['certificate_url'] ??
                firstExp['certificate_file_url'] ??
                firstExp['certi_url'],
          );
        }
      }
    }
    if (certSummary.isEmpty || certSummary == '-') {
      final fallbackSummary = _safeString(json['certification_summary']);
      if (fallbackSummary.isNotEmpty && fallbackSummary != expSummary) {
        certSummary = fallbackSummary;
      }
    }

    // Availability summary extraction
    String availSummary = _safeString(json['availability_summary']);
    if (availSummary.isEmpty && json['availability'] != null) {
      if (json['availability'] is List && (json['availability'] as List).isNotEmpty) {
        final firstAvail = (json['availability'] as List).first;
        if (firstAvail is Map) {
          final day = _safeString(firstAvail['service_days'] ?? firstAvail['day']);
          final start = _safeString(firstAvail['service_start_time'] ?? firstAvail['start_time']);
          final end = _safeString(firstAvail['service_end_time'] ?? firstAvail['end_time']);
          if (day.isNotEmpty || start.isNotEmpty) {
            availSummary = '$day $start - $end'.trim();
          }
        }
      } else if (json['availability'] is String) {
        availSummary = _safeString(json['availability']);
      }
    }

    final coachId = _safeInt(json['coach_id'] ?? json['id']);
    final userId = _safeInt(json['user_id'] ?? json['coach_user_id']);
    final name = _safeString(json['coach_name'] ?? json['name']);

    return AllCoachModel(
      coachId: coachId,
      userId: userId,
      coachName: name.isNotEmpty ? name : '-',
      coachImageUrl: _safeString(json['coach_image_url'] ?? json['image_url'] ?? json['company_image_url']),
      rating: parsedRating,
      totalReviews: parsedReviews,
      genderPreference: _parseStringList(json['gender_preference']),
      specialization: _parseStringList(json['specialization']),
      coachingExperienceSummary: expSummary.isNotEmpty ? expSummary : '-',
      certificationSummary: certSummary.isNotEmpty ? certSummary : '-',
      certificateUrl: certUrl,
      languageSpoken: _parseStringList(json['language_spoken']),
      availabilitySummary: availSummary.isNotEmpty ? availSummary : '-',
      distance: dist.isNotEmpty ? dist : '-',
      location: _safeString(json['location']).isNotEmpty ? _safeString(json['location']) : '-',
      hourlySessionRate: parsedRate,
      currency: _safeString(json['currency']),
      hourlySessionRateDisplay: rateDisplay.isNotEmpty ? rateDisplay : '-',
      blocked: _safeBool(json['is_availability_blocked']) ||
          _safeBool(json['blocked']) ||
          _safeBool(json['is_blocked']) ||
          _safeBool(json['is_block']),
    );
  }
}
