import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/shimmer_list/shimmer_list.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_widget.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/Likes/domain/entities/channel_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/liked_video_item_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/liked_videos_feed_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/video_entity.dart';
import 'package:stream_pro/feature/Likes/presentation/controllers/liked_videos_cubit/liked_videos_cubit.dart';
import 'package:stream_pro/feature/Likes/presentation/controllers/liked_videos_cubit/liked_videos_state.dart';
import 'package:stream_pro/feature/Likes/presentation/screens/liked_videos_screen.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_state.dart';
import 'package:stream_pro/generated/l10n.dart';

class MockLikedVideosCubit extends MockCubit<LikedVideosState>
    implements LikedVideosCubit {}

class MockWatchLaterButtonCubit extends MockCubit<WatchLaterButtonState>
    implements WatchLaterButtonCubit {}

const testVideoId = 'video-123';
const testChannelId = 'channel-123';

void main() {
  late MockLikedVideosCubit likedVideosCubit;

  setUp(() {
    likedVideosCubit = MockLikedVideosCubit();
  });

  group('LikedVideosScreen', () {
    testWidgets('should display shimmer while loading', (tester) async {
      // Arrange
      whenListen(
        likedVideosCubit,
        const Stream<LikedVideosState>.empty(),
        initialState: const LikedVideosLoading(),
      );

      // Act
      await pumpLikedVideosScreen(tester, likedVideosCubit);

      // Assert
      expect(find.byType(ShimmerList), findsOneWidget);
      expect(find.byType(AppErrorWidget), findsNothing);
      expect(find.byType(VideoCardWidget), findsNothing);
    });

    testWidgets('should display error when initial fetching fails', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to load liked videos';

      whenListen(
        likedVideosCubit,
        const Stream<LikedVideosState>.empty(),
        initialState: const LikedVideosError(errorMessage),
      );

      // Act
      await pumpLikedVideosScreen(tester, likedVideosCubit);

      // Assert
      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);
      expect(find.byType(VideoCardWidget), findsNothing);
    });

    testWidgets('should retry fetching liked videos when retry is tapped', (
      tester,
    ) async {
      // Arrange
      when(() => likedVideosCubit.fetchLikedVideos()).thenAnswer((_) async {});

      whenListen(
        likedVideosCubit,
        const Stream<LikedVideosState>.empty(),
        initialState: const LikedVideosError('Failed to load liked videos'),
      );

      await pumpLikedVideosScreen(tester, likedVideosCubit);

      // Act
      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      // Assert
      verify(() => likedVideosCubit.fetchLikedVideos()).called(1);
    });

    testWidgets('should display empty widget when there are no liked videos', (
      tester,
    ) async {
      // Arrange
      final emptyFeed = createLikedVideosFeed(items: []);

      whenListen(
        likedVideosCubit,
        const Stream<LikedVideosState>.empty(),
        initialState: LikedVideosLoaded(emptyFeed),
      );

      // Act
      await pumpLikedVideosScreen(tester, likedVideosCubit);

      // Assert
      expect(find.byType(AppEmptyWidget), findsOneWidget);
      expect(find.text(S.current.youHaventLikedAnyVideosYet), findsOneWidget);
      expect(find.byType(VideoCardWidget), findsNothing);
    });

    testWidgets('should display liked videos when fetching succeeds', (
      tester,
    ) async {
      // Arrange
      final feed = createLikedVideosFeed();

      whenListen(
        likedVideosCubit,
        const Stream<LikedVideosState>.empty(),
        initialState: LikedVideosLoaded(feed),
      );

      // Act
      await pumpLikedVideosScreen(tester, likedVideosCubit);

      // Assert
      expect(find.byType(VideoCardWidget), findsOneWidget);
      expect(find.text('Flutter Widget Testing'), findsOneWidget);
      expect(find.byType(AppEmptyWidget), findsNothing);
      expect(find.byType(AppErrorWidget), findsNothing);
    });

    testWidgets(
      'should keep previous videos and show error when refresh fails',
      (tester) async {
        // Arrange
        const errorMessage = 'Failed to refresh liked videos';

        final feed = createLikedVideosFeed();
        final streamController = StreamController<LikedVideosState>();

        addTearDown(streamController.close);

        whenListen(
          likedVideosCubit,
          streamController.stream,
          initialState: LikedVideosLoaded(feed),
        );

        // Act
        await pumpLikedVideosScreen(tester, likedVideosCubit);

        streamController.add(LikedVideosError(errorMessage, feed: feed));

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Assert: previous videos are still displayed.
        expect(find.byType(VideoCardWidget), findsOneWidget);
        expect(find.text('Flutter Widget Testing'), findsOneWidget);

        // Assert: refresh error is displayed through SnackBar.
        expect(find.text(errorMessage), findsOneWidget);
        expect(find.byType(AppErrorWidget), findsNothing);
      },
    );
  });
}

LikedVideosFeedEntity createLikedVideosFeed({
  List<LikedVideoItemEntity>? items,
}) {
  return LikedVideosFeedEntity(
    items: items ?? [createLikedVideoItem()],
    videoCount: items?.length ?? 1,
  );
}

LikedVideoItemEntity createLikedVideoItem() {
  return LikedVideoItemEntity(
    id: 'liked-item-123',
    createdAt: DateTime.utc(2026, 12, 1),
    video: VideoEntity(
      id: testVideoId,
      createdAt: '2026-12-01T10:00:00Z',
      channel: const ChannelEntity(
        id: testChannelId,
        title: 'Stream Pro',
        channelImageUrl: '',
      ),
      title: 'Flutter Widget Testing',
      durationSeconds: 180,
      thumbnailUrl: '',
      views: 1500,
    ),
  );
}

Future<void> pumpLikedVideosScreen(
  WidgetTester tester,
  LikedVideosCubit cubit,
) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(390, 844);

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final watchLaterButtonCubit = MockWatchLaterButtonCubit();

  whenListen(
    watchLaterButtonCubit,
    const Stream<WatchLaterButtonState>.empty(),
    initialState: const WatchLaterButtonInitial(),
  );

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, _) {
        return MaterialApp(
          locale: const Locale('en'),
          theme: AppThemes.getTheme(AppThemeType.light),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<LikedVideosCubit>.value(value: cubit),
              BlocProvider<WatchLaterButtonCubit>.value(
                value: watchLaterButtonCubit,
              ),
            ],
            child: const LikedVideosScreen(),
          ),
        );
      },
    ),
  );

  // Avoid pumpAndSettle because the shimmer animation is continuous.
  await tester.pump();
}
