import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/subscriptions/domain/entities/paginated_subscriptions_entity.dart';
import 'package:stream_pro/feature/subscriptions/domain/entities/subscription_entity.dart';
import 'package:stream_pro/feature/subscriptions/domain/entities/subscription_channel_entity.dart';
import 'package:stream_pro/feature/subscriptions/domain/use_cases/get_subscriptions_use_case.dart';
import 'package:stream_pro/feature/subscriptions/presentation/controllers/subscriptions_cubit/subscriptions_cubit.dart';
import 'package:stream_pro/feature/subscriptions/presentation/controllers/subscriptions_cubit/subscriptions_state.dart';

class MockGetSubscriptionsUseCase extends Mock
    implements GetSubscriptionsUseCase {}

PaginatedSubscriptionsEntity createSubscriptionsEntity() {
  return PaginatedSubscriptionsEntity(
    subscriptions: [
      SubscriptionEntity(
        id: 'subscription-1',
        createdAt: DateTime.utc(2026, 12, 1, 10),
        channel: const SubscriptionChannelEntity(
          id: 'channel-1',
          title: 'Flutter Development',
          thumbnailUrl: 'https://example.com/channel.png',
          description: 'Flutter and programming',
          subscriberCount: 2500,
        ),
      ),
    ],
    hasMore: true,
    nextCursor: 'next-cursor',
  );
}

PaginatedSubscriptionsEntity createRefreshedSubscriptionsEntity() {
  return PaginatedSubscriptionsEntity(
    subscriptions: [
      SubscriptionEntity(
        id: 'subscription-2',
        createdAt: DateTime.utc(2026, 12, 2, 10),
        channel: const SubscriptionChannelEntity(
          id: 'channel-2',
          title: 'Dart Programming',
          thumbnailUrl: 'https://example.com/dart.png',
          description: 'Learn Dart',
          subscriberCount: 3500,
        ),
      ),
    ],
    hasMore: false,
    nextCursor: null,
  );
}

PaginatedSubscriptionsEntity createNextPageSubscriptionsEntity() {
  return PaginatedSubscriptionsEntity(
    subscriptions: [
      SubscriptionEntity(
        id: 'subscription-2',
        createdAt: DateTime.utc(2026, 12, 2, 10),
        channel: const SubscriptionChannelEntity(
          id: 'channel-2',
          title: 'Dart Programming',
          thumbnailUrl: 'https://example.com/dart.png',
          description: 'Learn Dart',
          subscriberCount: 3500,
        ),
      ),
    ],
    hasMore: false,
    nextCursor: null,
  );
}

PaginatedSubscriptionsEntity createCombinedSubscriptionsEntity() {
  return PaginatedSubscriptionsEntity(
    subscriptions: [
      ...createSubscriptionsEntity().subscriptions,
      ...createNextPageSubscriptionsEntity().subscriptions,
    ],
    hasMore: false,
    nextCursor: null,
  );
}

void main() {
  late MockGetSubscriptionsUseCase getSubscriptionsUseCase;
  late Completer<Either<Failure, PaginatedSubscriptionsEntity>> completer;

  setUp(() {
    getSubscriptionsUseCase = MockGetSubscriptionsUseCase();
  });

  SubscriptionsCubit createCubit() {
    return SubscriptionsCubit(getSubscriptionsUseCase: getSubscriptionsUseCase);
  }

  group('fetchUserSubscriptions', () {
    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should emit Loading then Loaded when fetch succeeds',
      build: () {
        final expectedSubscriptions = createSubscriptionsEntity();

        when(() => getSubscriptionsUseCase()).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            expectedSubscriptions,
          ),
        );

        return createCubit();
      },
      act: (cubit) => cubit.fetchUserSubscriptions(),
      expect: () => [
        const SubscriptionsLoadingState(),
        SubscriptionsLoadedState(subscriptions: createSubscriptionsEntity()),
      ],
      verify: (_) {
        verify(() => getSubscriptionsUseCase()).called(1);
      },
    );

    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should emit Loading then Error when fetch fails',
      build: () {
        when(() => getSubscriptionsUseCase()).thenAnswer(
          (_) async => const Left<Failure, PaginatedSubscriptionsEntity>(
            ServerFailure('Fetch subscriptions failed', statusCode: 500),
          ),
        );

        return createCubit();
      },
      act: (cubit) => cubit.fetchUserSubscriptions(),
      expect: () => [
        const SubscriptionsLoadingState(),
        const SubscriptionsErrorState(message: 'Fetch subscriptions failed'),
      ],
      verify: (_) {
        verify(() => getSubscriptionsUseCase()).called(1);
      },
    );
  });

  group("refreshUserSubscriptions", () {
    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should emit Loaded with refreshed data without loading state',
      build: () {
        final refreshedSubscriptions = createRefreshedSubscriptionsEntity();

        when(() => getSubscriptionsUseCase()).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            refreshedSubscriptions,
          ),
        );

        return createCubit();
      },
      seed: () =>
          SubscriptionsLoadedState(subscriptions: createSubscriptionsEntity()),
      act: (cubit) => cubit.fetchUserSubscriptions(showLoading: false),
      expect: () => [
        SubscriptionsLoadedState(
          subscriptions: createRefreshedSubscriptionsEntity(),
        ),
      ],
      verify: (_) {
        verify(() => getSubscriptionsUseCase()).called(1);
      },
    );

    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should preserve previous subscriptions when refresh fails',
      build: () {
        when(() => getSubscriptionsUseCase()).thenAnswer(
          (_) async => const Left<Failure, PaginatedSubscriptionsEntity>(
            ServerFailure('Refresh failed', statusCode: 500),
          ),
        );

        return createCubit();
      },
      seed: () =>
          SubscriptionsLoadedState(subscriptions: createSubscriptionsEntity()),
      act: (cubit) => cubit.fetchUserSubscriptions(showLoading: false),
      expect: () => [
        SubscriptionsErrorState(
          message: 'Refresh failed',
          subscriptions: createSubscriptionsEntity(),
          isLoadMoreError: false,
        ),
      ],
      verify: (_) {
        verify(() => getSubscriptionsUseCase()).called(1);
      },
    );
  });

  group("loadMoreUserSubscriptions", () {
    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should append new subscriptions and update pagination when load more succeeds',
      build: () {
        when(() => getSubscriptionsUseCase(cursor: 'next-cursor')).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
            createNextPageSubscriptionsEntity(),
          ),
        );

        return createCubit();
      },
      seed: () =>
          SubscriptionsLoadedState(subscriptions: createSubscriptionsEntity()),
      act: (cubit) => cubit.loadMore(),
      expect: () => [
        SubscriptionsLoadedState(
          subscriptions: createSubscriptionsEntity(),
          isLoadingMore: true,
        ),
        SubscriptionsLoadedState(
          subscriptions: createCombinedSubscriptionsEntity(),
        ),
      ],
      verify: (_) {
        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);

        verifyNever(() => getSubscriptionsUseCase());
      },
    );

    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should preserve previous subscriptions and emit load more error when request fails',
      build: () {
        when(() => getSubscriptionsUseCase(cursor: 'next-cursor')).thenAnswer(
          (_) async => const Left<Failure, PaginatedSubscriptionsEntity>(
            ServerFailure('Load more failed', statusCode: 500),
          ),
        );

        return createCubit();
      },
      seed: () =>
          SubscriptionsLoadedState(subscriptions: createSubscriptionsEntity()),
      act: (cubit) => cubit.loadMore(),
      expect: () => [
        SubscriptionsLoadedState(
          subscriptions: createSubscriptionsEntity(),
          isLoadingMore: true,
        ),
        SubscriptionsErrorState(
          message: 'Load more failed',
          subscriptions: createSubscriptionsEntity(),
          isLoadMoreError: true,
        ),
      ],
      verify: (_) {
        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);

        verifyNever(() => getSubscriptionsUseCase());
      },
    );
  });

  group("Pagination Guards.", () {
    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should ignore load more when subscriptions are not loaded',
      build: createCubit,
      act: (cubit) => cubit.loadMore(),
      expect: () => [],
      verify: (_) {
        verifyNever(() => getSubscriptionsUseCase());
      },
    );
    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should ignore load more when hasMore is false',
      build: createCubit,
      seed: () => SubscriptionsLoadedState(
        subscriptions: PaginatedSubscriptionsEntity(
          subscriptions: createSubscriptionsEntity().subscriptions,
          hasMore: false,
          nextCursor: 'next-cursor',
        ),
      ),
      act: (cubit) => cubit.loadMore(),
      expect: () => [],
      verify: (_) {
        verifyNever(() => getSubscriptionsUseCase(cursor: 'next-cursor'));
      },
    );
    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should ignore load more when nextCursor is null',
      build: createCubit,
      seed: () => SubscriptionsLoadedState(
        subscriptions: PaginatedSubscriptionsEntity(
          subscriptions: createSubscriptionsEntity().subscriptions,
          hasMore: true,
          nextCursor: null,
        ),
      ),
      act: (cubit) => cubit.loadMore(),
      expect: () => [],
      verify: (_) {
        verifyNever(() => getSubscriptionsUseCase());
      },
    );
  });

  group("Concurrent Requests", () {
    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should ignore concurrent load more requests',
      build: () {
        completer = Completer<Either<Failure, PaginatedSubscriptionsEntity>>();

        when(
          () => getSubscriptionsUseCase(cursor: 'next-cursor'),
        ).thenAnswer((_) => completer.future);

        return createCubit();
      },
      seed: () =>
          SubscriptionsLoadedState(subscriptions: createSubscriptionsEntity()),
      act: (cubit) async {
        final firstRequest = cubit.loadMore();

        // Second request should be ignored.
        await cubit.loadMore();

        completer.complete(
          Right<Failure, PaginatedSubscriptionsEntity>(
            createNextPageSubscriptionsEntity(),
          ),
        );

        await firstRequest;
      },
      expect: () => [
        SubscriptionsLoadedState(
          subscriptions: createSubscriptionsEntity(),
          isLoadingMore: true,
        ),
        SubscriptionsLoadedState(
          subscriptions: createCombinedSubscriptionsEntity(),
        ),
      ],
      verify: (_) {
        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);
      },
    );

    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should ignore concurrent refresh requests',
      build: () {
        completer = Completer<Either<Failure, PaginatedSubscriptionsEntity>>();

        when(
          () => getSubscriptionsUseCase(),
        ).thenAnswer((_) => completer.future);

        return createCubit();
      },
      seed: () =>
          SubscriptionsLoadedState(subscriptions: createSubscriptionsEntity()),
      act: (cubit) async {
        final firstRequest = cubit.fetchUserSubscriptions(showLoading: false);

        // Second refresh should be ignored.
        await cubit.fetchUserSubscriptions(showLoading: false);

        completer.complete(
          Right<Failure, PaginatedSubscriptionsEntity>(
            createRefreshedSubscriptionsEntity(),
          ),
        );

        await firstRequest;
      },
      expect: () => [
        SubscriptionsLoadedState(
          subscriptions: createRefreshedSubscriptionsEntity(),
        ),
      ],
      verify: (_) {
        verify(() => getSubscriptionsUseCase()).called(1);
      },
    );

    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should ignore refresh while load more is processing',
      build: () {
        completer = Completer<Either<Failure, PaginatedSubscriptionsEntity>>();

        when(
          () => getSubscriptionsUseCase(cursor: 'next-cursor'),
        ).thenAnswer((_) => completer.future);

        return createCubit();
      },
      seed: () =>
          SubscriptionsLoadedState(subscriptions: createSubscriptionsEntity()),
      act: (cubit) async {
        final loadMoreRequest = cubit.loadMore();

        // Refresh should be ignored while load more is processing.
        await cubit.fetchUserSubscriptions(showLoading: false);

        completer.complete(
          Right<Failure, PaginatedSubscriptionsEntity>(
            createNextPageSubscriptionsEntity(),
          ),
        );

        await loadMoreRequest;
      },
      expect: () => [
        SubscriptionsLoadedState(
          subscriptions: createSubscriptionsEntity(),
          isLoadingMore: true,
        ),
        SubscriptionsLoadedState(
          subscriptions: createCombinedSubscriptionsEntity(),
        ),
      ],
      verify: (_) {
        verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);
        verifyNever(() => getSubscriptionsUseCase());
      },
    );

    blocTest<SubscriptionsCubit, SubscriptionsState>(
      'should ignore load more while refresh is processing',
      build: () {
        completer = Completer<Either<Failure, PaginatedSubscriptionsEntity>>();

        when(
          () => getSubscriptionsUseCase(),
        ).thenAnswer((_) => completer.future);

        return createCubit();
      },
      seed: () =>
          SubscriptionsLoadedState(subscriptions: createSubscriptionsEntity()),
      act: (cubit) async {
        final refreshRequest = cubit.fetchUserSubscriptions(showLoading: false);

        // Load more should be ignored while refresh is processing.
        await cubit.loadMore();

        completer.complete(
          Right<Failure, PaginatedSubscriptionsEntity>(
            createRefreshedSubscriptionsEntity(),
          ),
        );

        await refreshRequest;
      },
      expect: () => [
        SubscriptionsLoadedState(
          subscriptions: createRefreshedSubscriptionsEntity(),
        ),
      ],
      verify: (_) {
        verify(() => getSubscriptionsUseCase()).called(1);
        verifyNever(() => getSubscriptionsUseCase(cursor: 'next-cursor'));
      },
    );
  });

  group("Closed Cubit", () {
    test('should not emit after cubit is closed during fetch', () async {
      // Arrange
      final completer =
          Completer<Either<Failure, PaginatedSubscriptionsEntity>>();

      when(() => getSubscriptionsUseCase()).thenAnswer((_) => completer.future);

      final cubit = createCubit();

      // Act
      final request = cubit.fetchUserSubscriptions();

      await cubit.close();

      completer.complete(
        const Left<Failure, PaginatedSubscriptionsEntity>(
          ServerFailure('Fetch failed', statusCode: 500),
        ),
      );

      // Assert
      await expectLater(request, completes);
      verify(() => getSubscriptionsUseCase()).called(1);
    });

    test('should not emit after cubit is closed during load more', () async {
      // Arrange
      final completer =
          Completer<Either<Failure, PaginatedSubscriptionsEntity>>();

      when(() => getSubscriptionsUseCase()).thenAnswer(
        (_) async => Right<Failure, PaginatedSubscriptionsEntity>(
          createSubscriptionsEntity(),
        ),
      );

      when(
        () => getSubscriptionsUseCase(cursor: 'next-cursor'),
      ).thenAnswer((_) => completer.future);

      final cubit = createCubit();

      await cubit.fetchUserSubscriptions();

      // Act
      final request = cubit.loadMore();

      await cubit.close();

      completer.complete(
        const Left<Failure, PaginatedSubscriptionsEntity>(
          ServerFailure('Load more failed', statusCode: 500),
        ),
      );

      // Assert
      await expectLater(request, completes);

      verify(() => getSubscriptionsUseCase()).called(1);
      verify(() => getSubscriptionsUseCase(cursor: 'next-cursor')).called(1);
    });
  });
}
