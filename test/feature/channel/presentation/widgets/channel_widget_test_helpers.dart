import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/routing/app_routes.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/playlist/presentation/args/playlist_details_args.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_details_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_home_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_video_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_playlist_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/paginated_channel_videos_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/paginated_channel_playlists_entity.dart';
import 'package:stream_pro/feature/channel/presentation/screens/channel_screen.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_details_cubit/channel_details_cubit.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_details_cubit/channel_details_state.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_home_tab_cubit/channel_home_tab_cubit.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_home_tab_cubit/channel_home_tab_state.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_videos_cubit/channel_videos_cubit.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_videos_cubit/channel_videos_state.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_playlists_cubit/channel_playlists_cubit.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_playlists_cubit/channel_playlists_state.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_state.dart';
import 'package:stream_pro/generated/l10n.dart';

const testChannelId = 'channel-123';

// ======================================================
// Mocks
// ======================================================

class MockChannelDetailsCubit extends MockCubit<ChannelDetailsState>
    implements ChannelDetailsCubit {}

class MockChannelHomeTabCubit extends MockCubit<ChannelHomeTabState>
    implements ChannelHomeTabCubit {}

class MockChannelVideosCubit extends MockCubit<ChannelVideosState>
    implements ChannelVideosCubit {}

class MockChannelPlaylistsCubit extends MockCubit<ChannelPlaylistsState>
    implements ChannelPlaylistsCubit {}

class MockWatchLaterButtonCubit extends MockCubit<WatchLaterButtonState>
    implements WatchLaterButtonCubit {}

// ======================================================
// Test Dependencies
// ======================================================

class ChannelWidgetTestMocks {
  final detailsCubit = MockChannelDetailsCubit();
  final homeCubit = MockChannelHomeTabCubit();
  final videosCubit = MockChannelVideosCubit();
  final playlistsCubit = MockChannelPlaylistsCubit();
  final watchLaterButtonCubit = MockWatchLaterButtonCubit();

  void stubActions() {
    when(
      () => detailsCubit.fetchChannelDetails(testChannelId),
    ).thenAnswer((_) async {});

    when(
      () => homeCubit.fetchChannelHome(testChannelId),
    ).thenAnswer((_) async {});

    when(
      () => videosCubit.fetchChannelVideos(testChannelId),
    ).thenAnswer((_) async {});

    when(
      () => videosCubit.loadMoreVideos(testChannelId),
    ).thenAnswer((_) async {});

    when(
      () => playlistsCubit.fetchChannelPlaylists(testChannelId),
    ).thenAnswer((_) async {});

    when(
      () => playlistsCubit.loadMorePlaylists(testChannelId),
    ).thenAnswer((_) async {});
  }
}

// ======================================================
// Fixtures
// ======================================================

ChannelDetailsEntity createChannelDetails({bool isOwner = true}) {
  return ChannelDetailsEntity(
    channelId: testChannelId,
    title: 'Stream Pro',
    description: 'Flutter and programming content',
    thumbnailUrl: '',
    channelImageUrl: '',
    videosCount: 120,
    subscriptionsCount: 500,
    totalViews: 25000,
    isSubscribed: true,
    isOwner: isOwner,
    createdAt: DateTime.utc(2026, 1, 10),
  );
}

ChannelVideoEntity createChannelVideo(String id, {String? title}) {
  return ChannelVideoEntity(
    id: id,
    title: title ?? 'Video $id',
    thumbnailUrl: '',
    duration: 180,
    views: 1500,
    createdAt: DateTime.utc(2026, 1, 10),
    isLikedByUser: false,
    isInWatchLater: false,
  );
}

ChannelPlaylistEntity createChannelPlaylist(String id) {
  return ChannelPlaylistEntity(
    id: id,
    title: 'Playlist $id',
    description: 'Description $id',
    thumbnails: [],
    videosCount: 5,
    isPublic: true,
  );
}

ChannelHomeEntity createChannelHome({
  List<ChannelVideoEntity> videos = const [],
  List<ChannelPlaylistEntity> playlists = const [],
}) {
  return ChannelHomeEntity(videos: videos, playlists: playlists);
}

PaginatedChannelVideosEntity createChannelVideosPage({
  required List<ChannelVideoEntity> items,
  int pageNumber = 1,
  int pageSize = 10,
  bool hasNextPage = false,
  int? totalCount,
  int? totalPages,
}) {
  return PaginatedChannelVideosEntity(
    items: items,
    pageNumber: pageNumber,
    pageSize: pageSize,
    totalCount: totalCount ?? items.length,
    totalPages: totalPages ?? 1,
    hasNextPage: hasNextPage,
  );
}

PaginatedChannelPlaylistsEntity createChannelPlaylistsPage({
  required List<ChannelPlaylistEntity> items,
  int pageNumber = 1,
  int pageSize = 10,
  bool hasNextPage = false,
  int? totalCount,
  int? totalPages,
}) {
  return PaginatedChannelPlaylistsEntity(
    items: items,
    pageNumber: pageNumber,
    pageSize: pageSize,
    totalCount: totalCount ?? items.length,
    totalPages: totalPages ?? 1,
    hasNextPage: hasNextPage,
  );
}

// ======================================================
// Pump Helper
// ======================================================

Future<void> pumpChannelScreen(
  WidgetTester tester, {
  required ChannelWidgetTestMocks mocks,
  ChannelDetailsState? detailsState,
  ChannelHomeTabState? homeState,
  ChannelVideosState? videosState,
  ChannelPlaylistsState? playlistsState,
}) async {
  final resolvedDetailsState =
      detailsState ??
      ChannelDetailsLoadedState(details: createChannelDetails());

  final resolvedHomeState =
      homeState ??
      ChannelHomeTabLoadedState(
        home: createChannelHome(videos: [createChannelVideo('default-home')]),
      );

  final resolvedVideosState =
      videosState ??
      ChannelVideosLoadedState(
        videos: createChannelVideosPage(
          items: [createChannelVideo('default-video')],
        ),
      );

  final resolvedPlaylistsState =
      playlistsState ??
      ChannelPlaylistsLoadedState(
        playlists: createChannelPlaylistsPage(
          items: [createChannelPlaylist('default-playlist')],
        ),
      );

  whenListen(
    mocks.detailsCubit,
    const Stream<ChannelDetailsState>.empty(),
    initialState: resolvedDetailsState,
  );

  whenListen(
    mocks.homeCubit,
    const Stream<ChannelHomeTabState>.empty(),
    initialState: resolvedHomeState,
  );

  whenListen(
    mocks.videosCubit,
    const Stream<ChannelVideosState>.empty(),
    initialState: resolvedVideosState,
  );

  whenListen(
    mocks.playlistsCubit,
    const Stream<ChannelPlaylistsState>.empty(),
    initialState: resolvedPlaylistsState,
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
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MultiBlocProvider(
          providers: [
            BlocProvider<ChannelDetailsCubit>.value(value: mocks.detailsCubit),
            BlocProvider<ChannelHomeTabCubit>.value(value: mocks.homeCubit),
            BlocProvider<ChannelVideosCubit>.value(value: mocks.videosCubit),
            BlocProvider<ChannelPlaylistsCubit>.value(
              value: mocks.playlistsCubit,
            ),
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
              if (settings.name == AppRoutes.playlistDetails) {
                final args = settings.arguments as PlaylistDetailsArgs;

                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => Scaffold(
                    body: Center(
                      child: Text('Playlist Details: ${args.playlistId}'),
                    ),
                  ),
                );
              }

              return null;
            },
            home: const ChannelScreen(channelId: testChannelId),
          ),
        );
      },
    ),
  );

  await tester.pumpAndSettle();
}

// ======================================================
// Shared UI Helpers
// ======================================================

Future<void> openChannelTab(WidgetTester tester, String tabTitle) async {
  await tester.tap(find.widgetWithText(Tab, tabTitle));
  await tester.pumpAndSettle();
}

Finder findChannelTabScrollable(String pageKey) {
  return find
      .descendant(
        of: find.byKey(PageStorageKey<String>(pageKey)),
        matching: find.byType(Scrollable),
      )
      .first;
}

Finder findInChannelTab(String pageKey, Finder target) {
  return find.descendant(
    of: find.byKey(PageStorageKey<String>(pageKey)),
    matching: target,
  );
}
