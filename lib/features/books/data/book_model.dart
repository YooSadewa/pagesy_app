class BookModel {
  final int id;
  final String bookApiKey;
  final String isbn;
  final String title;
  final String coverId;
  final int firstPublishYear;
  final String language;
  final String description;
  final int pageCount;
  final String publisher;

  const BookModel({
    required this.id,
    required this.bookApiKey,
    required this.isbn,
    required this.title,
    required this.coverId,
    required this.firstPublishYear,
    required this.language,
    required this.description,
    required this.pageCount,
    required this.publisher,
  });

  factory BookModel.fromJson(Map<String, dynamic> json) {
    return BookModel(
      id: json['id'] as int,
      bookApiKey: json['book_api_key'] as String,
      isbn: json['isbn'] as String,
      title: json['title'] as String,
      coverId: json['cover_id'] as String,
      firstPublishYear: json['first_publish_year'] as int,
      language: json['language'] as String,
      description: json['description'] as String,
      pageCount: json['page_count'] as int,
      publisher: json['publisher'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'book_api_key': bookApiKey,
      'isbn': isbn,
      'title': title,
      'cover_id': coverId,
      'first_publish_year': firstPublishYear,
      'language': language,
      'description': description,
      'page_count': pageCount,
      'publisher': publisher,
    };
  }
}
