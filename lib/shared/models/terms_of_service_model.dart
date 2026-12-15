class TermsOfServiceModel {
  final int id;
  final int version;
  final String fromDate;
  final String? toDate;
  final String pdfName;
  final String pdfOriginalName;
  final int pdfSize;
  final String pdfUploadedAt;
  final String pdfUrl;
  final String? wordName;
  final String? wordOriginalName;
  final int? wordSize;
  final String? wordUploadedAt;
  final String? docUrl;

  TermsOfServiceModel({
    required this.id,
    required this.version,
    required this.fromDate,
    this.toDate,
    required this.pdfName,
    required this.pdfOriginalName,
    required this.pdfSize,
    required this.pdfUploadedAt,
    required this.pdfUrl,
    this.wordName,
    this.wordOriginalName,
    this.wordSize,
    this.wordUploadedAt,
    this.docUrl,
  });

  factory TermsOfServiceModel.fromJson(Map<String, dynamic> json) {
    final pdfFile = json['pdf_file'] ?? {};
    final wordFile = json['word_file'] ?? {};

    return TermsOfServiceModel(
      id: json['id'] ?? 0,
      version: json['version'] ?? 0,
      fromDate: json['from_date'] ?? '',
      toDate: json['to_date'],
      pdfName: pdfFile['name'] ?? '',
      pdfOriginalName: pdfFile['original_name'] ?? '',
      pdfSize: pdfFile['size'] ?? 0,
      pdfUploadedAt: pdfFile['uploaded_at'] ?? '',
      pdfUrl: json['pdf_url'] ?? '',
      wordName: wordFile['name'],
      wordOriginalName: wordFile['original_name'],
      wordSize: wordFile['size'],
      wordUploadedAt: wordFile['uploaded_at'],
      docUrl: json['doc_url'],
    );
  }
}
