import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/Likes/domain/entities/channel_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/liked_video_item_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/liked_videos_feed_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/video_entity.dart';
import 'package:stream_pro/feature/Likes/domain/use_cases/get_liked_videos_use_case.dart';
import 'package:stream_pro/feature/Likes/presentation/controllers/liked_videos_cubit/liked_videos_cubit.dart';
import 'package:stream_pro/feature/Likes/presentation/controllers/liked_videos_cubit/liked_videos_state.dart';

class MockGetLikedVideosUseCase extends Mock implements GetLikedVideosUseCase {}

LikedVideosFeedEntity createLikedVideosFeed({
  String likeId = 'like-1',
  String videoId = 'video-1',
  String title = 'Flutter Testing',
  int views = 150,
}) {
  return LikedVideosFeedEntity(
    items: [
      LikedVideoItemEntity(
        id: likeId,
        createdAt: DateTime(2026, 12, 1),
        video: VideoEntity(
          id: videoId,
          createdAt: '2026-11-28T10:00:00.000Z',
          channel: const ChannelEntity(
            id: 'channel-1',
            title: 'Stream Pro',
            channelImageUrl: 'channel.jpg',
          ),
          title: title,
          durationSeconds: 120,
          thumbnailUrl: 'thumbnail.jpg',
          views: views,
        ),
      ),
    ],
    videoCount: 1,
  );
}

void main() {
  late MockGetLikedVideosUseCase getLikedVideosUseCase;
  late LikedVideosCubit cubit;

  setUp(() {
    getLikedVideosUseCase = MockGetLikedVideosUseCase();
    cubit = LikedVideosCubit(getLikedVideosUseCase);
  });

  tearDown(() async {
    await cubit.close();
  });

  group('fetchLikedVideos - Initial Fetch', () {
    blocTest<LikedVideosCubit, LikedVideosState>(
      'should emit Loading then Loaded when fetch succeeds',
      build: () {
        final feed = createLikedVideosFeed();

        when(
          () => getLikedVideosUseCase(),
        ).thenAnswer((_) async => Right<Failure, LikedVideosFeedEntity>(feed));

        return LikedVideosCubit(getLikedVideosUseCase);
      },
      act: (cubit) => cubit.fetchLikedVideos(),
      expect: () => [
        const LikedVideosLoading(),
        LikedVideosLoaded(createLikedVideosFeed()),
      ],
      verify: (_) {
        verify(() => getLikedVideosUseCase()).called(1);
      },
    );

    blocTest<LikedVideosCubit, LikedVideosState>(
      'should emit Loading then Error without feed when fetch fails',
      build: () {
        when(() => getLikedVideosUseCase()).thenAnswer(
          (_) async => const Left<Failure, LikedVideosFeedEntity>(
            ServerFailure('Failed to load liked videos', statusCode: 500),
          ),
        );

        return LikedVideosCubit(getLikedVideosUseCase);
      },
      act: (cubit) => cubit.fetchLikedVideos(),
      expect: () => [
        const LikedVideosLoading(),
        const LikedVideosError('Failed to load liked videos'),
      ],
      verify: (_) {
        verify(() => getLikedVideosUseCase()).called(1);
      },
    );
  });

  group('fetchLikedVideos - Refresh', () {
    final oldFeed = createLikedVideosFeed(
      likeId: 'old-like',
      videoId: 'old-video',
      title: 'Old Video',
    );

    final newFeed = createLikedVideosFeed(
      likeId: 'new-like',
      videoId: 'new-video',
      title: 'New Video',
    );

    blocTest<LikedVideosCubit, LikedVideosState>(
      'should emit Loaded with new feed when refresh succeeds',
      build: () {
        when(() => getLikedVideosUseCase()).thenAnswer(
          (_) async => Right<Failure, LikedVideosFeedEntity>(newFeed),
        );

        return LikedVideosCubit(getLikedVideosUseCase);
      },
      seed: () => LikedVideosLoaded(oldFeed),
      act: (cubit) => cubit.fetchLikedVideos(showLoading: false),
      expect: () => [LikedVideosLoaded(newFeed)],
      verify: (_) {
        verify(() => getLikedVideosUseCase()).called(1);
      },
    );

    blocTest<LikedVideosCubit, LikedVideosState>(
      'should preserve old feed when refresh fails',
      build: () {
        when(() => getLikedVideosUseCase()).thenAnswer(
          (_) async => const Left<Failure, LikedVideosFeedEntity>(
            ServerFailure('Refresh failed', statusCode: 500),
          ),
        );

        return LikedVideosCubit(getLikedVideosUseCase);
      },
      seed: () => LikedVideosLoaded(oldFeed),
      act: (cubit) => cubit.fetchLikedVideos(showLoading: false),
      expect: () => [LikedVideosError('Refresh failed', feed: oldFeed)],
      verify: (_) {
        verify(() => getLikedVideosUseCase()).called(1);
      },
    );
  });

  group('fetchLikedVideos - Retry', () {
    blocTest<LikedVideosCubit, LikedVideosState>(
      'should emit Loading then Loaded when retry succeeds',
      build: () {
        final feed = createLikedVideosFeed();

        when(
          () => getLikedVideosUseCase(),
        ).thenAnswer((_) async => Right<Failure, LikedVideosFeedEntity>(feed));

        return LikedVideosCubit(getLikedVideosUseCase);
      },
      seed: () => const LikedVideosError('Failed to load liked videos'),
      act: (cubit) => cubit.fetchLikedVideos(),
      expect: () => [
        const LikedVideosLoading(),
        LikedVideosLoaded(createLikedVideosFeed()),
      ],
      verify: (_) {
        verify(() => getLikedVideosUseCase()).called(1);
      },
    );
  });
}
