import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/owner_video_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/paginated_owner_videos_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/use_cases/get_owner_videos_use_case.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_videos_cubit/owner_videos_cubit.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_videos_cubit/owner_videos_state.dart';

class MockGetOwnerVideosUseCase extends Mock implements GetOwnerVideosUseCase {}

OwnerVideoEntity createVideo(String id) {
  return OwnerVideoEntity(
    id: id,
    title: 'Video $id',
    hlsUrl: 'https://example.com/$id.m3u8',
    thumbnailUrl: 'https://example.com/$id.jpg',
    channelId: 'channel-1',
    channelTitle: 'My Channel',
    channelImageUrl: 'https://example.com/channel.jpg',
    durationSeconds: 120,
    views: 100,
    isPublished: true,
    createdAt: DateTime(2025, 1, 1),
  );
}

PaginatedOwnerVideosEntity createPage({
  required List<OwnerVideoEntity> items,
  required int pageNumber,
  required int totalCount,
  required int totalPages,
  required bool hasNextPage,
}) {
  return PaginatedOwnerVideosEntity(
    items: items,
    pageNumber: pageNumber,
    pageSize: 2,
    totalCount: totalCount,
    totalPages: totalPages,
    hasNextPage: hasNextPage,
  );
}

void main() {
  late MockGetOwnerVideosUseCase getOwnerVideosUseCase;

  setUp(() {
    getOwnerVideosUseCase = MockGetOwnerVideosUseCase();
  });

  OwnerVideosCubit buildCubit() {
    return OwnerVideosCubit(getOwnerVideosUseCase: getOwnerVideosUseCase);
  }

  // Video fixtures
  final video1 = createVideo('video-1');
  final video2 = createVideo('video-2');
  final video3 = createVideo('video-3');
  final video4 = createVideo('video-4');

  final refreshedVideo1 = createVideo('refreshed-video-1');
  final refreshedVideo2 = createVideo('refreshed-video-2');

  // Pagination fixtures
  final firstPage = createPage(
    items: [video1, video2],
    pageNumber: 1,
    totalCount: 4,
    totalPages: 2,
    hasNextPage: true,
  );

  final secondPage = createPage(
    items: [video3, video4],
    pageNumber: 2,
    totalCount: 4,
    totalPages: 2,
    hasNextPage: false,
  );

  // Represents the state after loading both pages.
  final loadedPages = secondPage.copyWith(
    items: [...firstPage.items, ...secondPage.items],
  );

  final refreshedFirstPage = createPage(
    items: [refreshedVideo1, refreshedVideo2],
    pageNumber: 1,
    totalCount: 5,
    totalPages: 3,
    hasNextPage: true,
  );

  group('fetchOwnerVideos', () {
    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'emits Loading and Loaded when fetching succeeds',
      build: buildCubit,
      setUp: () {
        when(() => getOwnerVideosUseCase(pageNumber: 1)).thenAnswer(
          (_) async => Right<Failure, PaginatedOwnerVideosEntity>(firstPage),
        );
      },
      act: (cubit) => cubit.fetchOwnerVideos(),
      expect: () => [
        const OwnerVideosLoadingState(),
        OwnerVideosLoadedState(videos: firstPage),
      ],
      verify: (_) {
        verify(() => getOwnerVideosUseCase(pageNumber: 1)).called(1);
      },
    );

    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'emits Loading and Error when initial fetching fails',
      build: buildCubit,
      setUp: () {
        when(() => getOwnerVideosUseCase(pageNumber: 1)).thenAnswer(
          (_) async => Left<Failure, PaginatedOwnerVideosEntity>(
            ServerFailure('Could not fetch videos', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.fetchOwnerVideos(),
      expect: () => [
        const OwnerVideosLoadingState(),
        const OwnerVideosErrorState(
          message: 'Could not fetch videos',
          isRefreshError: false,
        ),
      ],
      verify: (_) {
        verify(() => getOwnerVideosUseCase(pageNumber: 1)).called(1);
      },
    );
  });

  group('loadMoreVideos', () {
    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'emits LoadingMore and Loaded with appended videos when loading more succeeds',
      build: buildCubit,
      seed: () => OwnerVideosLoadedState(videos: firstPage),
      setUp: () {
        when(() => getOwnerVideosUseCase(pageNumber: 2)).thenAnswer(
          (_) async => Right<Failure, PaginatedOwnerVideosEntity>(secondPage),
        );
      },
      act: (cubit) => cubit.loadMoreVideos(),
      expect: () => [
        OwnerVideosLoadedState(videos: firstPage, isLoadingMore: true),
        OwnerVideosLoadedState(videos: loadedPages),
      ],
      verify: (_) {
        verify(() => getOwnerVideosUseCase(pageNumber: 2)).called(1);
      },
    );

    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'emits Error and preserves existing videos when loading more fails',
      build: buildCubit,
      seed: () => OwnerVideosLoadedState(videos: firstPage),
      setUp: () {
        when(() => getOwnerVideosUseCase(pageNumber: 2)).thenAnswer(
          (_) async => Left<Failure, PaginatedOwnerVideosEntity>(
            ServerFailure('Could not load more videos', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.loadMoreVideos(),
      expect: () => [
        OwnerVideosLoadedState(videos: firstPage, isLoadingMore: true),
        OwnerVideosErrorState(
          message: 'Could not load more videos',
          videos: firstPage,
          isRefreshError: false,
        ),
      ],
      verify: (_) {
        verify(() => getOwnerVideosUseCase(pageNumber: 2)).called(1);
      },
    );
  });

  group('refreshOwnerVideos', () {
    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'emits Loading and Loaded with only the refreshed first page when refresh succeeds',
      build: buildCubit,
      seed: () => OwnerVideosLoadedState(videos: loadedPages),
      setUp: () {
        when(() => getOwnerVideosUseCase(pageNumber: 1)).thenAnswer(
          (_) async =>
              Right<Failure, PaginatedOwnerVideosEntity>(refreshedFirstPage),
        );
      },
      act: (cubit) => cubit.refreshOwnerVideos(),
      expect: () => [
        const OwnerVideosLoadingState(),
        OwnerVideosLoadedState(videos: refreshedFirstPage),
      ],
      verify: (_) {
        verify(() => getOwnerVideosUseCase(pageNumber: 1)).called(1);
      },
    );

    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'emits Refresh Error and preserves all previously loaded pages when refresh fails',
      build: buildCubit,
      seed: () => OwnerVideosLoadedState(videos: loadedPages),
      setUp: () {
        when(() => getOwnerVideosUseCase(pageNumber: 1)).thenAnswer(
          (_) async => Left<Failure, PaginatedOwnerVideosEntity>(
            ServerFailure('Could not refresh videos', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.refreshOwnerVideos(),
      expect: () => [
        const OwnerVideosLoadingState(),
        OwnerVideosErrorState(
          message: 'Could not refresh videos',
          videos: loadedPages,
          isRefreshError: true,
        ),
      ],
      verify: (_) {
        verify(() => getOwnerVideosUseCase(pageNumber: 1)).called(1);
      },
    );
  });

  group('loadMoreVideos guards', () {
    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'does nothing when there are no videos loaded',
      build: buildCubit,
      act: (cubit) => cubit.loadMoreVideos(),
      expect: () => [],
      verify: (_) {
        verifyNever(
          () =>
              getOwnerVideosUseCase(pageNumber: any<int>(named: 'pageNumber')),
        );
      },
    );

    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'does nothing when there is no next page',
      build: buildCubit,
      seed: () => OwnerVideosLoadedState(videos: secondPage),
      act: (cubit) => cubit.loadMoreVideos(),
      expect: () => [],
      verify: (_) {
        verifyNever(
          () =>
              getOwnerVideosUseCase(pageNumber: any<int>(named: 'pageNumber')),
        );
      },
    );

    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'does nothing when another load more operation is already running',
      build: buildCubit,
      seed: () =>
          OwnerVideosLoadedState(videos: firstPage, isLoadingMore: true),
      act: (cubit) => cubit.loadMoreVideos(),
      expect: () => [],
      verify: (_) {
        verifyNever(
          () =>
              getOwnerVideosUseCase(pageNumber: any<int>(named: 'pageNumber')),
        );
      },
    );
  });

  group('refreshOwnerVideos guards', () {
    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'does nothing when the Cubit is already in Loading state',
      build: buildCubit,
      seed: () => const OwnerVideosLoadingState(),
      act: (cubit) => cubit.refreshOwnerVideos(),
      expect: () => [],
      verify: (_) {
        verifyNever(
          () =>
              getOwnerVideosUseCase(pageNumber: any<int>(named: 'pageNumber')),
        );
      },
    );

    blocTest<OwnerVideosCubit, OwnerVideosState>(
      'does nothing while load more is in progress',
      build: buildCubit,
      seed: () =>
          OwnerVideosLoadedState(videos: firstPage, isLoadingMore: true),
      act: (cubit) => cubit.refreshOwnerVideos(),
      expect: () => [],
      verify: (_) {
        verifyNever(
          () =>
              getOwnerVideosUseCase(pageNumber: any<int>(named: 'pageNumber')),
        );
      },
    );
  });
}
