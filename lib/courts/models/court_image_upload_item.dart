import 'dart:io';

class CourtImageUploadItem {
  final int courtId;
  final File imageFile;

  CourtImageUploadItem({
    required this.courtId,
    required this.imageFile,
  });
}