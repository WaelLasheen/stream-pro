import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/routing/app_routes.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/owner_channel_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/owner_video_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/owner_playlist_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/subscriber_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/paginated_owner_videos_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/paginated_subscribers_entity.dart';
import 'package:stream_pro/feature/owner_channel/presentation/args/channel_editor_args.dart';
import 'package:stream_pro/feature/owner_channel/presentation/screens/owner_channel_screen.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_channel_cubit/owner_channel_cubit.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_channel_cubit/owner_channel_state.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_videos_cubit/owner_videos_cubit.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_videos_cubit/owner_videos_state.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_playlists_cubit/owner_playlists_cubit.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_playlists_cubit/owner_playlists_state.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/subscribers_cubit/subscribers_cubit.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/subscribers_cubit/subscribers_state.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_state.dart';
import 'package:stream_pro/generated/l10n.dart';

// ======================================================
// Mocks
// ======================================================

class MockOwnerChannelCubit extends MockCubit<OwnerChannelState>
    implements OwnerChannelCubit {}

class MockOwnerVideosCubit extends MockCubit<OwnerVideosState>
    implements OwnerVideosCubit {}

class MockOwnerPlaylistsCubit extends MockCubit<OwnerPlaylistsState>
    implements OwnerPlaylistsCubit {}

class MockSubscribersCubit extends MockCubit<SubscribersState>
    implements SubscribersCubit {}

class MockWatchLaterButtonCubit extends MockCubit<WatchLaterButtonState>
    implements WatchLaterButtonCubit {}
// ======================================================
// Fixtures
// ======================================================

OwnerChannelEntity createOwnerChannel({
  String id = 'channel-1',
  String title = 'My Channel',
  String? description = 'Channel description',
  String? channelImageUrl = '',
  String? thumbnailUrl = '',
  int videosCount = 12,
  int subscriptionsCount = 34,
  int totalViews = 5000,
}) {
  return OwnerChannelEntity(
    id: id,
    title: title,
    description: description,
    channelImageUrl: channelImageUrl,
    thumbnailUrl: thumbnailUrl,
    videosCount: videosCount,
    subscriptionsCount: subscriptionsCount,
    totalViews: totalViews,
  );
}

OwnerVideoEntity createOwnerVideo(String id, {String? title}) {
  return OwnerVideoEntity(
    id: id,
    title: title ?? 'Video $id',
    hlsUrl: 'https://example.com/$id.m3u8',
    thumbnailUrl: '',
    channelId: 'channel-1',
    channelTitle: 'My Channel',
    channelImageUrl: '',
    durationSeconds: 120,
    views: 1000,
    isPublished: true,
    createdAt: DateTime(2025, 1, 1),
  );
}

OwnerPlaylistEntity createOwnerPlaylist(String id, {String? title}) {
  return OwnerPlaylistEntity(
    id: id,
    title: title ?? 'Playlist $id',
    description: 'Playlist description',
    isPublic: true,
    createdAt: DateTime(2025, 1, 1),
    updatedAt: DateTime(2025, 1, 2),
    videoCount: 3,
    thumbnails: const [],
  );
}

SubscriberEntity createSubscriber(String id, {String? name}) {
  return SubscriberEntity(
    subscriptionId: 'subscription-$id',
    userChannelId: 'user-channel-$id',
    name: name ?? 'Subscriber $id',
    email: '$id@example.com',
    avatarUrl: '',
    createdAt: DateTime(2025, 1, 1),
  );
}

PaginatedOwnerVideosEntity createOwnerVideosPage({
  List<OwnerVideoEntity> items = const [],
  int pageNumber = 1,
  int pageSize = 10,
  int totalCount = 0,
  int totalPages = 0,
  bool hasNextPage = false,
}) {
  return PaginatedOwnerVideosEntity(
    items: items,
    pageNumber: pageNumber,
    pageSize: pageSize,
    totalCount: totalCount,
    totalPages: totalPages,
    hasNextPage: hasNextPage,
  );
}

PaginatedSubscribersEntity createSubscribersPage({
  List<SubscriberEntity> items = const [],
  int pageNumber = 1,
  int pageSize = 10,
}) {
  return PaginatedSubscribersEntity(
    items: items,
    pageNumber: pageNumber,
    pageSize: pageSize,
  );
}

// ======================================================
// Test Dependencies
// ======================================================

class OwnerChannelWidgetTestMocks {
  final ownerChannelCubit = MockOwnerChannelCubit();
  final ownerVideosCubit = MockOwnerVideosCubit();
  final ownerPlaylistsCubit = MockOwnerPlaylistsCubit();
  final subscribersCubit = MockSubscribersCubit();
  final watchLaterButtonCubit = MockWatchLaterButtonCubit();

  void stubActions() {
    when(
      () => ownerChannelCubit.fetchOwnerChannel(
        isCreationCompleted: any<bool>(named: 'isCreationCompleted'),
      ),
    ).thenAnswer((_) async {});

    when(() => ownerVideosCubit.fetchOwnerVideos()).thenAnswer((_) async {});

    when(() => ownerVideosCubit.loadMoreVideos()).thenAnswer((_) async {});

    when(() => ownerVideosCubit.refreshOwnerVideos()).thenAnswer((_) async {});

    when(
      () => ownerPlaylistsCubit.fetchOwnerPlaylists(),
    ).thenAnswer((_) async {});

    when(
      () => ownerPlaylistsCubit.fetchOwnerPlaylists(showLoading: false),
    ).thenAnswer((_) async {});

    when(() => subscribersCubit.fetchSubscribers()).thenAnswer((_) async {});

    when(() => subscribersCubit.loadMore()).thenAnswer((_) async {});
  }
}

// ======================================================
// Navigation Test Routes
// ======================================================

typedef OwnerChannelTestRouteBuilder =
    Widget Function(BuildContext context, RouteSettings settings);

// ======================================================
// Pump Helper
// ======================================================

Future<void> pumpOwnerChannelScreen(
  WidgetTester tester, {
  required OwnerChannelWidgetTestMocks mocks,
  OwnerChannelState? channelState,
  OwnerVideosState? videosState,
  OwnerPlaylistsState? playlistsState,
  SubscribersState? subscribersState,
  int initialTabIndex = 0,
  Map<String, OwnerChannelTestRouteBuilder> routeBuilders = const {},
  bool settle = true,
}) async {
  final resolvedChannelState =
      channelState ?? OwnerChannelLoadedState(createOwnerChannel());

  final resolvedVideosState =
      videosState ?? OwnerVideosLoadedState(videos: createOwnerVideosPage());

  final resolvedPlaylistsState =
      playlistsState ?? const OwnerPlaylistsLoadedState(playlists: []);

  final resolvedSubscribersState =
      subscribersState ??
      SubscribersLoadedState(subscribers: createSubscribersPage());

  whenListen(
    mocks.ownerChannelCubit,
    const Stream<OwnerChannelState>.empty(),
    initialState: resolvedChannelState,
  );

  whenListen(
    mocks.ownerVideosCubit,
    const Stream<OwnerVideosState>.empty(),
    initialState: resolvedVideosState,
  );

  whenListen(
    mocks.ownerPlaylistsCubit,
    const Stream<OwnerPlaylistsState>.empty(),
    initialState: resolvedPlaylistsState,
  );

  whenListen(
    mocks.subscribersCubit,
    const Stream<SubscribersState>.empty(),
    initialState: resolvedSubscribersState,
  );

  whenListen(
    mocks.watchLaterButtonCubit,
    const Stream<WatchLaterButtonState>.empty(),
    initialState: const WatchLaterButtonInitial(),
  );

  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(390, 844);

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MultiBlocProvider(
          providers: [
            BlocProvider<OwnerChannelCubit>.value(
              value: mocks.ownerChannelCubit,
            ),
            BlocProvider<OwnerVideosCubit>.value(value: mocks.ownerVideosCubit),
            BlocProvider<OwnerPlaylistsCubit>.value(
              value: mocks.ownerPlaylistsCubit,
            ),
            BlocProvider<SubscribersCubit>.value(value: mocks.subscribersCubit),
            BlocProvider<WatchLaterButtonCubit>.value(
              value: mocks.watchLaterButtonCubit,
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: S.delegate.supportedLocales,
            theme: AppThemes.getTheme(AppThemeType.light),
            onGenerateRoute: (settings) {
              if (settings.name == AppRoutes.channelEditor) {
                final args = settings.arguments as ChannelEditorArgs;

                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => Scaffold(
                    body: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Test Channel Editor'),
                        Text(args.channel?.title ?? 'New Channel'),
                        Text(
                          identical(args.cubit, mocks.ownerChannelCubit)
                              ? 'Same Owner Cubit'
                              : 'Different Owner Cubit',
                        ),
                      ],
                    ),
                  ),
                );
              }

              final routeBuilder = routeBuilders[settings.name];

              if (routeBuilder != null) {
                return MaterialPageRoute<dynamic>(
                  settings: settings,
                  builder: (context) => routeBuilder(context, settings),
                );
              }

              return null;
            },
            home: OwnerChannelScreen(initialTabIndex: initialTabIndex),
          ),
        );
      },
    ),
  );

  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}
