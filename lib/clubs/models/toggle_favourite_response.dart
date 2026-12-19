


class ToggleFavouriteResponse {
  final bool success;
  final String message;
  final int isFavorite;

  ToggleFavouriteResponse({
    required this.success,
    required this.message,
    required this.isFavorite,
  });

  factory ToggleFavouriteResponse.fromJson(Map<String, dynamic> json) {
    return ToggleFavouriteResponse(
      success: json['success'] as bool? ?? false,
      message: json['message']?.toString() ?? '',
      isFavorite: (json['is_favorite'] as num?)?.toInt() ?? 0,
    );
  }
}