import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/utils/app_date_utils.dart';

class StripeManualFileItem {
  final String name;
  final int size;
  final String uploadedAt;
  final String? url;

  const StripeManualFileItem({
    required this.name,
    required this.size,
    required this.uploadedAt,
    this.url,
  });

  factory StripeManualFileItem.fromJson(Map<String, dynamic> json) {
    return StripeManualFileItem(
      name: json['name'] as String? ?? '',
      size: (json['size'] as num?)?.toInt() ?? 0,
      uploadedAt: json['uploaded_at'] as String? ?? '',
      url: json['url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'size': size,
      'uploaded_at': uploadedAt,
      if (url != null) 'url': url,
    };
  }

  /// Formatted size in KB or MB (e.g. 787994 -> 770 KB)
  String get formattedSize {
    if (size <= 0) return '0 KB';
    if (size < 1024 * 1024) {
      final kb = (size / 1024).toStringAsFixed(0);
      return '$kb KB';
    }
    final mb = (size / (1024 * 1024)).toStringAsFixed(1);
    return '$mb MB';
  }

  /// Formatted date e.g. "Nov 09, 2026  09:45 AM"
  String formattedUploadedDate([WidgetRef? ref]) {
    if (uploadedAt.trim().isEmpty) return '-';
    try {
      final parsed = DateTime.tryParse(uploadedAt);
      if (parsed != null) {
        final local = parsed.toLocal();
        String datePart;
        if (ref != null) {
          datePart = AppDateUtils.formatGlobalDate(ref, local);
        } else {
          datePart = DateFormat('MMM dd, yyyy').format(local);
        }
        final timePart = DateFormat('hh:mm a').format(local);
        return '$datePart  $timePart';
      }
    } catch (_) {}
    return uploadedAt;
  }
}

class StripeOnboardingManualModel {
  final StripeManualFileItem? pdf;
  final StripeManualFileItem? word;

  const StripeOnboardingManualModel({
    this.pdf,
    this.word,
  });

  factory StripeOnboardingManualModel.fromJson(Map<String, dynamic> json) {
    return StripeOnboardingManualModel(
      pdf: json['pdf'] != null && json['pdf'] is Map<String, dynamic>
          ? StripeManualFileItem.fromJson(json['pdf'] as Map<String, dynamic>)
          : null,
      word: json['word'] != null && json['word'] is Map<String, dynamic>
          ? StripeManualFileItem.fromJson(json['word'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pdf': pdf?.toJson(),
      'word': word?.toJson(),
    };
  }
}

