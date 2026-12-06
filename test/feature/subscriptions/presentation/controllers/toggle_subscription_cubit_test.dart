import 'dart:async';
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/subscriptions/domain/use_cases/subscribe_to_channel_use_case.dart';
import 'package:stream_pro/feature/subscriptions/domain/use_cases/unsubscribe_to_channel_use_case.dart';
import 'package:stream_pro/feature/subscriptions/presentation/controllers/toggle_subscription_cubit/toggle_subscription_cubit.dart';
import 'package:stream_pro/feature/subscriptions/presentation/controllers/toggle_subscription_cubit/toggle_subscription_state.dart';

class MockSubscribeToChannelUseCase extends Mock
    implements SubscribeToChannelUseCase {}

class MockUnsubscribeToChannelUseCase extends Mock
    implements UnsubscribeToChannelUseCase {}

void main() {
  late MockSubscribeToChannelUseCase subscribeToChannelUseCase;
  late MockUnsubscribeToChannelUseCase unsubscribeToChannelUseCase;

  late Completer<Either<Failure, void>> completer;

  const channelId = 'channel-1';

  setUp(() {
    subscribeToChannelUseCase = MockSubscribeToChannelUseCase();
    unsubscribeToChannelUseCase = MockUnsubscribeToChannelUseCase();
  });

  ToggleSubscriptionCubit createCubit() {
    return ToggleSubscriptionCubit(
      subscribeToChannelUseCase: subscribeToChannelUseCase,
      unsubscribeFromChannelUseCase: unsubscribeToChannelUseCase,
    );
  }

  group('init', () {
    blocTest<ToggleSubscriptionCubit, ToggleSubscriptionState>(
      'should emit initial state with provided subscription value',
      build: createCubit,
      act: (cubit) => cubit.init(true),
      expect: () => [const ToggleSubscriptionInitialState(true)],
    );
  });

  group('toggleSubscription - Subscribe', () {
    blocTest<ToggleSubscriptionCubit, ToggleSubscriptionState>(
      'should emit optimistic subscribed state when subscribe succeeds',
      build: () {
        when(
          () => subscribeToChannelUseCase(channelId),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return createCubit();
      },
      act: (cubit) => cubit.toggleSubscription(channelId, false),
      expect: () => [const ToggleSubscriptionInitialState(true)],
      verify: (_) {
        verify(() => subscribeToChannelUseCase(channelId)).called(1);

        verifyNever(() => unsubscribeToChannelUseCase(channelId));
      },
    );

    blocTest<ToggleSubscriptionCubit, ToggleSubscriptionState>(
      'should restore previous state when subscribe fails',
      build: () {
        when(() => subscribeToChannelUseCase(channelId)).thenAnswer(
          (_) async => const Left<Failure, void>(
            ServerFailure('Subscribe failed', statusCode: 500),
          ),
        );

        return createCubit();
      },
      act: (cubit) => cubit.toggleSubscription(channelId, false),
      expect: () => [
        const ToggleSubscriptionInitialState(true),
        const ToggleSubscriptionErrorState(
          isSubscribed: false,
          message: 'Subscribe failed',
        ),
      ],
      verify: (_) {
        verify(() => subscribeToChannelUseCase(channelId)).called(1);
      },
    );
  });

  group('toggleSubscription - Unsubscribe', () {
    blocTest<ToggleSubscriptionCubit, ToggleSubscriptionState>(
      'should emit optimistic unsubscribed state when unsubscribe succeeds',
      build: () {
        when(
          () => unsubscribeToChannelUseCase(channelId),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        final cubit = createCubit();
        cubit.init(true);

        return cubit;
      },
      act: (cubit) => cubit.toggleSubscription(channelId, true),
      expect: () => [const ToggleSubscriptionInitialState(false)],
      verify: (_) {
        verify(() => unsubscribeToChannelUseCase(channelId)).called(1);

        verifyNever(() => subscribeToChannelUseCase(channelId));
      },
    );

    blocTest<ToggleSubscriptionCubit, ToggleSubscriptionState>(
      'should restore previous state when unsubscribe fails',
      build: () {
        when(() => unsubscribeToChannelUseCase(channelId)).thenAnswer(
          (_) async => const Left<Failure, void>(
            ServerFailure('Unsubscribe failed', statusCode: 500),
          ),
        );

        final cubit = createCubit();
        cubit.init(true);

        return cubit;
      },
      act: (cubit) => cubit.toggleSubscription(channelId, true),
      expect: () => [
        const ToggleSubscriptionInitialState(false),
        const ToggleSubscriptionErrorState(
          isSubscribed: true,
          message: 'Unsubscribe failed',
        ),
      ],
      verify: (_) {
        verify(() => unsubscribeToChannelUseCase(channelId)).called(1);
      },
    );
  });

  group('toggleSubscription - Guard', () {
    blocTest<ToggleSubscriptionCubit, ToggleSubscriptionState>(
      'should ignore concurrent toggle and allow another toggle after completion',
      build: () {
        completer = Completer<Either<Failure, void>>();

        when(
          () => subscribeToChannelUseCase(channelId),
        ).thenAnswer((_) => completer.future);

        when(
          () => unsubscribeToChannelUseCase(channelId),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return createCubit();
      },
      act: (cubit) async {
        // First request: Subscribe.
        final firstRequest = cubit.toggleSubscription(channelId, false);

        // Second request while the first is still processing.
        // It should be ignored.
        await cubit.toggleSubscription(channelId, true);

        // Complete the first request.
        completer.complete(const Right<Failure, void>(null));

        await firstRequest;

        // The guard should now be released.
        // This request should perform Unsubscribe.
        await cubit.toggleSubscription(channelId, true);
      },
      expect: () => [
        const ToggleSubscriptionInitialState(true),
        const ToggleSubscriptionInitialState(false),
      ],
      verify: (_) {
        verify(() => subscribeToChannelUseCase(channelId)).called(1);

        verify(() => unsubscribeToChannelUseCase(channelId)).called(1);
      },
    );
  });

  test(
    'should not emit failure after cubit is closed during request',
    () async {
      // Arrange
      completer = Completer<Either<Failure, void>>();

      when(
        () => subscribeToChannelUseCase(channelId),
      ).thenAnswer((_) => completer.future);

      final cubit = createCubit();

      // Act
      final request = cubit.toggleSubscription(channelId, false);

      await cubit.close();

      completer.complete(
        const Left<Failure, void>(
          ServerFailure('Subscribe failed', statusCode: 500),
        ),
      );

      // Assert
      await expectLater(request, completes);

      verify(() => subscribeToChannelUseCase(channelId)).called(1);
    },
  );
}
