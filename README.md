<p align="center">
  <img src="assets/images/pagesy_logo.png" width="160" alt="Pagesy Logo" />
</p>

<h1 align="center">Pagesy — Smart Reading Tracker</h1>

<p align="center">
  <strong>Turn every page into a lasting habit.</strong><br/>
  Track reading sessions offline or online, protect your daily reading streaks, discover books, and grow alongside friends.
</p>

<p align="center">
  <a href="https://github.com/YooSadewa/pagesy_app/releases">
    <img src="https://img.shields.io/badge/Download-Android%20APK-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Download Android APK" />
  </a>
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/GraphQL-API%20Powered-E10098?style=for-the-badge&logo=graphql&logoColor=white" alt="GraphQL" />
  <a href="https://github.com/YooSadewa/pagesy_app/actions">
    <img src="https://img.shields.io/github/actions/workflow/status/YooSadewa/pagesy_app/ci-cd.yml?style=for-the-badge&label=CI%2FCD" alt="Mobile CI/CD" />
  </a>
</p>

---

## ✨ Why Pagesy?

Most reading apps stop at listing books. **Pagesy** is built to help readers actually **finish what they start**—combining distraction-free session tracking, habit-forming streaks, offline resilience, and social accountability in one lightweight mobile experience.

### 🚀 Core Highlights

| Feature | What It Does for You |
| :--- | :--- |
| **⏱️ Smart Reading Sessions** | Log every reading session with live timer & page-progress tracking so you always know how far you've come. |
| **📡 Offline-First Sync** | Keep tracking even with zero internet connection—offline sessions queue safely on your device and sync automatically once you're back online. |
| **🔥 Daily Streaks & Revival** | Build momentum with daily streak tracking, timely at-risk reminders, and streak revival support so one busy day doesn't erase your progress. |
| **🎯 Personal Reading Goals** | Set custom reading targets and inspect your reading history, pace, and book completion stats over time. |
| **📚 Book Discovery & Shelf** | Search millions of titles via Open Library integration, pin your active reads, and curate your favorite collection. |
| **👥 Social Accountability** | Connect with friends, celebrate milestones, and keep each other motivated through shared reading activity. |
| **🔔 Smart Push Notifications** | Timely Firebase Cloud Messaging (FCM) alerts for streak reminders, friend updates, and goal progress. |

---

## 📲 Get the App

Ready to try Pagesy on Android?

1. Head over to the [**GitHub Releases**](https://github.com/YooSadewa/pagesy_app/releases) page.
2. Download the latest **`app-release.apk`**.
3. Install it on your Android device (allow *"Install unknown apps"* when prompted by Android).

---

## 🛠️ Tech Stack & Architecture

Pagesy Mobile is structured with a clean, feature-first architecture powered by:

- **Framework:** Flutter (Material 3 + Custom Theme & Skeleton Loading)
- **State Management:** Riverpod (`flutter_riverpod`)
- **Networking:** `graphql_flutter` & `dio` with Auth Token Interceptor
- **Navigation:** `go_router` with deep-link support (email verification & password reset)
- **Security:** Token persistence via `flutter_secure_storage` (no plaintext credentials stored)
- **Notifications:** Firebase Core, `firebase_messaging`, & `flutter_local_notifications`
- **Backend Companion:** [**Pagesy API**](https://github.com/YooSadewa/pagesy_api) (Laravel + Lighthouse GraphQL)

```text
lib/
├── app/           # App bootstrap, router & root shell
├── core/          # Network clients, auth interceptor, secure storage, theme & shared UI
└── features/      # Feature-first modules:
    ├── auth/             # Sign up, login, email verification & password reset
    ├── books/            # Search, Open Library integration, pinned & favorites
    ├── friends/          # Friend requests & social reading feed
    ├── home/             # Daily overview, recommendations & quick resume
    ├── notifications/    # In-app & FCM push notifications
    ├── profile/          # Profile management, avatar upload & reading stats
    ├── reading_session/  # Live session tracker, history & offline sync queue
    └── splash/           # Branded splash experience
```

---

## 🧑‍💻 Running Locally (Developers)

### Prerequisites
- Flutter SDK (`3.47+`)
- Android Studio / Xcode (for emulator or physical device testing)
- A running instance of [**pagesy_api**](https://github.com/YooSadewa/pagesy_api)

### Setup Steps
```bash
# 1. Clone the repository
git clone https://github.com/YooSadewa/pagesy_app.git
cd pagesy_app

# 2. Install dependencies
flutter pub get

# 3. Run the app pointing to your local GraphQL endpoint
flutter run --dart-define=GRAPHQL_URL=http://10.0.2.2:8000/pagesy
```

> **Note on Configuration & Security:**
> - Never commit `google-services.json` production credentials, signing keystores (`*.jks`, `*.keystore`), or `key.properties` to public repositories.
> - Production API endpoints are injected at build time via `--dart-define=GRAPHQL_URL=...` inside CI/CD rather than hardcoded in source control.

---

## 🤝 Ecosystem

- **Mobile Client:** [`YooSadewa/pagesy_app`](https://github.com/YooSadewa/pagesy_app) *(this repository)*
- **GraphQL Backend:** [`YooSadewa/pagesy_api`](https://github.com/YooSadewa/pagesy_api)

---

<p align="center">
  Built with ❤️ for readers who want to turn pages into habits.
</p>
