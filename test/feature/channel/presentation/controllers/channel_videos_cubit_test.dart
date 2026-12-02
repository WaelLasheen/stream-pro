import 'package:dartz/dartz.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_video_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/paginated_channel_videos_entity.dart';
import 'package:stream_pro/feature/channel/domain/use_cases/get_channel_videos_use_case.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_videos_cubit/channel_videos_cubit.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_videos_cubit/channel_videos_state.dart';

class MockGetChannelVideosUseCase extends Mock
    implements GetChannelVideosUseCase {}

PaginatedChannelVideosEntity createVideosPage({
  required List<ChannelVideoEntity> items,
  required int pageNumber,
  required bool hasNextPage,
  required int totalCount,
  required int totalPages,
}) {
  return PaginatedChannelVideosEntity(
    items: items,
    pageNumber: pageNumber,
    pageSize: 10,
    totalCount: totalCount,
    totalPages: totalPages,
    hasNextPage: hasNextPage,
  );
}

ChannelVideoEntity createVideo(String id) {
  return ChannelVideoEntity(
    id: id,
    title: 'Video $id',
    thumbnailUrl: 'https://example.com/$id.png',
    duration: 180,
    views: 1500,
    createdAt: DateTime.utc(2026, 1, 10),
    isLikedByUser: false,
    isInWatchLater: false,
  );
}

void main() {
  late MockGetChannelVideosUseCase mockUseCase;

  const channelId = 'channel-123';

  const failureMessage = 'Failed to load channel videos';
  const failure = ServerFailure(failureMessage);

  final firstVideo = createVideo('video-1');
  final secondVideo = createVideo('video-2');

  final firstPage = createVideosPage(
    items: [firstVideo],
    pageNumber: 1,
    hasNextPage: true,
    totalCount: 2,
    totalPages: 2,
  );

  final secondPage = createVideosPage(
    items: [secondVideo],
    pageNumber: 2,
    hasNextPage: false,
    totalCount: 2,
    totalPages: 2,
  );

  final mergedPage = secondPage.copyWith(items: [firstVideo, secondVideo]);

  final lastPage = createVideosPage(
    items: [firstVideo],
    pageNumber: 1,
    hasNextPage: false,
    totalCount: 1,
    totalPages: 1,
  );

  setUp(() {
    mockUseCase = MockGetChannelVideosUseCase();
  });

  group('ChannelVideosCubit', () {
    // --------------------------------------------------
    // fetchChannelVideos
    // --------------------------------------------------

    blocTest<ChannelVideosCubit, ChannelVideosState>(
      'should emit Loading then Loaded when fetching videos succeeds',
      build: () {
        when(
          () => mockUseCase(channelId, pageNumber: 1, pageSize: 10),
        ).thenAnswer(
          (_) async => Right<Failure, PaginatedChannelVideosEntity>(firstPage),
        );

        return ChannelVideosCubit(getChannelVideosUseCase: mockUseCase);
      },
      act: (cubit) => cubit.fetchChannelVideos(channelId),
      expect: () => [
        const ChannelVideosLoadingState(),
        ChannelVideosLoadedState(videos: firstPage),
      ],
      verify: (_) {
        verify(
          () => mockUseCase(channelId, pageNumber: 1, pageSize: 10),
        ).called(1);
      },
    );

    blocTest<ChannelVideosCubit, ChannelVideosState>(
      'should emit Loading then Error when fetching videos fails',
      build: () {
        when(
          () => mockUseCase(channelId, pageNumber: 1, pageSize: 10),
        ).thenAnswer(
          (_) async => Left<Failure, PaginatedChannelVideosEntity>(failure),
        );

        return ChannelVideosCubit(getChannelVideosUseCase: mockUseCase);
      },
      act: (cubit) => cubit.fetchChannelVideos(channelId),
      expect: () => [
        const ChannelVideosLoadingState(),
        const ChannelVideosErrorState(message: failureMessage),
      ],
      verify: (_) {
        verify(
          () => mockUseCase(channelId, pageNumber: 1, pageSize: 10),
        ).called(1);
      },
    );

    // --------------------------------------------------
    // loadMoreVideos
    // --------------------------------------------------

    blocTest<ChannelVideosCubit, ChannelVideosState>(
      'should append new videos when loading more succeeds',
      build: () {
        when(
          () => mockUseCase(channelId, pageNumber: 2, pageSize: 10),
        ).thenAnswer(
          (_) async => Right<Failure, PaginatedChannelVideosEntity>(secondPage),
        );

        return ChannelVideosCubit(getChannelVideosUseCase: mockUseCase);
      },
      seed: () => ChannelVideosLoadedState(videos: firstPage),
      act: (cubit) => cubit.loadMoreVideos(channelId),
      expect: () => [
        ChannelVideosLoadedState(videos: firstPage, isLoadingMore: true),
        ChannelVideosLoadedState(videos: mergedPage, isLoadingMore: false),
      ],
      verify: (_) {
        verify(
          () => mockUseCase(channelId, pageNumber: 2, pageSize: 10),
        ).called(1);
      },
    );

    blocTest<ChannelVideosCubit, ChannelVideosState>(
      'should preserve previous videos when loading more fails',
      build: () {
        when(
          () => mockUseCase(channelId, pageNumber: 2, pageSize: 10),
        ).thenAnswer(
          (_) async => Left<Failure, PaginatedChannelVideosEntity>(failure),
        );

        return ChannelVideosCubit(getChannelVideosUseCase: mockUseCase);
      },
      seed: () => ChannelVideosLoadedState(videos: firstPage),
      act: (cubit) => cubit.loadMoreVideos(channelId),
      expect: () => [
        ChannelVideosLoadedState(videos: firstPage, isLoadingMore: true),
        ChannelVideosErrorState(message: failureMessage, videos: firstPage),
      ],
      verify: (_) {
        verify(
          () => mockUseCase(channelId, pageNumber: 2, pageSize: 10),
        ).called(1);
      },
    );

    // --------------------------------------------------
    // Pagination guards
    // --------------------------------------------------

    blocTest<ChannelVideosCubit, ChannelVideosState>(
      'should not request more videos when there is no next page',
      build: () => ChannelVideosCubit(getChannelVideosUseCase: mockUseCase),
      seed: () => ChannelVideosLoadedState(videos: lastPage),
      act: (cubit) => cubit.loadMoreVideos(channelId),
      expect: () => [],
      verify: (_) {
        verifyNever(() => mockUseCase(channelId, pageNumber: 2, pageSize: 10));
      },
    );

    blocTest<ChannelVideosCubit, ChannelVideosState>(
      'should ignore load more when another request is already running',
      build: () => ChannelVideosCubit(getChannelVideosUseCase: mockUseCase),
      seed: () =>
          ChannelVideosLoadedState(videos: firstPage, isLoadingMore: true),
      act: (cubit) => cubit.loadMoreVideos(channelId),
      expect: () => [],
      verify: (_) {
        verifyNever(() => mockUseCase(channelId, pageNumber: 2, pageSize: 10));
      },
    );
  });
}
