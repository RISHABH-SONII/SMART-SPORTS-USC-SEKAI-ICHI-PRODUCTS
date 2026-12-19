class CommonUserSubscriptionResponse {
  final bool success;
  final CommonUserSubscriptionData? data;

  CommonUserSubscriptionResponse({required this.success, this.data});

  factory CommonUserSubscriptionResponse.fromJson(Map<String, dynamic> json) {
    return CommonUserSubscriptionResponse(
      success: json['success'] as bool? ?? false,
      data: json['data'] != null && json['data'] is Map<String, dynamic>
          ? CommonUserSubscriptionData.fromJson(
              json['data'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class CommonUserSubscriptionData {
  final List<SubscriptionItemModel> paidSubscriptions;
  final List<SubscriptionItemModel> unpaidSubscriptions;
  final SubscriptionUserModel? user;

  CommonUserSubscriptionData({
    required this.paidSubscriptions,
    required this.unpaidSubscriptions,
    this.user,
  });

  factory CommonUserSubscriptionData.fromJson(Map<String, dynamic> json) {
    var paidList = <SubscriptionItemModel>[];
    var rawPaidOrders = <Map<String, dynamic>>[];
    if (json['paid_subscriptions'] != null &&
        json['paid_subscriptions'] is List) {
      rawPaidOrders = (json['paid_subscriptions'] as List)
          .whereType<Map<String, dynamic>>()
          .toList();
    }

    // Sort orders so that 'Paid' payment_status comes before 'Pending' or 'Unapproved'
    rawPaidOrders.sort((a, b) {
      final statusA = (a['payment_status'] ?? '').toString().toLowerCase();
      final statusB = (b['payment_status'] ?? '').toString().toLowerCase();
      if (statusA == 'paid' && statusB != 'paid') return -1;
      if (statusA != 'paid' && statusB == 'paid') return 1;
      return 0;
    });

    final seenSlugs = <String>{};
    for (final rawOrder in rawPaidOrders) {
      final details = rawOrder['subscription_detail'];
      if (details is List && details.isNotEmpty) {
        for (final detail in details) {
          if (detail is Map<String, dynamic>) {
            final item = SubscriptionItemModel.fromPaidOrderDetailJson(
              rawOrder,
              detail,
            );
            final slugKey = item.nameSlug.isNotEmpty
                ? item.nameSlug
                : item.name;
            if (!seenSlugs.contains(slugKey)) {
              seenSlugs.add(slugKey);
              paidList.add(item);
            }
          }
        }
      }
    }

    var unpaidList = <SubscriptionItemModel>[];
    if (json['unpaid_subscriptions'] != null &&
        json['unpaid_subscriptions'] is List) {
      unpaidList = (json['unpaid_subscriptions'] as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => SubscriptionItemModel.fromJson(e, isPaid: false))
          .toList();
    }

    return CommonUserSubscriptionData(
      paidSubscriptions: paidList,
      unpaidSubscriptions: unpaidList,
      user: json['user'] != null && json['user'] is Map<String, dynamic>
          ? SubscriptionUserModel.fromJson(json['user'] as Map<String, dynamic>)
          : null,
    );
  }
}

class SubscriptionItemModel {
  final int id;
  final String userRole;
  final String iconName;
  final String name;
  final String nameSlug;
  final int sequenceNo;
  final String? description1;
  final String? description2;
  final String? stripeProductId;
  final String? stripePriceId;
  final String? paypalProductId;
  final String duration;
  final String amount;
  final int isActive;
  final int isDeleted;
  final String? createdAt;
  final String? updatedAt;
  final String? imageUrl;
  final bool isPaid;

  // Breakdown & Payment details (from API if available, or fallbacks)
  final double? discountAmount;
  final double? discountForReferral;
  final double? taxAmount;
  final double? grandTotalAmount;
  final double? totalAmount;
  final String? paymentMethod;
  final String? paymentStatus;
  final String? startDate;
  final String? endDate;
  final String? paymentDate;
  final String? paymentTime;
  final int? itemCount;
  final List<String> configuredItems;

  SubscriptionItemModel({
    required this.id,
    required this.userRole,
    required this.iconName,
    required this.name,
    required this.nameSlug,
    required this.sequenceNo,
    this.description1,
    this.description2,
    this.stripeProductId,
    this.stripePriceId,
    this.paypalProductId,
    required this.duration,
    required this.amount,
    required this.isActive,
    required this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.imageUrl,
    required this.isPaid,
    this.discountAmount,
    this.discountForReferral,
    this.taxAmount,
    this.grandTotalAmount,
    this.totalAmount,
    this.paymentMethod,
    this.paymentStatus,
    this.startDate,
    this.endDate,
    this.paymentDate,
    this.paymentTime,
    this.itemCount,
    this.configuredItems = const [],
  });

  factory SubscriptionItemModel.fromJson(
    Map<String, dynamic> json, {
    required bool isPaid,
  }) {
    double parsedAmount =
        double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0;

    // Check if branches/users/clubs array exists to derive itemCount and configuredItems
    int? count;
    List<String> configuredItems = [];
    if (json['branches'] is List && (json['branches'] as List).isNotEmpty) {
      final list = json['branches'] as List;
      count = list.length;
      for (var b in list) {
        if (b is Map && b['name'] != null && b['name'].toString().isNotEmpty) {
          configuredItems.add(b['name'].toString());
        }
      }
    } else if (json['users'] is List && (json['users'] as List).isNotEmpty) {
      final list = json['users'] as List;
      count = list.length;
      for (var u in list) {
        if (u is Map) {
          final fname = u['firstname']?.toString() ?? '';
          final lname = u['lastname']?.toString() ?? '';
          final fullName = '$fname $lname'.trim();
          if (fullName.isNotEmpty) {
            configuredItems.add(fullName);
          } else if (u['name'] != null && u['name'].toString().isNotEmpty) {
            configuredItems.add(u['name'].toString());
          }
        }
      }
    } else if (json['clubs'] is List && (json['clubs'] as List).isNotEmpty) {
      final list = json['clubs'] as List;
      count = list.length;
      for (var c in list) {
        if (c is Map && c['name'] != null && c['name'].toString().isNotEmpty) {
          configuredItems.add(c['name'].toString());
        }
      }
    }

    final slug = json['name_slug']?.toString() ?? '';
    final rawName = json['name']?.toString() ?? '';
    final name = _formatSubscriptionName(
      rawName.isNotEmpty ? rawName : _slugToName(slug),
    );

    return SubscriptionItemModel(
      id: json['id'] as int? ?? 0,
      userRole: json['user_role'] as String? ?? '',
      iconName: json['icon_name'] as String? ?? '',
      name: name,
      nameSlug: slug,
      sequenceNo: json['sequence_no'] as int? ?? 0,
      description1: json['description_1'] as String?,
      description2: json['description_2'] as String?,
      stripeProductId: json['stripe_product_id'] as String?,
      stripePriceId: json['stripe_price_id'] as String?,
      paypalProductId: json['paypal_product_id'] as String?,
      duration: json['duration'] as String? ?? 'Monthly',
      amount: json['amount']?.toString() ?? '0.00',
      isActive: json['is_active'] as int? ?? 0,
      isDeleted: json['is_deleted'] as int? ?? 0,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      imageUrl: json['image_url'] as String?,
      isPaid: isPaid,
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0.0,
      discountForReferral:
          (json['discount_for_referral'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (json['tax_amount'] as num?)?.toDouble() ?? 0.0,
      grandTotalAmount:
          (json['grand_total_amount'] as num?)?.toDouble() ?? parsedAmount,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? parsedAmount,
      paymentMethod:
          json['payment_method'] as String? ??
          (isPaid ? 'BANK TRANSFER' : null),
      paymentStatus:
          json['payment_status'] as String? ?? (isPaid ? 'PAID' : 'UNPAID'),
      startDate:
          json['start_date'] as String? ??
          json['subscription_start_date'] as String? ??
          json['payment_date'] as String? ??
          json['created_at'] as String?,
      endDate:
          json['end_date'] as String? ??
          json['subscription_end_date'] as String?,
      paymentDate:
          json['payment_date'] as String? ??
          json['subscription_start_date'] as String? ??
          json['start_date'] as String? ??
          json['created_at'] as String?,
      paymentTime:
          json['payment_time'] as String? ??
          json['created_at'] as String?,
      itemCount: json['item_count'] as int? ?? count,
      configuredItems: configuredItems,
    );
  }

  factory SubscriptionItemModel.fromPaidOrderDetailJson(
    Map<String, dynamic> rawOrder,
    Map<String, dynamic> detail,
  ) {
    Map<String, dynamic> planDetails = {};
    if (detail['membership_plan_details'] is Map<String, dynamic>) {
      planDetails = detail['membership_plan_details'] as Map<String, dynamic>;
    }

    final slug =
        (detail['membership_name_slug'] ??
                rawOrder['membership_name_slug'] ??
                planDetails['name_slug'] ??
                '')
            .toString();
    final rawName = (planDetails['name'] ?? detail['name'] ?? '').toString();
    final name = _formatSubscriptionName(
      rawName.isNotEmpty ? rawName : _slugToName(slug),
    );

    final itemAmount =
        double.tryParse(
          detail['net_total_amount']?.toString() ??
              detail['subscription_amount']?.toString() ??
              '0',
        ) ??
        0.0;
    final totalOrderAmount =
        double.tryParse(
          rawOrder['total_amount_including_tax']?.toString() ??
              rawOrder['total_net_amount']?.toString() ??
              '0',
        ) ??
        itemAmount;

    int? count;
    List<String> configuredItems = [];
    if (detail['branches'] is List && (detail['branches'] as List).isNotEmpty) {
      final list = detail['branches'] as List;
      count = list.length;
      for (var b in list) {
        if (b is Map && b['name'] != null && b['name'].toString().isNotEmpty) {
          configuredItems.add(b['name'].toString());
        }
      }
    } else if (detail['users'] is List &&
        (detail['users'] as List).isNotEmpty) {
      final list = detail['users'] as List;
      count = list.length;
      for (var u in list) {
        if (u is Map) {
          final fname = u['firstname']?.toString() ?? '';
          final lname = u['lastname']?.toString() ?? '';
          final fullName = '$fname $lname'.trim();
          if (fullName.isNotEmpty) {
            configuredItems.add(fullName);
          } else if (u['name'] != null && u['name'].toString().isNotEmpty) {
            configuredItems.add(u['name'].toString());
          }
        }
      }
    } else if (detail['clubs'] is List &&
        (detail['clubs'] as List).isNotEmpty) {
      final list = detail['clubs'] as List;
      count = list.length;
      for (var c in list) {
        if (c is Map && c['name'] != null && c['name'].toString().isNotEmpty) {
          configuredItems.add(c['name'].toString());
        }
      }
    } else if (detail['item_qty'] is int && (detail['item_qty'] as int) > 0) {
      count = detail['item_qty'] as int;
    }

    return SubscriptionItemModel(
      id: detail['id'] as int? ?? rawOrder['id'] as int? ?? 0,
      userRole: (planDetails['user_role'] ?? rawOrder['user_role'] ?? '')
          .toString(),
      iconName: (planDetails['icon_name'] ?? '').toString(),
      name: name,
      nameSlug: slug,
      sequenceNo:
          planDetails['sequence_no'] as int? ?? detail['id'] as int? ?? 0,
      description1: planDetails['description_1'] as String?,
      description2: planDetails['description_2'] as String?,
      stripeProductId: planDetails['stripe_product_id'] as String?,
      stripePriceId: planDetails['stripe_price_id'] as String?,
      paypalProductId: planDetails['paypal_product_id'] as String?,
      duration: planDetails['duration'] as String? ?? 'Monthly',
      amount: itemAmount > 0
          ? itemAmount.toStringAsFixed(2)
          : totalOrderAmount.toStringAsFixed(2),
      isActive: 1,
      isDeleted: 0,
      createdAt: rawOrder['created_at'] as String?,
      updatedAt: rawOrder['updated_at'] as String?,
      imageUrl: planDetails['image_url'] as String?,
      isPaid: true,
      discountAmount:
          double.tryParse(rawOrder['discount_amount']?.toString() ?? '0') ??
          0.0,
      discountForReferral:
          double.tryParse(
            rawOrder['referal_discount_amount']?.toString() ?? '0',
          ) ??
          0.0,
      taxAmount:
          double.tryParse(
            rawOrder['consumption_tax_amount']?.toString() ?? '0',
          ) ??
          0.0,
      grandTotalAmount:
          double.tryParse(
            rawOrder['grand_total_amount_excluding_tax']?.toString() ?? '0',
          ) ??
          itemAmount,
      totalAmount:
          double.tryParse(
            rawOrder['total_amount_including_tax']?.toString() ?? '0',
          ) ??
          itemAmount,
      paymentMethod: rawOrder['payment_method'] as String? ?? 'Stripe',
      paymentStatus: rawOrder['payment_status'] as String? ?? 'Paid',
      startDate:
          rawOrder['subscription_start_date'] as String? ??
          rawOrder['start_date'] as String? ??
          rawOrder['payment_date'] as String? ??
          detail['subscription_start_date'] as String? ??
          detail['start_date'] as String? ??
          rawOrder['created_at'] as String?,
      endDate:
          rawOrder['subscription_end_date'] as String? ??
          rawOrder['end_date'] as String? ??
          detail['subscription_end_date'] as String? ??
          detail['end_date'] as String?,
      paymentDate:
          rawOrder['payment_date'] as String? ??
          rawOrder['subscription_start_date'] as String? ??
          rawOrder['start_date'] as String? ??
          rawOrder['created_at'] as String? ??
          detail['payment_date'] as String?,
      paymentTime:
          rawOrder['payment_time'] as String? ??
          detail['payment_time'] as String? ??
          rawOrder['created_at'] as String?,
      itemCount: count,
      configuredItems: configuredItems,
    );
  }

  static String _slugToName(String slug) {
    if (slug.isEmpty) return 'Subscription Plan';
    final parts = slug.split('_');
    if (parts.length > 1) {
      parts.removeAt(0); // remove role prefix if any
    }
    final formatted = parts
        .map((p) => p.isEmpty ? '' : p[0].toUpperCase() + p.substring(1))
        .join(' ');
    return _formatSubscriptionName(formatted);
  }

  static String _formatSubscriptionName(String text) {
    if (text.isEmpty) return text;
    final cleaned = text.replaceAll('_', ' ').replaceAll('-', ' ');
    final words = cleaned.split(RegExp(r'\s+'));
    final formatted = words
        .map((word) {
          if (word.isEmpty) return '';
          return word.replaceFirstMapped(
            RegExp(r'([a-zA-Z])(.*)'),
            (m) => m.group(1)!.toUpperCase() + m.group(2)!.toLowerCase(),
          );
        })
        .join(' ');
    final withCapitalizedRoles = formatted.replaceAll(
      RegExp(r'\ball\s+roles\b', caseSensitive: false),
      'All Roles',
    );
    return withCapitalizedRoles.replaceAll(
      RegExp(r'(?<!\()\bAll Roles\b(?!\))'),
      '(All Roles)',
    );
  }
}

class SubscriptionUserModel {
  final int id;
  final int? parentId;
  final String? firstname;
  final String? lastname;
  final String? companyName;
  final String? email;
  final String? userRole;
  final String? subscriptionType;

  SubscriptionUserModel({
    required this.id,
    this.parentId,
    this.firstname,
    this.lastname,
    this.companyName,
    this.email,
    this.userRole,
    this.subscriptionType,
  });

  factory SubscriptionUserModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionUserModel(
      id: json['id'] as int? ?? 0,
      parentId: json['parent_id'] as int?,
      firstname: json['firstname'] as String?,
      lastname: json['lastname'] as String?,
      companyName: json['company_name'] as String?,
      email: json['email'] as String?,
      userRole: json['user_role'] as String?,
      subscriptionType: json['subscription_type'] as String?,
    );
  }
}
