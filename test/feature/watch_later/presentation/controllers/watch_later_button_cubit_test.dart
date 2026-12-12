import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/is_in_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/add_to_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/toggle_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_state.dart';

class MockIsInWatchLaterUseCase extends Mock implements IsInWatchLaterUseCase {}

class MockAddToWatchLaterUseCase extends Mock
    implements AddToWatchLaterUseCase {}

class MockToggleWatchLaterUseCase extends Mock
    implements ToggleWatchLaterUseCase {}

class MockFailure extends Mock implements Failure {}

void main() {
  late MockIsInWatchLaterUseCase isInWatchLaterUseCase;
  late MockAddToWatchLaterUseCase addToWatchLaterUseCase;
  late MockToggleWatchLaterUseCase toggleWatchLaterUseCase;
  late MockFailure failure;

  const videoA = 'video-A';
  const videoB = 'video-B';

  const failureMessage = 'Something went wrong';

  setUp(() {
    isInWatchLaterUseCase = MockIsInWatchLaterUseCase();
    addToWatchLaterUseCase = MockAddToWatchLaterUseCase();
    toggleWatchLaterUseCase = MockToggleWatchLaterUseCase();

    failure = MockFailure();

    when(() => failure.message).thenReturn(failureMessage);
  });

  WatchLaterButtonCubit buildCubit() {
    return WatchLaterButtonCubit(
      isInWatchLaterUseCase: isInWatchLaterUseCase,
      addToWatchLaterUseCase: addToWatchLaterUseCase,
      toggleWatchLaterUseCase: toggleWatchLaterUseCase,
    );
  }

  group('Load Status', () {
    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should emit Loading then Loaded with true when video is in watch later',
      build: () {
        when(
          () => isInWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => const Right<Failure, bool>(true));

        return buildCubit();
      },
      act: (cubit) => cubit.loadStatus(videoA),
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isLoadingStatus: true),
        const WatchLaterButtonLoaded(
          videoId: videoA,
          isInWatchLater: true,
          actionChangedStatus: null,
        ),
      ],
      verify: (_) {
        verify(() => isInWatchLaterUseCase(videoId: videoA)).called(1);
      },
    );

    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should emit Loading then Loaded with false when video is not in watch later',
      build: () {
        when(
          () => isInWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => const Right<Failure, bool>(false));

        return buildCubit();
      },
      act: (cubit) => cubit.loadStatus(videoA),
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isLoadingStatus: true),
        const WatchLaterButtonLoaded(
          videoId: videoA,
          isInWatchLater: false,
          actionChangedStatus: null,
        ),
      ],
      verify: (_) {
        verify(() => isInWatchLaterUseCase(videoId: videoA)).called(1);
      },
    );

    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should emit Error when status lookup fails',
      build: () {
        when(
          () => isInWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => Left<Failure, bool>(failure));

        return buildCubit();
      },
      act: (cubit) => cubit.loadStatus(videoA),
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isLoadingStatus: true),
        const WatchLaterButtonError(videoId: videoA, message: failureMessage),
      ],
      verify: (_) {
        verify(() => isInWatchLaterUseCase(videoId: videoA)).called(1);
      },
    );
  });

  group('Add To Watch Later', () {
    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should add video and emit Loaded with changed status when video is not in watch later',
      build: () {
        when(
          () => isInWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => const Right<Failure, bool>(false));

        when(
          () => addToWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        return buildCubit();
      },
      act: (cubit) => cubit.addToWatchLater(videoA),
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isUpdating: true),
        const WatchLaterButtonLoaded(
          videoId: videoA,
          isInWatchLater: true,
          actionChangedStatus: true,
        ),
      ],
      verify: (_) {
        verifyInOrder([
          () => isInWatchLaterUseCase(videoId: videoA),
          () => addToWatchLaterUseCase(videoId: videoA),
        ]);
      },
    );

    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should emit Loaded with unchanged status when video is already in watch later',
      build: () {
        when(
          () => isInWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => const Right<Failure, bool>(true));

        return buildCubit();
      },
      act: (cubit) => cubit.addToWatchLater(videoA),
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isUpdating: true),
        const WatchLaterButtonLoaded(
          videoId: videoA,
          isInWatchLater: true,
          actionChangedStatus: false,
        ),
      ],
      verify: (_) {
        verify(() => isInWatchLaterUseCase(videoId: videoA)).called(1);

        verifyNever(() => addToWatchLaterUseCase(videoId: videoA));
      },
    );

    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should emit Error when status lookup fails before adding',
      build: () {
        when(
          () => isInWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => Left<Failure, bool>(failure));

        return buildCubit();
      },
      act: (cubit) => cubit.addToWatchLater(videoA),
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isUpdating: true),
        const WatchLaterButtonError(videoId: videoA, message: failureMessage),
      ],
      verify: (_) {
        verify(() => isInWatchLaterUseCase(videoId: videoA)).called(1);

        verifyNever(() => addToWatchLaterUseCase(videoId: videoA));
      },
    );

    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should emit Error when adding video fails',
      build: () {
        when(
          () => isInWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => const Right<Failure, bool>(false));

        when(
          () => addToWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => Left<Failure, void>(failure));

        return buildCubit();
      },
      act: (cubit) => cubit.addToWatchLater(videoA),
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isUpdating: true),
        const WatchLaterButtonError(
          videoId: videoA,
          isInWatchLater: false,
          message: failureMessage,
        ),
      ],
      verify: (_) {
        verify(() => isInWatchLaterUseCase(videoId: videoA)).called(1);

        verify(() => addToWatchLaterUseCase(videoId: videoA)).called(1);
      },
    );
  });

  group('Toggle Watch Later', () {
    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should emit Loaded with true when toggle adds video',
      build: () {
        when(
          () => toggleWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => const Right<Failure, bool>(true));

        return buildCubit();
      },
      act: (cubit) => cubit.toggle(videoA),
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isUpdating: true),
        const WatchLaterButtonLoaded(
          videoId: videoA,
          isInWatchLater: true,
          actionChangedStatus: true,
        ),
      ],
      verify: (_) {
        verify(() => toggleWatchLaterUseCase(videoId: videoA)).called(1);
      },
    );

    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should emit Loaded with false when toggle removes video',
      build: () {
        when(
          () => toggleWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => const Right<Failure, bool>(false));

        return buildCubit();
      },
      act: (cubit) => cubit.toggle(videoA),
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isUpdating: true),
        const WatchLaterButtonLoaded(
          videoId: videoA,
          isInWatchLater: false,
          actionChangedStatus: true,
        ),
      ],
      verify: (_) {
        verify(() => toggleWatchLaterUseCase(videoId: videoA)).called(1);
      },
    );

    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should emit Error when toggle fails',
      build: () {
        when(
          () => toggleWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) async => Left<Failure, bool>(failure));

        return buildCubit();
      },
      act: (cubit) => cubit.toggle(videoA),
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isUpdating: true),
        const WatchLaterButtonError(videoId: videoA, message: failureMessage),
      ],
      verify: (_) {
        verify(() => toggleWatchLaterUseCase(videoId: videoA)).called(1);
      },
    );
  });

  group('Operation Guards', () {
    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should prevent Add and Toggle while Load Status is processing',
      build: buildCubit,
      act: (cubit) async {
        final completer = Completer<Either<Failure, bool>>();

        when(
          () => isInWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) => completer.future);

        // Start Load Status for video A.
        final loadFuture = cubit.loadStatus(videoA);

        // These operations for video B should be ignored.
        await cubit.addToWatchLater(videoB);
        await cubit.toggle(videoB);

        completer.complete(const Right<Failure, bool>(true));

        await loadFuture;
      },
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isLoadingStatus: true),
        const WatchLaterButtonLoaded(videoId: videoA, isInWatchLater: true),
      ],
      verify: (_) {
        verify(() => isInWatchLaterUseCase(videoId: videoA)).called(1);

        verifyNever(() => isInWatchLaterUseCase(videoId: videoB));

        verifyNever(() => addToWatchLaterUseCase(videoId: videoB));

        verifyNever(() => toggleWatchLaterUseCase(videoId: videoB));
      },
    );

    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should prevent Load Status and Toggle while Add is processing',
      build: buildCubit,
      act: (cubit) async {
        final statusCompleter = Completer<Either<Failure, bool>>();
        final addCompleter = Completer<Either<Failure, void>>();
        final addStarted = Completer<void>();

        when(
          () => isInWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) => statusCompleter.future);

        when(() => addToWatchLaterUseCase(videoId: videoA)).thenAnswer((_) {
          addStarted.complete();
          return addCompleter.future;
        });

        // Start Add for video A.
        final addFuture = cubit.addToWatchLater(videoA);

        // Complete status lookup so Add request starts.
        statusCompleter.complete(const Right<Failure, bool>(false));

        await addStarted.future;

        // These operations for video B should be ignored.
        await cubit.loadStatus(videoB);
        await cubit.toggle(videoB);

        // Complete Add request.
        addCompleter.complete(const Right<Failure, void>(null));

        await addFuture;
      },
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isUpdating: true),
        const WatchLaterButtonLoaded(
          videoId: videoA,
          isInWatchLater: true,
          actionChangedStatus: true,
        ),
      ],
      verify: (_) {
        verify(() => isInWatchLaterUseCase(videoId: videoA)).called(1);

        verify(() => addToWatchLaterUseCase(videoId: videoA)).called(1);

        verifyNever(() => isInWatchLaterUseCase(videoId: videoB));

        verifyNever(() => toggleWatchLaterUseCase(videoId: videoB));
      },
    );

    blocTest<WatchLaterButtonCubit, WatchLaterButtonState>(
      'should prevent Load Status and Add while Toggle is processing',
      build: buildCubit,
      act: (cubit) async {
        final completer = Completer<Either<Failure, bool>>();

        when(
          () => toggleWatchLaterUseCase(videoId: videoA),
        ).thenAnswer((_) => completer.future);

        // Start Toggle for video A.
        final toggleFuture = cubit.toggle(videoA);

        // These operations for video B should be ignored.
        await cubit.loadStatus(videoB);
        await cubit.addToWatchLater(videoB);

        // Complete Toggle.
        completer.complete(const Right<Failure, bool>(false));

        await toggleFuture;
      },
      expect: () => [
        const WatchLaterButtonLoading(videoId: videoA, isUpdating: true),
        const WatchLaterButtonLoaded(
          videoId: videoA,
          isInWatchLater: false,
          actionChangedStatus: true,
        ),
      ],
      verify: (_) {
        verify(() => toggleWatchLaterUseCase(videoId: videoA)).called(1);

        verifyNever(() => isInWatchLaterUseCase(videoId: videoB));

        verifyNever(() => addToWatchLaterUseCase(videoId: videoB));
      },
    );
  });
}
