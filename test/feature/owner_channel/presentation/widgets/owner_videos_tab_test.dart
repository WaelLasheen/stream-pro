import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/routing/app_routes.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_sliver.dart';
import 'package:stream_pro/core/shared/widgets/channel/common_slivers.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_sliver.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_shimmer.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_buttons/tab_fabs.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_videos_cubit/owner_videos_state.dart';
import 'package:stream_pro/generated/l10n.dart';
import 'owner_channel_widget_test_helpers.dart';

Widget buildResultRoute(
  BuildContext context,
  RouteSettings settings,
  bool? result,
) {
  return Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Fake Child Route'),
          if (settings.arguments != null)
            Text('Video ID: ${settings.arguments}'),
          TextButton(
            onPressed: () => Navigator.of(context).pop<dynamic>(result),
            child: const Text('Return to owner channel'),
          ),
        ],
      ),
    ),
  );
}

void main() {
  late OwnerChannelWidgetTestMocks mocks;

  setUp(() {
    mocks = OwnerChannelWidgetTestMocks();
    mocks.stubActions();
  });

  final video = createOwnerVideo('video-1', title: 'Flutter Testing');

  final videosPage = createOwnerVideosPage(
    items: [video],
    pageNumber: 1,
    hasNextPage: true,
    totalCount: 2,
    totalPages: 2,
  );

  group('OwnerVideosTab State Rendering', () {
    testWidgets('displays video shimmer while initial videos are loading', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: const OwnerVideosLoadingState(),
        settle: false,
      );

      expect(find.byType(VideoCardShimmer), findsWidgets);
      expect(find.byType(VideoCardWidget), findsNothing);
    });

    testWidgets('displays initial error and retries fetching videos', (
      tester,
    ) async {
      const errorMessage = 'Could not load owner videos';

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: const OwnerVideosErrorState(message: errorMessage),
      );

      expect(find.byType(AppErrorSliver), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);
      expect(find.text(S.current.retry), findsOneWidget);

      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(() => mocks.ownerVideosCubit.fetchOwnerVideos()).called(1);
    });

    testWidgets('displays loaded videos', (tester) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosLoadedState(videos: videosPage),
      );

      expect(find.byType(VideoCardWidget), findsOneWidget);
      expect(find.text(video.title), findsOneWidget);
      expect(find.byType(AppEmptySliver), findsNothing);
    });

    testWidgets('displays empty state when there are no videos', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosLoadedState(videos: createOwnerVideosPage()),
      );

      expect(find.byType(AppEmptySliver), findsOneWidget);
      expect(find.text(S.current.noVideosYet), findsOneWidget);
      expect(find.byType(VideoCardWidget), findsNothing);
    });
  });

  group('OwnerVideosTab Pagination UI', () {
    testWidgets('displays load more loader while loading the next page', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosLoadedState(
          videos: videosPage,
          isLoadingMore: true,
        ),
        settle: false,
      );

      expect(find.byType(VideoCardWidget), findsOneWidget);
      expect(find.byType(SliverLoadMoreLoader), findsOneWidget);
    });

    testWidgets('displays load more error and retries pagination', (
      tester,
    ) async {
      const errorMessage = 'Could not load more videos';

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosErrorState(
          message: errorMessage,
          videos: videosPage,
          isRefreshError: false,
        ),
      );

      expect(find.byType(VideoCardWidget), findsOneWidget);
      expect(find.byType(SliverLoadMoreError), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);

      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(() => mocks.ownerVideosCubit.loadMoreVideos()).called(1);

      verifyNever(() => mocks.ownerVideosCubit.refreshOwnerVideos());
    });

    testWidgets('displays refresh error and retries refreshing first page', (
      tester,
    ) async {
      const errorMessage = 'Could not refresh videos';

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosErrorState(
          message: errorMessage,
          videos: videosPage,
          isRefreshError: true,
        ),
      );

      expect(find.byType(VideoCardWidget), findsOneWidget);
      expect(find.byType(SliverLoadMoreError), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);

      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(() => mocks.ownerVideosCubit.refreshOwnerVideos()).called(1);

      verifyNever(() => mocks.ownerVideosCubit.loadMoreVideos());
    });
  });

  group('OwnerVideosTab Upload Navigation', () {
    testWidgets('refreshes videos when upload route returns true', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosLoadedState(videos: videosPage),
        routeBuilders: {
          AppRoutes.uploadVideo: (context, settings) =>
              buildResultRoute(context, settings, true),
        },
      );

      await tester.tap(find.byType(TabFab));
      await tester.pumpAndSettle();

      expect(find.text('Fake Child Route'), findsOneWidget);

      await tester.tap(find.text('Return to owner channel'));
      await tester.pumpAndSettle();

      verify(() => mocks.ownerVideosCubit.refreshOwnerVideos()).called(1);

      verifyNever(() => mocks.ownerVideosCubit.fetchOwnerVideos());
    });

    testWidgets('does not refresh when upload route returns false', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosLoadedState(videos: videosPage),
        routeBuilders: {
          AppRoutes.uploadVideo: (context, settings) =>
              buildResultRoute(context, settings, false),
        },
      );

      await tester.tap(find.byType(TabFab));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Return to owner channel'));
      await tester.pumpAndSettle();

      verifyNever(() => mocks.ownerVideosCubit.refreshOwnerVideos());
    });

    testWidgets('does not refresh when upload route returns null', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosLoadedState(videos: videosPage),
        routeBuilders: {
          AppRoutes.uploadVideo: (context, settings) =>
              buildResultRoute(context, settings, null),
        },
      );

      await tester.tap(find.byType(TabFab));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Return to owner channel'));
      await tester.pumpAndSettle();

      verifyNever(() => mocks.ownerVideosCubit.refreshOwnerVideos());
    });
  });

  group('OwnerVideosTab Edit Navigation', () {
    testWidgets('refreshes videos when edit route returns true', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosLoadedState(videos: videosPage),
        routeBuilders: {
          AppRoutes.editVideo: (context, settings) =>
              buildResultRoute(context, settings, true),
        },
      );

      await tester.tap(find.text(video.title));
      await tester.pumpAndSettle();

      expect(find.text('Fake Child Route'), findsOneWidget);
      expect(find.text('Video ID: ${video.id}'), findsOneWidget);

      await tester.tap(find.text('Return to owner channel'));
      await tester.pumpAndSettle();

      verify(() => mocks.ownerVideosCubit.refreshOwnerVideos()).called(1);

      verifyNever(() => mocks.ownerVideosCubit.fetchOwnerVideos());
    });

    testWidgets('does not refresh when edit route returns false', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosLoadedState(videos: videosPage),
        routeBuilders: {
          AppRoutes.editVideo: (context, settings) =>
              buildResultRoute(context, settings, false),
        },
      );

      await tester.tap(find.text(video.title));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Return to owner channel'));
      await tester.pumpAndSettle();

      verifyNever(() => mocks.ownerVideosCubit.refreshOwnerVideos());
    });

    testWidgets('does not refresh when edit route returns null', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        videosState: OwnerVideosLoadedState(videos: videosPage),
        routeBuilders: {
          AppRoutes.editVideo: (context, settings) =>
              buildResultRoute(context, settings, null),
        },
      );

      await tester.tap(find.text(video.title));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Return to owner channel'));
      await tester.pumpAndSettle();

      verifyNever(() => mocks.ownerVideosCubit.refreshOwnerVideos());
    });
  });
}
