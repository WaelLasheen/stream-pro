import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/search/domain/entities/paginated_search_result_entity.dart';
import 'package:stream_pro/feature/search/domain/entities/search_video_entity.dart';
import 'package:stream_pro/feature/search/domain/use_cases/search_videos_use_case.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_cubit/search_cubit.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_cubit/search_state.dart';

class MockSearchVideosUseCase extends Mock implements SearchVideosUseCase {}

class FakeSearchVideosParams extends Fake implements SearchVideosParams {}

SearchVideoEntity createSearchVideo(String id) {
  return SearchVideoEntity(
    videoId: id,
    title: 'Video $id',
    thumbnailUrl: 'https://example.com/$id.jpg',
    durationSeconds: 120,
    views: 100,
    channelId: 'channel_1',
    channelName: 'Test Channel',
    channelProfileImageUrl: 'https://example.com/channel.jpg',
    updatedAt: DateTime(2026, 1, 1),
  );
}

PaginatedSearchResultEntity createSearchResult() {
  return PaginatedSearchResultEntity(
    items: [createSearchVideo('video_1')],
    pageNumber: 1,
    pageSize: 10,
    totalCount: 1,
    hasNextPage: false,
  );
}

void main() {
  late MockSearchVideosUseCase mockSearchVideosUseCase;
  late SearchCubit cubit;

  const serverFailure = ServerFailure('Server error', statusCode: 500);

  setUpAll(() {
    registerFallbackValue(FakeSearchVideosParams());
  });

  setUp(() {
    mockSearchVideosUseCase = MockSearchVideosUseCase();

    cubit = SearchCubit(searchVideosUseCase: mockSearchVideosUseCase);
  });

  group('search', () {
    blocTest<SearchCubit, SearchState>(
      'emits [SearchLoading, SearchLoaded] when search succeeds',
      build: () {
        final result = createSearchResult();

        when(
          () => mockSearchVideosUseCase(any()),
        ).thenAnswer((_) async => Right(result));

        return cubit;
      },
      act: (cubit) => cubit.search(query: '  Flutter  ', category: 'Education'),
      expect: () {
        final result = createSearchResult();

        return [const SearchLoading(), SearchLoaded(searchResult: result)];
      },
      verify: (_) {
        final params =
            verify(() => mockSearchVideosUseCase(captureAny())).captured.single
                as SearchVideosParams;

        expect(params.query, 'Flutter');
        expect(params.category, 'Education');
        expect(params.pageNumber, 1);
        expect(params.pageSize, 10);
      },
    );

    blocTest<SearchCubit, SearchState>(
      'emits [SearchLoading, SearchFailure] when search fails',
      build: () {
        when(
          () => mockSearchVideosUseCase(any()),
        ).thenAnswer((_) async => const Left(serverFailure));

        return cubit;
      },
      act: (cubit) => cubit.search(query: 'Flutter'),
      expect: () => [
        const SearchLoading(),
        SearchFailure(message: serverFailure.message),
      ],
      verify: (_) {
        verify(() => mockSearchVideosUseCase(any())).called(1);
      },
    );

    blocTest<SearchCubit, SearchState>(
      'emits SearchInitial without calling the use case when query is empty',
      build: () => cubit,
      seed: () => SearchLoaded(searchResult: createSearchResult()),
      act: (cubit) => cubit.search(query: '   '),
      expect: () => [const SearchInitial()],
      verify: (_) {
        verifyNever(() => mockSearchVideosUseCase(any()));
      },
    );
  });

  group('loadMore', () {
    final firstPage = PaginatedSearchResultEntity(
      items: [createSearchVideo('video_1')],
      pageNumber: 1,
      pageSize: 10,
      totalCount: 2,
      hasNextPage: true,
    );

    final secondPage = PaginatedSearchResultEntity(
      items: [createSearchVideo('video_2')],
      pageNumber: 2,
      pageSize: 10,
      totalCount: 2,
      hasNextPage: false,
    );

    final combinedResult = secondPage.copyWith(
      items: [...firstPage.items, ...secondPage.items],
    );

    blocTest<SearchCubit, SearchState>(
      'emits [SearchLoaded(isLoadingMore), SearchLoaded] when loading more succeeds',
      build: () {
        when(
          () => mockSearchVideosUseCase(any()),
        ).thenAnswer((_) async => Right(secondPage));

        return cubit;
      },
      seed: () => SearchLoaded(searchResult: firstPage),
      act: (cubit) =>
          cubit.loadMore(query: '  Flutter  ', category: 'Education'),
      expect: () => [
        SearchLoaded(isLoadingMore: true, searchResult: firstPage),
        SearchLoaded(searchResult: combinedResult),
      ],
      verify: (_) {
        final params =
            verify(() => mockSearchVideosUseCase(captureAny())).captured.single
                as SearchVideosParams;

        expect(params.query, 'Flutter');
        expect(params.category, 'Education');
        expect(params.pageNumber, 2);
        expect(params.pageSize, 10);
      },
    );

    blocTest<SearchCubit, SearchState>(
      'emits [SearchLoaded(isLoadingMore), SearchFailure] when loading more fails',
      build: () {
        when(
          () => mockSearchVideosUseCase(any()),
        ).thenAnswer((_) async => const Left(serverFailure));

        return cubit;
      },
      seed: () => SearchLoaded(searchResult: firstPage),
      act: (cubit) => cubit.loadMore(query: 'Flutter'),
      expect: () => [
        SearchLoaded(isLoadingMore: true, searchResult: firstPage),
        SearchFailure(message: serverFailure.message, searchResult: firstPage),
      ],
      verify: (_) {
        verify(() => mockSearchVideosUseCase(any())).called(1);
      },
    );

    blocTest<SearchCubit, SearchState>(
      'does not call the use case when there is no next page',
      build: () => cubit,
      seed: () => SearchLoaded(searchResult: secondPage),
      act: (cubit) => cubit.loadMore(query: 'Flutter'),
      expect: () => [],
      verify: (_) {
        verifyNever(() => mockSearchVideosUseCase(any()));
      },
    );

    blocTest<SearchCubit, SearchState>(
      'does not call the use case when there are no search results',
      build: () => cubit,
      act: (cubit) => cubit.loadMore(query: 'Flutter'),
      expect: () => [],
      verify: (_) {
        verifyNever(() => mockSearchVideosUseCase(any()));
      },
    );

    blocTest<SearchCubit, SearchState>(
      'does not call the use case when loading more is already in progress',
      build: () => cubit,
      seed: () => SearchLoaded(isLoadingMore: true, searchResult: firstPage),
      act: (cubit) => cubit.loadMore(query: 'Flutter'),
      expect: () => [],
      verify: (_) {
        verifyNever(() => mockSearchVideosUseCase(any()));
      },
    );
  });

  group('clearSearch', () {
    blocTest<SearchCubit, SearchState>(
      'emits SearchInitial when clearing the current search',
      build: () => cubit,
      seed: () => SearchLoaded(searchResult: createSearchResult()),
      act: (cubit) => cubit.clearSearch(),
      expect: () => [const SearchInitial()],
      verify: (_) {
        verifyNever(() => mockSearchVideosUseCase(any()));
      },
    );
  });
}
