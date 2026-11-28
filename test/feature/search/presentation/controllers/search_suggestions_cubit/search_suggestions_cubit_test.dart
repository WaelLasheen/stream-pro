import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/search/domain/entities/search_suggestion_entity.dart';
import 'package:stream_pro/feature/search/domain/use_cases/get_search_suggestions_use_case.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_suggestions_cubit/search_suggestions_cubit.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_suggestions_cubit/search_suggestions_state.dart';

class MockGetSearchSuggestionsUseCase extends Mock
    implements GetSearchSuggestionsUseCase {}

SearchSuggestionEntity createSuggestion(String id) {
  return SearchSuggestionEntity(
    id: id,
    title: 'Video $id',
    thumbnailUrl: 'https://example.com/$id.jpg',
  );
}

void main() {
  late MockGetSearchSuggestionsUseCase mockGetSearchSuggestionsUseCase;
  late SearchSuggestionsCubit cubit;

  const serverFailure = ServerFailure('Server error', statusCode: 500);

  final suggestions = [
    createSuggestion('video_1'),
    createSuggestion('video_2'),
  ];

  late Completer<Either<Failure, List<SearchSuggestionEntity>>> oldRequest;
  late Completer<Either<Failure, List<SearchSuggestionEntity>>> latestRequest;

  late Completer<void> oldRequestStarted;
  late Completer<void> latestRequestStarted;

  final oldSuggestions = [createSuggestion('old_video')];
  final latestSuggestions = [createSuggestion('latest_video')];

  setUp(() {
    mockGetSearchSuggestionsUseCase = MockGetSearchSuggestionsUseCase();

    cubit = SearchSuggestionsCubit(
      getSearchSuggestionsUseCase: mockGetSearchSuggestionsUseCase,
    );
  });

  group('onQueryChanged', () {
    blocTest<SearchSuggestionsCubit, SearchSuggestionsState>(
      'emits SearchSuggestionsInitial when query is shorter than minimum length',
      build: () => cubit,
      seed: () =>
          SearchSuggestionsLoaded(query: 'flutter', suggestions: suggestions),
      act: (cubit) => cubit.onQueryChanged(' f '),
      expect: () => [const SearchSuggestionsInitial()],
      verify: (_) {
        verifyNever(() => mockGetSearchSuggestionsUseCase(any()));
      },
    );

    blocTest<SearchSuggestionsCubit, SearchSuggestionsState>(
      'emits [SearchSuggestionsLoading, SearchSuggestionsLoaded] when fetching suggestions succeeds',
      build: () {
        when(
          () => mockGetSearchSuggestionsUseCase('fl'),
        ).thenAnswer((_) async => Right(suggestions));

        return cubit;
      },
      act: (cubit) => cubit.onQueryChanged('fl'),
      wait: const Duration(milliseconds: 350),
      expect: () => [
        const SearchSuggestionsLoading(),
        SearchSuggestionsLoaded(query: 'fl', suggestions: suggestions),
      ],
      verify: (_) {
        verify(() => mockGetSearchSuggestionsUseCase('fl')).called(1);
      },
    );
    blocTest<SearchSuggestionsCubit, SearchSuggestionsState>(
      'emits [SearchSuggestionsLoading, SearchSuggestionsError] when fetching suggestions fails',
      build: () {
        when(
          () => mockGetSearchSuggestionsUseCase('fl'),
        ).thenAnswer((_) async => const Left(serverFailure));

        return cubit;
      },
      act: (cubit) => cubit.onQueryChanged('fl'),
      wait: const Duration(milliseconds: 350),
      expect: () => [
        const SearchSuggestionsLoading(),
        SearchSuggestionsError(serverFailure.message),
      ],
      verify: (_) {
        verify(() => mockGetSearchSuggestionsUseCase('fl')).called(1);
      },
    );

    blocTest<SearchSuggestionsCubit, SearchSuggestionsState>(
      'cancels the previous timer and fetches only the latest query',
      build: () {
        when(
          () => mockGetSearchSuggestionsUseCase('fl'),
        ).thenAnswer((_) async => Right([createSuggestion('old_video')]));

        when(
          () => mockGetSearchSuggestionsUseCase('flutter'),
        ).thenAnswer((_) async => Right(suggestions));

        return cubit;
      },
      act: (cubit) async {
        cubit.onQueryChanged('fl');

        await Future.delayed(const Duration(milliseconds: 150));

        cubit.onQueryChanged('flutter');
      },
      wait: const Duration(milliseconds: 400),
      expect: () => [
        const SearchSuggestionsLoading(),
        SearchSuggestionsLoaded(query: 'flutter', suggestions: suggestions),
      ],
      verify: (_) {
        verify(() => mockGetSearchSuggestionsUseCase('flutter')).called(1);

        verifyNever(() => mockGetSearchSuggestionsUseCase('fl'));
      },
    );

    blocTest<SearchSuggestionsCubit, SearchSuggestionsState>(
      'ignores the previous response when a newer query has already completed',
      setUp: (() {
        oldRequest = Completer();
        latestRequest = Completer();

        oldRequestStarted = Completer<void>();
        latestRequestStarted = Completer<void>();
      }),
      build: () {
        when(() => mockGetSearchSuggestionsUseCase('fl')).thenAnswer((_) {
          oldRequestStarted.complete();
          return oldRequest.future;
        });

        when(() => mockGetSearchSuggestionsUseCase('flutter')).thenAnswer((_) {
          latestRequestStarted.complete();
          return latestRequest.future;
        });

        return cubit;
      },
      act: (cubit) async {
        cubit.onQueryChanged('fl');

        await oldRequestStarted.future.timeout(const Duration(seconds: 2));

        cubit.onQueryChanged('flutter');

        await latestRequestStarted.future.timeout(const Duration(seconds: 2));

        final latestState = cubit.stream.firstWhere(
          (state) =>
              state is SearchSuggestionsLoaded && state.query == 'flutter',
        );

        latestRequest.complete(Right(latestSuggestions));
        await latestState;

        oldRequest.complete(Right(oldSuggestions));
      },
      wait: const Duration(milliseconds: 20),
      expect: () => [
        const SearchSuggestionsLoading(),
        SearchSuggestionsLoaded(
          query: 'flutter',
          suggestions: latestSuggestions,
        ),
      ],
      verify: (_) {
        verify(() => mockGetSearchSuggestionsUseCase('fl')).called(1);

        verify(() => mockGetSearchSuggestionsUseCase('flutter')).called(1);
      },
    );

    blocTest<SearchSuggestionsCubit, SearchSuggestionsState>(
      'should emit loaded without loading when current state is already loaded',
      build: () {
        when(
          () => mockGetSearchSuggestionsUseCase('flutter'),
        ).thenAnswer((_) async => Right(latestSuggestions));

        return cubit;
      },
      seed: () =>
          SearchSuggestionsLoaded(query: 'fl', suggestions: suggestions),
      act: (cubit) => cubit.onQueryChanged('flutter'),
      wait: const Duration(milliseconds: 350),
      expect: () => [
        SearchSuggestionsLoaded(
          query: 'flutter',
          suggestions: latestSuggestions,
        ),
      ],
      verify: (_) {
        verify(() => mockGetSearchSuggestionsUseCase('flutter')).called(1);
      },
    );
  });

  group('retry', () {
    blocTest<SearchSuggestionsCubit, SearchSuggestionsState>(
      'should retry successfully after the first request fails',
      build: () {
        var callCount = 0;

        when(() => mockGetSearchSuggestionsUseCase('flutter')).thenAnswer((
          _,
        ) async {
          callCount++;

          if (callCount == 1) {
            return Left(serverFailure);
          }

          return Right(suggestions);
        });

        return cubit;
      },
      act: (cubit) async {
        cubit.onQueryChanged('flutter');

        // Wait until the first request fails.
        await cubit.stream
            .firstWhere((state) => state is SearchSuggestionsError)
            .timeout(const Duration(seconds: 2));

        // Retry after the failure.
        await cubit.retry();
      },
      expect: () => [
        const SearchSuggestionsLoading(),
        SearchSuggestionsError(serverFailure.message),
        const SearchSuggestionsLoading(),
        SearchSuggestionsLoaded(query: 'flutter', suggestions: suggestions),
      ],
      verify: (_) {
        verify(() => mockGetSearchSuggestionsUseCase('flutter')).called(2);
      },
    );
  });

  blocTest<SearchSuggestionsCubit, SearchSuggestionsState>(
    'should not retry when the latest query is shorter than minimum length',
    build: () => cubit,
    seed: () => SearchSuggestionsLoaded(query: 'fl', suggestions: suggestions),
    act: (cubit) async {
      cubit.onQueryChanged('f');
      await cubit.retry();
    },
    expect: () => [const SearchSuggestionsInitial()],
    verify: (_) {
      verifyNever(() => mockGetSearchSuggestionsUseCase('f'));
    },
  );

  group('close', () {
    test('should cancel pending debounce timer when cubit is closed', () async {
      cubit.onQueryChanged('flutter');

      await cubit.close();

      // Wait longer than the 300ms debounce duration.
      await Future<void>.delayed(const Duration(milliseconds: 350));

      verifyNever(() => mockGetSearchSuggestionsUseCase('flutter'));
    });

    test(
      'should not emit a state when request completes after cubit is closed',
      () async {
        final request =
            Completer<Either<Failure, List<SearchSuggestionEntity>>>();

        final requestStarted = Completer<void>();

        when(() => mockGetSearchSuggestionsUseCase('flutter')).thenAnswer((_) {
          requestStarted.complete();
          return request.future;
        });

        final emittedStates = <SearchSuggestionsState>[];
        final subscription = cubit.stream.listen(emittedStates.add);

        cubit.onQueryChanged('flutter');

        // Wait until the request actually starts.
        await requestStarted.future.timeout(const Duration(seconds: 2));

        // Close the cubit while the request is still pending.
        await cubit.close();

        // Complete the request after closing the cubit.
        request.complete(Right(suggestions));

        await Future<void>.delayed(Duration.zero);

        expect(emittedStates, [const SearchSuggestionsLoading()]);

        verify(() => mockGetSearchSuggestionsUseCase('flutter')).called(1);

        await subscription.cancel();
      },
    );
  });
}
