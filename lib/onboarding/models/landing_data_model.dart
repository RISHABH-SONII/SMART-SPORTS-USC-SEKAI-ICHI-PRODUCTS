class LandingDataModel {
  bool? success;
  String? type;
  Filtered? filtered;
  List<TimeSlots>? timeSlots;
  Data? data;

  LandingDataModel(
      {this.success, this.type, this.filtered, this.timeSlots, this.data});

  static List<String>? parseStringList(dynamic jsonVal) {
    if (jsonVal == null) return null;
    if (jsonVal is String) {
      return [jsonVal];
    }
    if (jsonVal is Iterable) {
      return jsonVal.map((v) => v.toString()).toList();
    }
    return null;
  }

  LandingDataModel.fromJson(Map<String, dynamic> json) {
    success = json['success'];
    type = json['type'];
    filtered = json['filtered'] != null
        ? Filtered.fromJson(json['filtered'])
        : null;
    if (json['time_slots'] != null) {
      timeSlots = <TimeSlots>[];
      json['time_slots'].forEach((v) {
        timeSlots!.add(TimeSlots.fromJson(v));
      });
    }
    data = json['data'] != null ? Data.fromJson(json['data']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['success'] = success;
    data['type'] = type;
    if (filtered != null) {
      data['filtered'] = filtered!.toJson();
    }
    if (timeSlots != null) {
      data['time_slots'] = timeSlots!.map((v) => v.toJson()).toList();
    }
    if (this.data != null) {
      data['data'] = this.data!.toJson();
    }
    return data;
  }
}

class Filtered {
  dynamic date;
  String? time;
  dynamic sportName;

  Filtered({this.date, this.time, this.sportName});

  Filtered.fromJson(Map<String, dynamic> json) {
    date = json['date'];
    time = json['time'];
    sportName = json['sport_name'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['date'] = date;
    data['time'] = time;
    data['sport_name'] = sportName;
    return data;
  }
}

class TimeSlots {
  String? startTime;
  String? endTime;

  TimeSlots({this.startTime, this.endTime});

  TimeSlots.fromJson(Map<String, dynamic> json) {
    startTime = json['start_time'];
    endTime = json['end_time'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['start_time'] = startTime;
    data['end_time'] = endTime;
    return data;
  }
}

class Data {
  List<MapData>? mapData;
  List<Clubs>? clubs;
  List<Coaches>? coaches;
  List<Coaches>? recommendedCoaches;
  List<Coaches>? trendingCoaches;
  List<Events>? events;

  Data({this.mapData, this.clubs, this.coaches, this.recommendedCoaches, this.trendingCoaches, this.events});

  Data.fromJson(Map<String, dynamic> json) {
    if (json['map_data'] != null) {
      mapData = <MapData>[];
      json['map_data'].forEach((v) {
        mapData!.add(MapData.fromJson(v));
      });
    }
    if (json['clubs'] != null) {
      clubs = <Clubs>[];
      json['clubs'].forEach((v) {
        clubs!.add(Clubs.fromJson(v));
      });
    }
    if (json['coaches'] != null) {
      coaches = <Coaches>[];
      json['coaches'].forEach((v) {
        coaches!.add(Coaches.fromJson(v));
      });
    }
    if (json['recommended_coaches'] != null) {
      recommendedCoaches = <Coaches>[];
      json['recommended_coaches'].forEach((v) {
        recommendedCoaches!.add(Coaches.fromJson(v));
      });
    }
    if (json['trending_coaches'] != null) {
      trendingCoaches = <Coaches>[];
      json['trending_coaches'].forEach((v) {
        trendingCoaches!.add(Coaches.fromJson(v));
      });
    }
    if (json['events'] != null) {
      events = <Events>[];
      json['events'].forEach((v) {
        events!.add(Events.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (mapData != null) {
      data['map_data'] = mapData!.map((v) => v.toJson()).toList();
    }
    if (clubs != null) {
      data['clubs'] = clubs!.map((v) => v.toJson()).toList();
    }
    if (coaches != null) {
      data['coaches'] = coaches!.map((v) => v.toJson()).toList();
    }
    if (recommendedCoaches != null) {
      data['recommended_coaches'] = recommendedCoaches!.map((v) => v.toJson()).toList();
    }
    if (trendingCoaches != null) {
      data['trending_coaches'] = trendingCoaches!.map((v) => v.toJson()).toList();
    }
    if (events != null) {
      data['events'] = events!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class MapData {
  int? clubId;
  int? branchId;
  String? branchName;
  double? distanceMiles;
  Coordinates? coordinates;
  MapAddress? address;
  int? rating;
  double? exactRating;
  int? discount;
  String? slotsStatus;

  MapData(
      {this.clubId,
      this.branchId,
      this.branchName,
      this.distanceMiles,
      this.coordinates,
      this.address,
      this.rating,
      this.exactRating,
      this.discount,
      this.slotsStatus});

  MapData.fromJson(Map<String, dynamic> json) {
    clubId = json['club_id'];
    branchId = json['branch_id'];
    branchName = json['branch_name'];
    distanceMiles = json['distance_miles'] != null ? (json['distance_miles'] as num).toDouble() : null;
    coordinates = json['coordinates'] != null
        ? Coordinates.fromJson(json['coordinates'])
        : null;
    address =
        json['address'] != null ? MapAddress.fromJson(json['address']) : null;
    final rawRating = json['rating'];
    rating = rawRating is num ? rawRating.round() : int.tryParse(rawRating?.toString() ?? '');
    exactRating = rawRating is num ? rawRating.toDouble() : double.tryParse(rawRating?.toString() ?? '');
    final rawDiscount = json['discount'] ?? json['max_discount'];
    discount = rawDiscount is num ? rawDiscount.toInt() : int.tryParse(rawDiscount?.toString() ?? '');
    slotsStatus = json['slots_status']?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['club_id'] = clubId;
    data['branch_id'] = branchId;
    data['branch_name'] = branchName;
    data['distance_miles'] = distanceMiles;
    if (coordinates != null) {
      data['coordinates'] = coordinates!.toJson();
    }
    if (address != null) {
      data['address'] = address!.toJson();
    }
    data['rating'] = exactRating ?? rating;
    data['discount'] = discount;
    if (slotsStatus != null) {
      data['slots_status'] = slotsStatus;
    }
    return data;
  }
}

class Coordinates {
  double? latitude;
  double? longitude;

  Coordinates({this.latitude, this.longitude});

  Coordinates.fromJson(Map<String, dynamic> json) {
    latitude = json['latitude'] != null ? (json['latitude'] as num).toDouble() : null;
    longitude = json['longitude'] != null ? (json['longitude'] as num).toDouble() : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    return data;
  }
}

class MapAddress {
  String? addressLine1;
  String? addressLine2;
  String? addressLine3;
  String? city;
  String? state;
  String? country;
  String? zipCode;
  String? fullAddress;

  MapAddress(
      {this.addressLine1,
      this.addressLine2,
      this.addressLine3,
      this.city,
      this.state,
      this.country,
      this.zipCode,
      this.fullAddress});

  MapAddress.fromJson(Map<String, dynamic> json) {
    addressLine1 = json['address_line_1'];
    addressLine2 = json['address_line_2'];
    addressLine3 = json['address_line_3'];
    city = json['city'];
    state = json['state'];
    country = json['country'];
    zipCode = json['zip_code'];
    fullAddress = json['full_address'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['address_line_1'] = addressLine1;
    data['address_line_2'] = addressLine2;
    data['address_line_3'] = addressLine3;
    data['city'] = city;
    data['state'] = state;
    data['country'] = country;
    data['zip_code'] = zipCode;
    data['full_address'] = fullAddress;
    return data;
  }
}

class Clubs {
  int? branchId;
  String? clubName;
  ClubAddressData? address;
  List<String>? sportsNames;
  int? rating;
  int? isFavourite;
  double? per30Mins;
  double? perHour;
  double? perDay;
  double? perWeek;
  double? perYear;
  String? clubBranchImage;
  String? clubBranchImageUrl;

  Clubs(
      {this.branchId,
      this.clubName,
      this.address,
      this.sportsNames,
      this.rating,
      this.isFavourite,
      this.per30Mins,
      this.perHour,
      this.perDay,
      this.perWeek,
      this.perYear,
      this.clubBranchImage,
      this.clubBranchImageUrl});

  Clubs.fromJson(Map<String, dynamic> json) {
    branchId = json['branch_id'];
    clubName = json['club_name'];
    address =
        json['address'] != null ? ClubAddressData.fromJson(json['address']) : null;
    sportsNames = LandingDataModel.parseStringList(json['sports_names']);
    rating = json['rating'];
    isFavourite = json['is_favourite'];
    per30Mins = (json['per_30_mins'] as num?)?.toDouble();
    perHour = (json['per_hour'] as num?)?.toDouble();
    perDay = (json['per_day'] as num?)?.toDouble();
    perWeek = (json['per_week'] as num?)?.toDouble();
    perYear = (json['per_year'] as num?)?.toDouble();
    clubBranchImage = json['club_branch_image'];
    clubBranchImageUrl = json['club_branch_image_url'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['branch_id'] = branchId;
    data['club_name'] = clubName;
    if (address != null) {
      data['address'] = address!.toJson();
    }
    data['sports_names'] = sportsNames;
    data['rating'] = rating;
    data['is_favourite'] = isFavourite;
    data['per_30_mins'] = per30Mins;
    data['per_hour'] = perHour;
    data['per_day'] = perDay;
    data['per_week'] = perWeek;
    data['per_year'] = perYear;
    data['club_branch_image'] = clubBranchImage;
    data['club_branch_image_url'] = clubBranchImageUrl;
    return data;
  }
}

class ClubAddressData {
  int? id;
  int? userId;
  String? zipCode;
  String? city;
  String? state;
  String? country;
  String? timeZone;
  String? addressLine1;
  String? addressLine2;
  String? addressLine3;
  double? latitude;
  double? longitude;
  int? isDeleted;
  String? createdAt;
  String? updatedAt;

  ClubAddressData(
      {this.id,
      this.userId,
      this.zipCode,
      this.city,
      this.state,
      this.country,
      this.timeZone,
      this.addressLine1,
      this.addressLine2,
      this.addressLine3,
      this.latitude,
      this.longitude,
      this.isDeleted,
      this.createdAt,
      this.updatedAt});

  ClubAddressData.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    userId = json['user_id'];
    zipCode = json['zip_code'];
    city = json['city'];
    state = json['state'];
    country = json['country'];
    timeZone = json['time_zone'];
    addressLine1 = json['address_line_1'];
    addressLine2 = json['address_line_2'];
    addressLine3 = json['address_line_3'];
    latitude = json['latitude'] != null ? (json['latitude'] as num).toDouble() : null;
    longitude = json['longitude'] != null ? (json['longitude'] as num).toDouble() : null;
    isDeleted = json['is_deleted'];
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['user_id'] = userId;
    data['zip_code'] = zipCode;
    data['city'] = city;
    data['state'] = state;
    data['country'] = country;
    data['time_zone'] = timeZone;
    data['address_line_1'] = addressLine1;
    data['address_line_2'] = addressLine2;
    data['address_line_3'] = addressLine3;
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    data['is_deleted'] = isDeleted;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    return data;
  }
}

class Coaches {
  int? coachId;
  String? companyLogo;
  String? coachName;
  double? rating;
  List<String>? sportType;
  String? currency;
  String? hourlySessionRate;

  Coaches(
      {this.coachId,
      this.companyLogo,
      this.coachName,
      this.rating,
      this.sportType,
      this.currency,
      this.hourlySessionRate});

  Coaches.fromJson(Map<String, dynamic> json) {
    coachId = json['coach_id'];
    companyLogo = json['company_logo'];
    coachName = json['coach_name'];
    rating = json['rating'] != null
    ? (json['rating'] as num).toDouble()
    : null;
    sportType = LandingDataModel.parseStringList(json['sport_type']);
    currency = json['currency'];
    hourlySessionRate = json['hourly_session_rate'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['coach_id'] = coachId;
    data['company_logo'] = companyLogo;
    data['coach_name'] = coachName;
    data['rating'] = rating;
    data['sport_type'] = sportType;
    data['currency'] = currency;
    data['hourly_session_rate'] = hourlySessionRate;
    return data;
  }
}

class Events {
  int? id;
  String? name;
  String? clubName;
  List<String>? sports;
  String? promotionalImageUrl;
  List<Sponsorships>? sponsorships;
  List<Slots>? slots;
  bool? isSubscribed;
  int? totalSlots;

  Events(
      {this.id,
      this.name,
      this.clubName,
      this.sports,
      this.promotionalImageUrl,
      this.sponsorships,
      this.slots,
      this.isSubscribed,
      this.totalSlots});

  Events.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    clubName = json['club_name'];
    sports = LandingDataModel.parseStringList(json['sports']);
    promotionalImageUrl = json['promotional_image_url'];
    if (json['sponsorships'] != null) {
      sponsorships = <Sponsorships>[];
      json['sponsorships'].forEach((v) {
        sponsorships!.add(Sponsorships.fromJson(v));
      });
    }
    if (json['slots'] != null) {
      slots = <Slots>[];
      json['slots'].forEach((v) {
        slots!.add(Slots.fromJson(v));
      });
    }
    isSubscribed = json['is_subscribed'];
    totalSlots = json['total_slots'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['club_name'] = clubName;
    data['sports'] = sports;
    data['promotional_image_url'] = promotionalImageUrl;
    if (sponsorships != null) {
      data['sponsorships'] = sponsorships!.map((v) => v.toJson()).toList();
    }
    if (slots != null) {
      data['slots'] = slots!.map((v) => v.toJson()).toList();
    }
    data['is_subscribed'] = isSubscribed;
    data['total_slots'] = totalSlots;
    return data;
  }
}

class Sponsorships {
  String? sponsershipFor;
  int? perDay;

  Sponsorships({this.sponsershipFor, this.perDay});

  Sponsorships.fromJson(Map<String, dynamic> json) {
    sponsershipFor = json['sponsership_for'];
    perDay = json['per_day'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['sponsership_for'] = sponsershipFor;
    data['per_day'] = perDay;
    return data;
  }
}

class Slots {
  int? sportId;
  String? clubName;
  String? date;
  String? startTime;
  String? endTime;
  int? slotCount;

  Slots(
      {this.sportId,
      this.clubName,
      this.date,
      this.startTime,
      this.endTime,
      this.slotCount});

  Slots.fromJson(Map<String, dynamic> json) {
    sportId = json['sport_id'];
    clubName = json['club_name'];
    date = json['date'];
    startTime = json['start_time'];
    endTime = json['end_time'];
    slotCount = json['slot_count'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['sport_id'] = sportId;
    data['club_name'] = clubName;
    data['date'] = date;
    data['start_time'] = startTime;
    data['end_time'] = endTime;
    data['slot_count'] = slotCount;
    return data;
  }
}
