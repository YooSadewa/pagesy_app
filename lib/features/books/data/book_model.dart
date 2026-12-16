enum BookSearchSort {
  relevance('RELEVANCE', 'Relevansi'),
  highestRating('HIGHEST_RATING', 'Rating Tertinggi'),
  mostPages('MOST_PAGES', 'Halaman Terbanyak'),
  newest('NEWEST', 'Terbaru');

  const BookSearchSort(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum RecommendationType {
  forYou(
    'FOR_YOU',
    'Untuk Kamu',
    'Rekomendasi Untuk Kamu',
    'Dipilih Khusus Dari Minat dan Tren Membaca',
  ),
  genre(
    'GENRE',
    'Genre',
    'Rekomendasi Berdasarkan Genre',
    'Buku yang Mungkin Cocok Untuk Kamu',
  ),
  trend(
    'TREND',
    'Trend',
    'Rekomendasi Berdasarkan Trend',
    'Koleksi Buku Favorit Pengguna Lainnya',
  ),
  newest(
    'NEW',
    'Baru',
    'Rekomendasi Buku Terbaru',
    'Terbitan & Koleksi Terbaru Untukmu',
  );

  const RecommendationType(
    this.apiValue,
    this.chipLabel,
    this.title,
    this.subtitle,
  );

  final String apiValue;
  final String chipLabel;
  final String title;
  final String subtitle;
}

class SubjectModel {
  final String id;
  final String name;
  final int booksCount;

  const SubjectModel({
    required this.id,
    required this.name,
    this.booksCount = 0,
  });

  factory SubjectModel.fromJson(Map<String, dynamic> json) {
    return SubjectModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      booksCount: (json['books_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class UserBookFavoriteItem {
  final String id;
  final String status;
  final int currentPage;
  final bool isFavorite;
  final bool isPinned;
  final String? estimatedDate;
  final String? lastSessionAt;
  final BookModel book;

  const UserBookFavoriteItem({
    required this.id,
    required this.status,
    required this.currentPage,
    required this.isFavorite,
    required this.isPinned,
    this.estimatedDate,
    this.lastSessionAt,
    required this.book,
  });

  factory UserBookFavoriteItem.fromJson(Map<String, dynamic> json) {
    return UserBookFavoriteItem(
      id: json['id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'NEW',
      currentPage: (json['currentPage'] as num?)?.toInt() ?? 0,
      isFavorite: (json['isFavorite'] as bool?) ?? true,
      isPinned: (json['isPinned'] as bool?) ?? false,
      estimatedDate: json['estimatedDate']?.toString(),
      lastSessionAt: json['lastSessionAt']?.toString(),
      book: BookModel.fromJson(
        (json['book'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }

  UserBookFavoriteItem copyWith({
    String? id,
    String? status,
    int? currentPage,
    bool? isFavorite,
    bool? isPinned,
    String? estimatedDate,
    String? lastSessionAt,
    BookModel? book,
  }) {
    return UserBookFavoriteItem(
      id: id ?? this.id,
      status: status ?? this.status,
      currentPage: currentPage ?? this.currentPage,
      isFavorite: isFavorite ?? this.isFavorite,
      isPinned: isPinned ?? this.isPinned,
      estimatedDate: estimatedDate ?? this.estimatedDate,
      lastSessionAt: lastSessionAt ?? this.lastSessionAt,
      book: book ?? this.book,
    );
  }
}

class UserBookStatusModel {
  final String id;
  final String status;
  final int currentPage;
  final bool isFavorite;
  final bool isPinned;
  final String? estimatedDate;

  const UserBookStatusModel({
    required this.id,
    required this.status,
    this.currentPage = 0,
    this.isFavorite = false,
    this.isPinned = false,
    this.estimatedDate,
  });

  UserBookStatusModel copyWith({
    String? id,
    String? status,
    int? currentPage,
    bool? isFavorite,
    bool? isPinned,
    String? estimatedDate,
    bool clearEstimatedDate = false,
  }) {
    return UserBookStatusModel(
      id: id ?? this.id,
      status: status ?? this.status,
      currentPage: currentPage ?? this.currentPage,
      isFavorite: isFavorite ?? this.isFavorite,
      isPinned: isPinned ?? this.isPinned,
      estimatedDate: clearEstimatedDate
          ? null
          : (estimatedDate ?? this.estimatedDate),
    );
  }

  factory UserBookStatusModel.fromJson(Map<String, dynamic> json) {
    return UserBookStatusModel(
      id: json['id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'NEW',
      currentPage: (json['currentPage'] as num?)?.toInt() ?? 0,
      isFavorite: json['isFavorite'] as bool? ?? false,
      isPinned: json['isPinned'] as bool? ?? false,
      estimatedDate: json['estimatedDate']?.toString(),
    );
  }
}

class BookModel {
  final int id;
  final String bookApiKey;
  final String isbn;
  final String isbn10;
  final String? isbn13;
  final String title;
  final String coverId;
  final String? coverUrl;
  final int firstPublishYear;
  final String language;
  final String description;
  final int pageCount;
  final double? bookRate;
  final String publisher;
  final List<String> authors;
  final List<SubjectModel> subjects;
  final UserBookStatusModel? userBook;

  const BookModel({
    required this.id,
    required this.bookApiKey,
    required this.isbn,
    this.isbn10 = '',
    this.isbn13,
    required this.title,
    required this.coverId,
    this.coverUrl,
    required this.firstPublishYear,
    required this.language,
    required this.description,
    required this.pageCount,
    this.bookRate,
    required this.publisher,
    this.authors = const [],
    this.subjects = const [],
    this.userBook,
  });

  String get primaryAuthor =>
      authors.isNotEmpty ? authors.join(', ') : 'Penulis tidak diketahui';

  String get primaryCategory =>
      subjects.isNotEmpty ? subjects.first.name : 'Umum';

  String? get resolvedCoverUrl {
    if (coverUrl != null && coverUrl!.isNotEmpty) {
      return coverUrl;
    }
    if (coverId.isNotEmpty) {
      if (coverId.startsWith('http://') || coverId.startsWith('https://')) {
        return coverId;
      }
      if (RegExp(r'^\d+$').hasMatch(coverId)) {
        return 'https://covers.openlibrary.org/b/id/$coverId-M.jpg';
      }
    }
    return null;
  }

  String? get resolvedLargeCoverUrl {
    if (coverId.isNotEmpty) {
      if (coverId.startsWith('http://') || coverId.startsWith('https://')) {
        return coverId;
      }
      if (RegExp(r'^\d+$').hasMatch(coverId)) {
        return 'https://covers.openlibrary.org/b/id/$coverId-L.jpg';
      }
    }
    if (coverUrl != null && coverUrl!.isNotEmpty) {
      return coverUrl!.replaceFirst('-M.jpg', '-L.jpg');
    }
    return null;
  }

  String get displayIsbn10 {
    if (isbn10.isEmpty || isbn10.startsWith('OL-')) {
      return '-';
    }
    return isbn10;
  }

  String get displayIsbn13 {
    if (isbn13 == null || isbn13!.isEmpty) {
      return '-';
    }
    return isbn13!;
  }

  String get displayLanguage {
    final code = language.trim().toLowerCase();
    if (code.isEmpty) {
      return '-';
    }
    switch (code) {
      case 'id':
      case 'ind':
        return 'Indonesia';
      case 'en':
      case 'eng':
        return 'Inggris';
      case 'ms':
      case 'msa':
      case 'may':
        return 'Melayu';
      case 'ja':
      case 'jpn':
        return 'Jepang';
      case 'ar':
      case 'ara':
        return 'Arab';
      default:
        return language.toUpperCase();
    }
  }

  BookModel copyWith({
    int? id,
    String? bookApiKey,
    String? isbn,
    String? isbn10,
    String? isbn13,
    String? title,
    String? coverId,
    String? coverUrl,
    int? firstPublishYear,
    String? language,
    String? description,
    int? pageCount,
    double? bookRate,
    String? publisher,
    List<String>? authors,
    List<SubjectModel>? subjects,
    UserBookStatusModel? userBook,
    bool clearUserBook = false,
  }) {
    return BookModel(
      id: id ?? this.id,
      bookApiKey: bookApiKey ?? this.bookApiKey,
      isbn: isbn ?? this.isbn,
      isbn10: isbn10 ?? this.isbn10,
      isbn13: isbn13 ?? this.isbn13,
      title: title ?? this.title,
      coverId: coverId ?? this.coverId,
      coverUrl: coverUrl ?? this.coverUrl,
      firstPublishYear: firstPublishYear ?? this.firstPublishYear,
      language: language ?? this.language,
      description: description ?? this.description,
      pageCount: pageCount ?? this.pageCount,
      bookRate: bookRate ?? this.bookRate,
      publisher: publisher ?? this.publisher,
      authors: authors ?? this.authors,
      subjects: subjects ?? this.subjects,
      userBook: clearUserBook ? null : (userBook ?? this.userBook),
    );
  }

  factory BookModel.fromJson(Map<String, dynamic> json) {
    final parsedIsbn10 = json['isbn_10']?.toString() ?? '';
    final parsedIsbn13 = json['isbn_13']?.toString();
    final rawAuthors = json['authors'] as List<dynamic>? ?? const [];
    final rawSubjects = json['subjects'] as List<dynamic>? ?? const [];
    final rawUserBook = json['user_book'];

    return BookModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      bookApiKey: json['book_api_key']?.toString() ?? '',
      isbn:
          json['isbn']?.toString() ??
          (parsedIsbn10.isNotEmpty ? parsedIsbn10 : (parsedIsbn13 ?? '')),
      isbn10: parsedIsbn10,
      isbn13: parsedIsbn13,
      title: json['title']?.toString() ?? '-',
      coverId: json['cover_id']?.toString() ?? '',
      coverUrl: json['cover_url']?.toString(),
      firstPublishYear: (json['first_publish_year'] as num?)?.toInt() ?? 0,
      language: json['language']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      pageCount: (json['page_count'] as num?)?.toInt() ?? 0,
      bookRate: (json['book_rate'] as num?)?.toDouble(),
      publisher: json['publisher']?.toString() ?? '',
      authors: rawAuthors
          .map(
            (item) =>
                (item as Map<String, dynamic>)['author_name']?.toString() ?? '',
          )
          .where((name) => name.isNotEmpty)
          .toList(),
      subjects: rawSubjects
          .map(
            (item) =>
                SubjectModel.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .where((s) => s.name.isNotEmpty)
          .toList(),
      userBook: rawUserBook is Map
          ? UserBookStatusModel.fromJson(Map<String, dynamic>.from(rawUserBook))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'book_api_key': bookApiKey,
      'isbn': isbn,
      'isbn_10': isbn10,
      'isbn_13': isbn13,
      'title': title,
      'cover_id': coverId,
      'cover_url': coverUrl,
      'first_publish_year': firstPublishYear,
      'language': language,
      'description': description,
      'page_count': pageCount,
      'book_rate': bookRate,
      'publisher': publisher,
    };
  }
}

class SearchPaginatorInfo {
  final int total;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final bool hasMorePages;

  const SearchPaginatorInfo({
    this.total = 0,
    this.currentPage = 1,
    this.lastPage = 1,
    this.perPage = 10,
    this.hasMorePages = false,
  });

  factory SearchPaginatorInfo.fromJson(Map<String, dynamic> json) {
    return SearchPaginatorInfo(
      total: (json['total'] as num?)?.toInt() ?? 0,
      currentPage: (json['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (json['last_page'] as num?)?.toInt() ?? 1,
      perPage: (json['per_page'] as num?)?.toInt() ?? 10,
      hasMorePages: json['has_more_pages'] as bool? ?? false,
    );
  }
}

class SearchBooksResult {
  final List<BookModel> books;
  final SearchPaginatorInfo paginatorInfo;

  const SearchBooksResult({required this.books, required this.paginatorInfo});
}
