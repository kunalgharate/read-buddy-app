import 'dart:convert';

/// Payload builders for the digital (ebook) and multi-book donation
/// endpoints. Kept as pure functions so the exact multipart contract the
/// backend expects stays unit-testable
/// (web parity: donationService.createDigitalDonation / createMultiBookDonation).

/// A single book entry inside a multi-book donation.
class MultiBookEntry {
  final String bookName;
  final String? author;
  final String? category;
  final String? condition;
  final String? description;
  final String? language;
  final String? format;

  const MultiBookEntry({
    required this.bookName,
    this.author,
    this.category,
    this.condition,
    this.description,
    this.language,
    this.format,
  });

  Map<String, dynamic> toJson() => {
        'bookName': bookName,
        if (author != null && author!.isNotEmpty) 'author': author,
        if (category != null && category!.isNotEmpty) 'category': category,
        if (condition != null && condition!.isNotEmpty) 'condition': condition,
        if (description != null && description!.isNotEmpty)
          'description': description,
        if (language != null && language!.isNotEmpty) 'language': language,
        if (format != null && format!.isNotEmpty) 'format': format,
      };
}

/// Non-file fields for `POST /v1/donations/createDigitalDonation`.
/// Files (`ebookFiles`, `coverImage`) are appended by the datasource.
Map<String, dynamic> buildDigitalDonationFields({
  required String bookName,
  String? author,
  String? category,
  String? description,
  String? language,
  List<String> ebookLinks = const [],
}) {
  final bookDetails = <String, dynamic>{
    'bookName': bookName,
    if (author != null && author.isNotEmpty) 'author': author,
    if (category != null && category.isNotEmpty) 'category': category,
    if (description != null && description.isNotEmpty)
      'description': description,
    if (language != null && language.isNotEmpty) 'language': language,
  };
  final links = ebookLinks.where((l) => l.trim().isNotEmpty).toList();
  return {
    'bookDetails': jsonEncode(bookDetails),
    if (links.isNotEmpty) 'ebookLinks': jsonEncode(links),
  };
}

/// Non-file fields for `POST /v1/donations/createMultiBookDonation`.
/// [fulfillmentType] is `PICKUP` or `DROPOFF`; the matching details map is
/// included only when provided (mirrors the web FormData builder).
Map<String, dynamic> buildMultiBookDonationFields({
  required List<MultiBookEntry> books,
  required String fulfillmentType,
  Map<String, dynamic>? pickup,
  Map<String, dynamic>? dropoff,
}) {
  return {
    'books': jsonEncode(books.map((b) => b.toJson()).toList()),
    'fulfillmentType': fulfillmentType,
    if (fulfillmentType == 'PICKUP' && pickup != null)
      'pickup': jsonEncode(pickup),
    // Accept both the canonical DROP_OFF used by the app and the legacy
    // DROPOFF spelling so the selected library is never silently dropped.
    if ((fulfillmentType == 'DROP_OFF' || fulfillmentType == 'DROPOFF') &&
        dropoff != null)
      'dropoff': jsonEncode(dropoff),
  };
}
