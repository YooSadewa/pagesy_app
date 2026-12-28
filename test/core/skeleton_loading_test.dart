import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/core/widgets/app_skeleton.dart';
import 'package:pagesy_frontend/features/books/data/book_model.dart';
import 'package:pagesy_frontend/features/books/data/book_repository.dart';
import 'package:pagesy_frontend/features/books/presentation/pages/book_detail_screen.dart';
import 'package:pagesy_frontend/features/books/presentation/pages/book_search_screen.dart';
import 'package:pagesy_frontend/features/books/presentation/pages/recommendation_books_screen.dart';
import 'package:pagesy_frontend/features/friends/data/friend_models.dart';
import 'package:pagesy_frontend/features/friends/presentation/friend_profile_screen.dart';
import 'package:pagesy_frontend/features/friends/presentation/friends_list_screen.dart';
import 'package:pagesy_frontend/features/friends/presentation/friends_providers.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/home/presentation/home_screen.dart';
import 'package:pagesy_frontend/features/notifications/data/notification_repository.dart';
import 'package:pagesy_frontend/features/notifications/presentation/notifications_screen.dart';
import 'package:pagesy_frontend/features/profile/data/account_model.dart';
import 'package:pagesy_frontend/features/profile/data/account_repository.dart';
import 'package:pagesy_frontend/features/profile/data/profile_repository.dart';
import 'package:pagesy_frontend/features/profile/presentation/user_profile_screen.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_models.dart';
import 'package:pagesy_frontend/features/reading_session/data/reading_session_repository.dart';
import 'package:pagesy_frontend/features/reading_session/presentation/reading_session_screen.dart';

class _PendingBookRepository extends BookRepository {
  _PendingBookRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  final Completer<SearchBooksResult> _searchCompleter =
      Completer<SearchBooksResult>();
  final Completer<List<BookModel>> _recommendedCompleter =
      Completer<List<BookModel>>();
  final Completer<BookModel?> _detailCompleter = Completer<BookModel?>();
  final Completer<List<SubjectModel>> _subjectsCompleter =
      Completer<List<SubjectModel>>();

  @override
  Future<List<BookModel>> getRecommendedBooks({int limit = 10}) =>
      _recommendedCompleter.future;

  @override
  Future<SearchBooksResult> searchBooks({
    String? query,
    String? subject,
    String? subjectId,
    String? language,
    String? readingStatus,
    BookSearchSort sort = BookSearchSort.relevance,
    int page = 1,
    int perPage = 10,
  }) =>
      _searchCompleter.future;

  @override
  Future<SearchBooksResult> getRecommendationList({
    RecommendationType type = RecommendationType.genre,
    int page = 1,
    int perPage = 10,
  }) =>
      _searchCompleter.future;

  @override
  Future<List<SubjectModel>> getSubjects({String? search, int limit = 20}) =>
      _subjectsCompleter.future;

  @override
  Future<BookModel?> getBookDetail({
    int? id,
    String? workKey,
    bool refresh = false,
  }) =>
      _detailCompleter.future;
}

class _PendingSessionRepository extends ReadingSessionRepository {
  _PendingSessionRepository()
      : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
        );

  @override
  Future<ActiveReadingSessionPayload> fetchActive() =>
      Completer<ActiveReadingSessionPayload>().future;
}

void main() {
  testWidgets('HomeScreen displays HomePageSkeleton while loading', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          homeDataProvider.overrideWith(
            (ref) => Completer<Map<String, dynamic>>().future,
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(HomePageSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('SearchScreen displays BookListSkeleton while loading', (tester) async {
    final pendingBookRepo = _PendingBookRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(pendingBookRepo),
          homeDataProvider.overrideWith(
            (ref) => Completer<Map<String, dynamic>>().future,
          ),
        ],
        child: const MaterialApp(home: SearchScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(AppHeaderSkeleton), findsOneWidget);
    expect(find.byType(BookListSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('SocialScreen displays AppHeaderSkeleton and ListCardSkeletonList while loading', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          headerInfoProvider.overrideWith(
            (ref) => Completer<HeaderInfo>().future,
          ),
          myFriendsProvider.overrideWith(
            (ref) => Completer<List<FriendUser>>().future,
          ),
          incomingRequestsProvider.overrideWith(
            (ref) => Completer<List<FriendRequest>>().future,
          ),
        ],
        child: const MaterialApp(home: SocialScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(AppHeaderSkeleton), findsOneWidget);
    expect(find.byType(ListCardSkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('RecommendationBooksScreen displays BookGridSkeleton while loading', (tester) async {
    final pendingBookRepo = _PendingBookRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(pendingBookRepo),
        ],
        child: const MaterialApp(
          home: RecommendationBooksScreen(type: RecommendationType.genre),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(BookGridSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('BookDetailScreen displays BookDetailSkeleton while loading', (tester) async {
    final pendingBookRepo = _PendingBookRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookRepositoryProvider.overrideWithValue(pendingBookRepo),
        ],
        child: const MaterialApp(home: BookDetailScreen(bookId: 1)),
      ),
    );
    await tester.pump();

    expect(find.byType(BookDetailSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('ProfileScreen displays ProfilePageSkeleton while loading', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileOverviewProvider(null).overrideWith(
            (ref) => Completer<ProfileData>().future,
          ),
          myAccountProvider.overrideWith(
            (ref) => Completer<AccountModel>().future,
          ),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(ProfilePageSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('FriendProfileScreen displays FriendProfileSkeleton while loading', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          friendProfileProvider('10').overrideWith(
            (ref) => Completer<FriendProfile>().future,
          ),
        ],
        child: const MaterialApp(
          home: FriendProfileScreen(
            friend: {'id': '10', 'name': 'Rina', 'username': 'rina'},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(FriendProfileSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('NotificationsScreen displays ListCardSkeletonList while loading', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationsListProvider.overrideWith(
            (ref) => Completer<List<UserNotificationItem>>().future,
          ),
          homeDataProvider.overrideWith(
            (ref) => Completer<Map<String, dynamic>>().future,
          ),
        ],
        child: const MaterialApp(home: NotificationsScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(ListCardSkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('SessionScreen displays ReadingSessionSkeleton while loading', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          readingSessionRepositoryProvider.overrideWithValue(
            _PendingSessionRepository(),
          ),
          homeDataProvider.overrideWith(
            (ref) => Completer<Map<String, dynamic>>().future,
          ),
        ],
        child: const MaterialApp(home: SessionScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(ReadingSessionSkeleton), findsOneWidget);
    expect(find.byType(AppHeaderSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('FormSectionSkeleton renders clean placeholder cards', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: FormSectionSkeleton())),
    );
    await tester.pump();

    expect(find.byType(FormSectionSkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
