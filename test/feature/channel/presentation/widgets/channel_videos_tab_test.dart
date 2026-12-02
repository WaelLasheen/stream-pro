import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:stream_pro/core/shared/widgets/video_card/video_card_widget.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_videos_cubit/channel_videos_state.dart';
import 'package:stream_pro/generated/l10n.dart';

import 'channel_widget_test_helpers.dart';

void main() {
  late ChannelWidgetTestMocks mocks;

  setUp(() {
    mocks = ChannelWidgetTestMocks();
    mocks.stubActions();
  });

  group('Channel Videos Tab', () {
    testWidgets('should display video cards when videos are loaded', (
      tester,
    ) async {
      // Arrange
      final video = createChannelVideo('video-1');

      final videos = createChannelVideosPage(
        items: [video],
        hasNextPage: false,
      );

      final videosKey = 'channel_videos_$testChannelId';

      // Act
      await pumpChannelScreen(
        tester,
        mocks: mocks,
        videosState: ChannelVideosLoadedState(videos: videos),
      );

      await openChannelTab(tester, S.current.videos);

      // Assert
      expect(
        findInChannelTab(videosKey, find.byType(VideoCardWidget)),
        findsOneWidget,
      );

      expect(find.text(video.title), findsOneWidget);
    });

    testWidgets('should display empty widget when channel has no videos', (
      tester,
    ) async {
      // Arrange
      final videos = createChannelVideosPage(items: []);
      final videosKey = 'channel_videos_$testChannelId';

      // Act
      await pumpChannelScreen(
        tester,
        mocks: mocks,
        videosState: ChannelVideosLoadedState(videos: videos),
      );

      await openChannelTab(tester, S.current.videos);

      // Assert
      expect(
        findInChannelTab(videosKey, find.byType(AppEmptyWidget)),
        findsOneWidget,
      );

      expect(
        findInChannelTab(videosKey, find.text(S.current.noVideosFound)),
        findsOneWidget,
      );

      expect(
        findInChannelTab(videosKey, find.byType(VideoCardWidget)),
        findsNothing,
      );
    });

    testWidgets('should display initial error and retry fetching videos', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to load channel videos';
      final videosKey = 'channel_videos_$testChannelId';

      // Act
      await pumpChannelScreen(
        tester,
        mocks: mocks,
        videosState: const ChannelVideosErrorState(message: errorMessage),
      );

      await openChannelTab(tester, S.current.videos);

      // Assert
      expect(
        findInChannelTab(videosKey, find.byType(AppErrorWidget)),
        findsOneWidget,
      );

      expect(find.text(errorMessage), findsOneWidget);
      expect(find.text(S.current.retry), findsOneWidget);

      // Retry
      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(
        () => mocks.videosCubit.fetchChannelVideos(testChannelId),
      ).called(1);
    });

    testWidgets(
      'should keep previous videos and retry after pagination failure',
      (tester) async {
        // Arrange
        const errorMessage = 'Failed to load more videos';

        final video = createChannelVideo('video-1');

        final previousVideos = createChannelVideosPage(
          items: [video],
          pageNumber: 1,
          hasNextPage: true,
          totalCount: 20,
          totalPages: 2,
        );

        final videosKey = 'channel_videos_$testChannelId';

        // Act
        await pumpChannelScreen(
          tester,
          mocks: mocks,
          videosState: ChannelVideosErrorState(
            message: errorMessage,
            videos: previousVideos,
          ),
        );

        await openChannelTab(tester, S.current.videos);

        // Assert: previous results remain visible.
        expect(
          findInChannelTab(videosKey, find.byType(VideoCardWidget)),
          findsOneWidget,
        );

        expect(find.text(video.title), findsOneWidget);
        expect(find.text(errorMessage), findsOneWidget);
        expect(find.text(S.current.retry), findsOneWidget);

        // Retry pagination.
        await tester.ensureVisible(find.text(S.current.retry));
        await tester.pumpAndSettle();

        await tester.tap(find.text(S.current.retry));
        await tester.pump();

        verify(() => mocks.videosCubit.loadMoreVideos(testChannelId)).called(1);
      },
    );

    testWidgets(
      'should request more videos when scrolling near the end of the list',
      (tester) async {
        // Arrange
        final videosList = List.generate(
          30,
          (index) => createChannelVideo('video-$index'),
        );

        final videos = createChannelVideosPage(
          items: videosList,
          pageNumber: 1,
          pageSize: 10,
          totalCount: 30,
          totalPages: 3,
          hasNextPage: true,
        );

        await pumpChannelScreen(
          tester,
          mocks: mocks,
          videosState: ChannelVideosLoadedState(videos: videos),
        );

        await openChannelTab(tester, S.current.videos);

        // Act
        final scrollable = findChannelTabScrollable(
          'channel_videos_$testChannelId',
        );

        await tester.fling(scrollable, const Offset(0, -5000), 10000);

        await tester.pumpAndSettle();

        // Assert
        verify(() => mocks.videosCubit.loadMoreVideos(testChannelId)).called(1);
      },
    );
  });
}
