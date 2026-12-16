import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:pagesy_frontend/core/storage/secure_storage.dart';
import 'package:pagesy_frontend/features/auth/data/auth_service.dart';
import 'package:pagesy_frontend/features/auth/presentation/check_email_screen.dart';
import 'package:pagesy_frontend/features/auth/presentation/login_screen.dart';
import 'package:pagesy_frontend/features/auth/presentation/register_screen.dart';
import 'package:pagesy_frontend/features/books/presentation/widgets/book_cover_image.dart';
import 'package:pagesy_frontend/features/friends/data/friend_models.dart';
import 'package:pagesy_frontend/features/friends/presentation/friend_profile_screen.dart';
import 'package:pagesy_frontend/features/friends/presentation/friends_providers.dart';
import 'package:pagesy_frontend/features/home/data/home_service.dart';
import 'package:pagesy_frontend/features/home/presentation/home_screen.dart';
import 'package:pagesy_frontend/features/splash/presentation/splash_screen.dart';

class _FakeAuthService extends AuthService {
  _FakeAuthService({
    this.sessionValid = false,
    this.registerRequiresVerification = true,
    this.loginThrowsUnverified = false,
  }) : super(
          GraphQLClient(
            link: HttpLink('http://localhost/pagesy'),
            cache: GraphQLCache(store: InMemoryStore()),
          ),
          SecureStorage(),
        );

  final bool sessionValid;
  final bool registerRequiresVerification;
  final bool loginThrowsUnverified;
  String? resentVerificationEmail;

  @override
  Future<bool> hasValidSession() async => sessionValid;

  @override
  Future<RegisterResult> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    return RegisterResult(requiresVerification: registerRequiresVerification);
  }

  @override
  Future<void> login(String identifier, String password) async {
    if (loginThrowsUnverified) {
      throw ApiException(
        'Email belum diverifikasi. Silakan cek kotak masuk atau kirim ulang tautan verifikasi.',
        const {'email': 'Email belum diverifikasi.'},
      );
    }
  }

  @override
  Future<void> resendVerificationEmail(String email) async {
    resentVerificationEmail = email;
  }
}

void main() {
  testWidgets(
    'SplashScreen mengarahkan ke HomeScreen ketika hasValidSession() true',
    (tester) async {
      final auth = _FakeAuthService(sessionValid: true);
      final fakeHome = <String, dynamic>{
        'user': {'id': '1', 'name': 'Budi', 'username': 'budi'},
        'streak': {'currentStreak': 2},
        'readingBooks': [],
        'genreRecommendations': [],
        'trendRecommendations': [],
        'unreadNotificationsCount': 0,
      };

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(auth),
            homeDataProvider.overrideWith((ref) async => fakeHome),
          ],
          child: const MaterialApp(home: SplashScreen()),
        ),
      );

      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2600));
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    },
  );

  testWidgets(
    'SplashScreen mengarahkan ke LoginScreen ketika hasValidSession() false',
    (tester) async {
      final auth = _FakeAuthService(sessionValid: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(auth),
          ],
          child: const MaterialApp(home: SplashScreen()),
        ),
      );

      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2600));
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
    },
  );

  testWidgets(
    'RegisterScreen mengarahkan ke CheckEmailScreen mode verifikasi ketika requiresVerification true',
    (tester) async {
      final auth = _FakeAuthService(registerRequiresVerification: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authServiceProvider.overrideWithValue(auth)],
          child: const MaterialApp(home: RegisterScreen()),
        ),
      );

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Budi Santoso');
      await tester.enterText(fields.at(1), 'budi.santoso');
      await tester.enterText(fields.at(2), 'budi@example.com');
      await tester.enterText(fields.at(3), 'Password123!');
      await tester.enterText(fields.at(4), 'Password123!');

      final submit = find.text('Buat Akun Pagesy');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.byType(CheckEmailScreen), findsOneWidget);
      expect(find.textContaining('Tautan verifikasi email sudah dikirim ke'), findsOneWidget);

      await tester.tap(find.text('Kirim ulang tautan'));
      await tester.pump();
      expect(auth.resentVerificationEmail, 'budi@example.com');
    },
  );

  testWidgets(
    'LoginScreen menampilkan banner verifikasi sukses dan tombol kirim ulang saat belum verifikasi',
    (tester) async {
      final auth = _FakeAuthService(loginThrowsUnverified: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authServiceProvider.overrideWithValue(auth)],
          child: const MaterialApp(home: LoginScreen(verifiedSuccess: true)),
        ),
      );

      expect(
        find.text('Email berhasil diverifikasi! Silakan masuk dengan akunmu.'),
        findsOneWidget,
      );

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'budi@example.com');
      await tester.enterText(fields.at(1), 'Password123!');

      final loginBtn = find.text('Masuk ke Pagesy');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pumpAndSettle();

      expect(find.text('Kirim ulang tautan verifikasi'), findsOneWidget);
      await tester.tap(find.text('Kirim ulang tautan verifikasi'));
      await tester.pumpAndSettle();

      expect(auth.resentVerificationEmail, 'budi@example.com');
      expect(
        find.text('Tautan verifikasi baru telah dikirim ke budi@example.com.'),
        findsOneWidget,
      );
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
