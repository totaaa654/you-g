import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'core/auth/google_auth_providers.dart';
import 'core/push/push_notification_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/auth/presentation/providers/auth_controller.dart';
import 'features/notifications/presentation/providers/notifications_providers.dart';
import 'firebase_options.dart';

/// Top-level, not a closure — required by `FirebaseMessaging.onBackgroundMessage`, which runs
/// this in its own isolate on Android/iOS (unsupported on web; the service worker handles that).
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }

  // serverClientId (needed so the resulting ID token is audienced for our backend's one trusted
  // Web client — see core/auth/google_auth_providers.dart) is separate from clientId (the
  // platform's own OAuth client, used to start the native flow at all). Android/iOS read their
  // own clientId from google-services.json/GoogleService-Info.plist and additionally need
  // serverClientId passed explicitly to get a backend-verifiable token. Web has no such config
  // file, so clientId is passed explicitly instead — and google_sign_in_web asserts
  // serverClientId must be null there, since on web there's only one client concept and it's
  // already serving both roles (our one Web OAuth client is both).
  await GoogleSignIn.instance.initialize(
    clientId: kIsWeb ? googleWebClientId : null,
    serverClientId: kIsWeb ? null : googleWebClientId,
  );

  runApp(const ProviderScope(child: YouGApp()));
}

class YouGApp extends ConsumerStatefulWidget {
  const YouGApp({super.key});

  @override
  ConsumerState<YouGApp> createState() => _YouGAppState();
}

class _YouGAppState extends ConsumerState<YouGApp> {
  @override
  void initState() {
    super.initState();
    // The push that launched the app from a terminated state (as opposed to one tapped while
    // merely backgrounded, which `firebaseOnMessageOpenedAppProvider` covers instead) only
    // surfaces via this one-shot check, not the `onMessageOpenedApp` stream.
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) _openFromPush(message);
    });
  }

  void _openFromPush(RemoteMessage message) {
    final route = routeForPushData(message.data);
    if (route == null) return;

    // Best-effort — if the session hasn't finished restoring yet, the router's own auth
    // redirect will bounce this back to login same as any other route the user isn't
    // authenticated for yet; there's no reliable earlier point to hook this in from.
    final router = ref.read(appRouterProvider);
    switch (route.mode) {
      case PushNavigationMode.push:
        router.push(route.path);
      case PushNavigationMode.go:
        router.go(route.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    ref.listen(authControllerProvider, (previous, next) {
      final wasSignedIn = previous != null && isAuthenticated(previous);
      final isSignedIn = isAuthenticated(next);

      if (isSignedIn && !wasSignedIn) {
        ref.read(pushNotificationServiceProvider).registerForCurrentUser();
      } else if (!isSignedIn && wasSignedIn) {
        ref.read(pushNotificationServiceProvider).unregisterForCurrentUser();
      }
    });

    ref.listen(googleAuthenticationEventsProvider, (previous, next) {
      final event = next.valueOrNull;
      if (event is! GoogleSignInAuthenticationEventSignIn) return;

      final idToken = event.user.authentication.idToken;
      if (idToken == null) return;

      ref.read(authControllerProvider.notifier).signInWithGoogle(idToken);
    });

    ref.listen(firebaseOnMessageProvider, (previous, next) {
      // App is already open when the push arrives — sync the in-app list instead of
      // surfacing a redundant system banner on top of the UI the user is looking at.
      if (next.hasValue) {
        ref.read(notificationsListProvider.notifier).refresh();
      }
    });

    ref.listen(firebaseOnMessageOpenedAppProvider, (previous, next) {
      final message = next.valueOrNull;
      if (message != null) _openFromPush(message);
    });

    return MaterialApp.router(
      title: 'You G?',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(appThemeModeProvider),
      routerConfig: router,
    );
  }
}
