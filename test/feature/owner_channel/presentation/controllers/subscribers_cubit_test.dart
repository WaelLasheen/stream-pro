import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/subscriber_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/paginated_subscribers_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/use_cases/get_subscribers_use_case.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/subscribers_cubit/subscribers_cubit.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/subscribers_cubit/subscribers_state.dart';

class MockGetSubscribersUseCase extends Mock implements GetSubscribersUseCase {}

SubscriberEntity createSubscriber(String id) {
  return SubscriberEntity(
    subscriptionId: 'subscription-$id',
    userChannelId: 'user-channel-$id',
    name: 'Subscriber $id',
    email: '$id@example.com',
    avatarUrl: 'https://example.com/$id.jpg',
    createdAt: DateTime(2025, 1, 1),
  );
}

PaginatedSubscribersEntity createPage({
  required List<SubscriberEntity> items,
  required int pageNumber,
  int pageSize = 10,
}) {
  return PaginatedSubscribersEntity(
    items: items,
    pageNumber: pageNumber,
    pageSize: pageSize,
  );
}

void main() {
  late MockGetSubscribersUseCase getSubscribersUseCase;

  setUp(() {
    getSubscribersUseCase = MockGetSubscribersUseCase();
  });

  SubscribersCubit buildCubit() {
    return SubscribersCubit(getSubscribersUseCase: getSubscribersUseCase);
  }

  final firstPageItems = List.generate(
    10,
    (index) => createSubscriber('page-1-$index'),
  );

  final secondPageItems = List.generate(
    4,
    (index) => createSubscriber('page-2-$index'),
  );

  final firstPageShortItems = List.generate(
    4,
    (index) => createSubscriber('short-$index'),
  );

  // Pagination fixtures
  final firstPage = createPage(items: firstPageItems, pageNumber: 1);

  final secondPage = createPage(items: secondPageItems, pageNumber: 2);

  final firstPageShort = createPage(items: firstPageShortItems, pageNumber: 1);

  final mergedPages = secondPage.copyWith(
    items: [...firstPage.items, ...secondPage.items],
  );

  group('fetchSubscribers', () {
    blocTest<SubscribersCubit, SubscribersState>(
      'emits Loading and Loaded when fetching succeeds',
      build: buildCubit,
      setUp: () {
        when(() => getSubscribersUseCase()).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscribersEntity>(firstPage),
        );
      },
      act: (cubit) => cubit.fetchSubscribers(),
      expect: () => [
        const SubscribersLoadingState(),
        SubscribersLoadedState(subscribers: firstPage),
      ],
      verify: (_) {
        verify(() => getSubscribersUseCase()).called(1);
      },
    );

    blocTest<SubscribersCubit, SubscribersState>(
      'emits Loading and Error when fetching fails',
      build: buildCubit,
      setUp: () {
        when(() => getSubscribersUseCase()).thenAnswer(
          (_) async => Left<Failure, PaginatedSubscribersEntity>(
            ServerFailure('Could not fetch subscribers', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.fetchSubscribers(),
      expect: () => [
        const SubscribersLoadingState(),
        const SubscribersErrorState(message: 'Could not fetch subscribers'),
      ],
      verify: (_) {
        verify(() => getSubscribersUseCase()).called(1);
      },
    );
  });

  group('loadMore', () {
    blocTest<SubscribersCubit, SubscribersState>(
      'appends the next page when loading more succeeds',
      build: buildCubit,
      setUp: () {
        when(() => getSubscribersUseCase()).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscribersEntity>(firstPage),
        );

        when(() => getSubscribersUseCase(pageNumber: 2)).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscribersEntity>(secondPage),
        );
      },
      act: (cubit) async {
        await cubit.fetchSubscribers();
        await cubit.loadMore();
      },
      expect: () => [
        const SubscribersLoadingState(),
        SubscribersLoadedState(subscribers: firstPage),
        SubscribersLoadedState(subscribers: firstPage, isLoadingMore: true),
        SubscribersLoadedState(subscribers: mergedPages),
      ],
      verify: (_) {
        verify(() => getSubscribersUseCase()).called(1);
        verify(() => getSubscribersUseCase(pageNumber: 2)).called(1);
      },
    );

    blocTest<SubscribersCubit, SubscribersState>(
      'emits Error and preserves existing subscribers when loading more fails',
      build: buildCubit,
      setUp: () {
        when(() => getSubscribersUseCase()).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscribersEntity>(firstPage),
        );

        when(() => getSubscribersUseCase(pageNumber: 2)).thenAnswer(
          (_) async => Left<Failure, PaginatedSubscribersEntity>(
            ServerFailure('Could not load more subscribers', statusCode: 500),
          ),
        );
      },
      act: (cubit) async {
        await cubit.fetchSubscribers();
        await cubit.loadMore();
      },
      expect: () => [
        const SubscribersLoadingState(),
        SubscribersLoadedState(subscribers: firstPage),
        SubscribersLoadedState(subscribers: firstPage, isLoadingMore: true),
        SubscribersErrorState(
          message: 'Could not load more subscribers',
          subscribers: firstPage,
        ),
      ],
      verify: (_) {
        verify(() => getSubscribersUseCase()).called(1);
        verify(() => getSubscribersUseCase(pageNumber: 2)).called(1);
      },
    );
  });

  group('loadMore guards', () {
    blocTest<SubscribersCubit, SubscribersState>(
      'does nothing when no subscribers are loaded',
      build: buildCubit,
      act: (cubit) => cubit.loadMore(),
      expect: () => [],
      verify: (_) {
        verifyNever(
          () => getSubscribersUseCase(
            pageNumber: any<int>(named: 'pageNumber'),
            pageSize: any<int>(named: 'pageSize'),
          ),
        );
      },
    );

    blocTest<SubscribersCubit, SubscribersState>(
      'does nothing when the first page indicates the end of pagination',
      build: buildCubit,
      setUp: () {
        when(() => getSubscribersUseCase()).thenAnswer(
          (_) async =>
              Right<Failure, PaginatedSubscribersEntity>(firstPageShort),
        );
      },
      act: (cubit) async {
        await cubit.fetchSubscribers();
        await cubit.loadMore();
      },
      expect: () => [
        const SubscribersLoadingState(),
        SubscribersLoadedState(subscribers: firstPageShort),
      ],
      verify: (_) {
        verify(() => getSubscribersUseCase()).called(1);
        verifyNever(() => getSubscribersUseCase(pageNumber: 2));
      },
    );

    blocTest<SubscribersCubit, SubscribersState>(
      'does nothing after the last page has been loaded',
      build: buildCubit,
      setUp: () {
        when(() => getSubscribersUseCase()).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscribersEntity>(firstPage),
        );

        when(() => getSubscribersUseCase(pageNumber: 2)).thenAnswer(
          (_) async => Right<Failure, PaginatedSubscribersEntity>(secondPage),
        );
      },
      act: (cubit) async {
        await cubit.fetchSubscribers();
        await cubit.loadMore();
        await cubit.loadMore();
      },
      expect: () => [
        const SubscribersLoadingState(),
        SubscribersLoadedState(subscribers: firstPage),
        SubscribersLoadedState(subscribers: firstPage, isLoadingMore: true),
        SubscribersLoadedState(subscribers: mergedPages),
      ],
      verify: (_) {
        verify(() => getSubscribersUseCase()).called(1);
        verify(() => getSubscribersUseCase(pageNumber: 2)).called(1);
        verifyNever(() => getSubscribersUseCase(pageNumber: 3));
      },
    );

    blocTest<SubscribersCubit, SubscribersState>(
      'does nothing when load more is already in progress',
      build: buildCubit,
      seed: () =>
          SubscribersLoadedState(subscribers: firstPage, isLoadingMore: true),
      act: (cubit) => cubit.loadMore(),
      expect: () => [],
      verify: (_) {
        verifyNever(
          () => getSubscribersUseCase(
            pageNumber: any<int>(named: 'pageNumber'),
            pageSize: any<int>(named: 'pageSize'),
          ),
        );
      },
    );
  });
}
