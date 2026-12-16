import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:pagesy_frontend/features/books/presentation/widgets/book_cover_image.dart';
import 'package:pagesy_frontend/features/friends/data/friend_models.dart';
import 'package:pagesy_frontend/features/friends/data/friends_service.dart';
import 'package:pagesy_frontend/features/friends/presentation/friend_profile_screen.dart';
import 'package:pagesy_frontend/features/friends/presentation/friends_providers.dart';

class _FakeHeaderHttpClient extends http.BaseClient {
  final List<Map<String, dynamic>> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final bodyBytes = await request.finalize().toBytes();
    final payload = jsonDecode(utf8.decode(bodyBytes)) as Map<String, dynamic>;
    requests.add(payload);

    final query = (payload['query'] as String?) ?? '';
    late final Map<String, dynamic> responseJson;

    if (query.contains('homeData') && !query.contains('user_id')) {
      responseJson = {
        'data': {
          'homeData': {
            'streak': {'currentStreak': 7},
            'unreadNotificationsCount': 4,
          },
        },
      };
    } else if (query.contains('me {')) {
      responseJson = {
        'data': {
          'me': {
            'id': '1',
            'name': 'Budi',
            'username': 'budi',
            'avatarPath': null,
          },
        },
      };
    } else {
      responseJson = {
        'errors': [
          {'message': 'Unexpected query arguments'},
        ],
      };
    }

    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(responseJson))),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  test(
    'FriendsService.headerInfo mengirim query homeData tanpa user_id dan membaca currentStreak',
    () async {
      final fakeHttp = _FakeHeaderHttpClient();
      final client = GraphQLClient(
        link: HttpLink('http://localhost/pagesy', httpClient: fakeHttp),
        cache: GraphQLCache(store: InMemoryStore()),
      );
      final service = FriendsService(client);

      final info = await service.headerInfo();

      expect(info.username, 'budi');
      expect(info.streak, 7);
      expect(info.unreadNotificationCount, 4);
      expect(fakeHttp.requests.length, 2);
      final homeQuery = fakeHttp.requests[1]['query'] as String;
      expect(homeQuery, contains('homeData'));
      expect(homeQuery, isNot(contains('user_id')));
    },
  );

  testWidgets(
    'FriendProfileScreen menampilkan bio dan BookCoverImage',
    (tester) async {
      const profile = FriendProfile(
        id: '2',
        name: 'Siti Aminah',
        username: 'siti',
        bio: 'Pecinta buku sejarah dan filsafat.',
        avatarPath: null,
        currentStreak: 5,
        longestStreak: 10,
        totalBooks: 12,
        completedBooks: 8,
        mutualBooks: 3,
        myBooks: 10,
        reading: [
          FriendBook(
            id: '1',
            title: 'Filosofi Teras',
            currentPage: 100,
            pageCount: 300,
            coverId: null,
          ),
        ],
        favorites: [
          FriendBook(
            id: '2',
            title: 'Sapiens',
            currentPage: 512,
            pageCount: 512,
            coverId: null,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            friendProfileProvider('2').overrideWith((ref) async => profile),
          ],
          child: const MaterialApp(
            home: FriendProfileScreen(
              friend: {
                'id': '2',
                'name': 'Siti Aminah',
                'username': '@siti',
                'avatar': 'SA',
                'isOnline': false,
              },
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Pecinta buku sejarah dan filsafat.'), findsOneWidget);
      expect(find.byType(BookCoverImage), findsNWidgets(2));
    },
  );
}
