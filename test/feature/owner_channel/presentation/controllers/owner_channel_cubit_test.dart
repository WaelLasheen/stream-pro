import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/owner_channel_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/use_cases/create_owner_channel_use_case.dart';
import 'package:stream_pro/feature/owner_channel/domain/use_cases/get_owner_channel_use_case.dart';
import 'package:stream_pro/feature/owner_channel/domain/use_cases/update_channel_info_use_case.dart';
import 'package:stream_pro/feature/owner_channel/domain/use_cases/upload_channel_avatar_use_case.dart';
import 'package:stream_pro/feature/owner_channel/domain/use_cases/upload_channel_thumbnail_use_case.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_channel_cubit/owner_channel_cubit.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_channel_cubit/owner_channel_state.dart';

class MockGetOwnerChannelUseCase extends Mock
    implements GetOwnerChannelUseCase {}

class MockCreateOwnerChannelUseCase extends Mock
    implements CreateOwnerChannelUseCase {}

class MockUpdateChannelInfoUseCase extends Mock
    implements UpdateChannelInfoUseCase {}

class MockUploadChannelAvatarUseCase extends Mock
    implements UploadChannelAvatarUseCase {}

class MockUploadChannelThumbnailUseCase extends Mock
    implements UploadChannelThumbnailUseCase {}

void main() {
  late MockGetOwnerChannelUseCase getOwnerChannelUseCase;
  late MockCreateOwnerChannelUseCase createOwnerChannelUseCase;
  late MockUpdateChannelInfoUseCase updateChannelInfoUseCase;
  late MockUploadChannelAvatarUseCase uploadChannelAvatarUseCase;
  late MockUploadChannelThumbnailUseCase uploadChannelThumbnailUseCase;

  setUp(() {
    getOwnerChannelUseCase = MockGetOwnerChannelUseCase();
    createOwnerChannelUseCase = MockCreateOwnerChannelUseCase();
    updateChannelInfoUseCase = MockUpdateChannelInfoUseCase();
    uploadChannelAvatarUseCase = MockUploadChannelAvatarUseCase();
    uploadChannelThumbnailUseCase = MockUploadChannelThumbnailUseCase();
  });

  OwnerChannelCubit buildCubit() {
    return OwnerChannelCubit(
      getOwnerChannelUseCase: getOwnerChannelUseCase,
      createOwnerChannelUseCase: createOwnerChannelUseCase,
      updateChannelInfoUseCase: updateChannelInfoUseCase,
      uploadChannelAvatarUseCase: uploadChannelAvatarUseCase,
      uploadChannelThumbnailUseCase: uploadChannelThumbnailUseCase,
    );
  }

  const channel = OwnerChannelEntity(
    id: 'channel-1',
    title: 'My Channel',
    description: 'My channel description',
  );

  const channelWithImages = OwnerChannelEntity(
    id: 'channel-1',
    title: 'My Channel',
    description: 'My channel description',
    channelImageUrl: 'old-avatar-url',
    thumbnailUrl: 'old-thumbnail-url',
  );

  group('fetchOwnerChannel', () {
    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Loading and Loaded when fetching succeeds',
      build: buildCubit,
      setUp: () {
        when(() => getOwnerChannelUseCase()).thenAnswer(
          (_) async => const Right<Failure, OwnerChannelEntity>(channel),
        );
      },
      act: (cubit) => cubit.fetchOwnerChannel(),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelLoadedState(channel),
      ],
      verify: (_) {
        verify(() => getOwnerChannelUseCase()).called(1);
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Loading and NoChannel when the server returns 404',
      build: buildCubit,
      setUp: () {
        when(() => getOwnerChannelUseCase()).thenAnswer(
          (_) async => const Left<Failure, OwnerChannelEntity>(
            ServerFailure('Channel not found', statusCode: 404),
          ),
        );
      },
      act: (cubit) => cubit.fetchOwnerChannel(),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelNoChannelState(),
      ],
      verify: (_) {
        verify(() => getOwnerChannelUseCase()).called(1);
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Loading and Error when fetching fails with another failure',
      build: buildCubit,
      setUp: () {
        when(() => getOwnerChannelUseCase()).thenAnswer(
          (_) async => const Left<Failure, OwnerChannelEntity>(
            ServerFailure('Something went wrong', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.fetchOwnerChannel(),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelErrorState(message: 'Something went wrong'),
      ],
      verify: (_) {
        verify(() => getOwnerChannelUseCase()).called(1);
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Error instead of NoChannel when a created channel fetch returns 404',
      build: buildCubit,
      setUp: () {
        when(() => getOwnerChannelUseCase()).thenAnswer(
          (_) async => const Left<Failure, OwnerChannelEntity>(
            ServerFailure('Channel not found', statusCode: 404),
          ),
        );
      },
      act: (cubit) => cubit.fetchOwnerChannel(isCreationCompleted: true),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelErrorState(
          message: 'Channel not found',
          isCreationCompleted: true,
        ),
      ],
      verify: (_) {
        verify(() => getOwnerChannelUseCase()).called(1);
      },
    );
  });

  group('createAndSetupChannel', () {
    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Loading and Error when creating the channel fails',
      build: buildCubit,
      setUp: () {
        when(() => createOwnerChannelUseCase()).thenAnswer(
          (_) async => const Left<Failure, void>(
            ServerFailure('Could not create channel', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.createAndSetupChannel(
        title: 'My Channel',
        description: 'My description',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelErrorState(message: 'Could not create channel'),
      ],
      verify: (_) {
        verify(() => createOwnerChannelUseCase()).called(1);
        verifyNever(
          () => updateChannelInfoUseCase(
            title: any<String>(named: 'title'),
            description: any<String?>(named: 'description'),
          ),
        );
        verifyNever(() => uploadChannelAvatarUseCase(any<String>()));
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
        verifyNever(() => getOwnerChannelUseCase());
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Loading and Loaded when creation and all setup operations succeed',
      build: buildCubit,
      setUp: () {
        when(
          () => createOwnerChannelUseCase(),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        when(
          () => updateChannelInfoUseCase(
            title: 'My Channel',
            description: 'My description',
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        when(
          () => uploadChannelAvatarUseCase('avatar.png'),
        ).thenAnswer((_) async => const Right<Failure, String>('avatar-url'));

        when(() => uploadChannelThumbnailUseCase('thumbnail.png')).thenAnswer(
          (_) async => const Right<Failure, String>('thumbnail-url'),
        );

        when(() => getOwnerChannelUseCase()).thenAnswer(
          (_) async => const Right<Failure, OwnerChannelEntity>(channel),
        );
      },
      act: (cubit) => cubit.createAndSetupChannel(
        title: 'My Channel',
        description: 'My description',
        avatarPath: 'avatar.png',
        thumbnailPath: 'thumbnail.png',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelLoadedState(channel),
      ],
      verify: (_) {
        verify(() => createOwnerChannelUseCase()).called(1);
        verify(
          () => updateChannelInfoUseCase(
            title: 'My Channel',
            description: 'My description',
          ),
        ).called(1);
        verify(() => uploadChannelAvatarUseCase('avatar.png')).called(1);
        verify(() => uploadChannelThumbnailUseCase('thumbnail.png')).called(1);
        verify(() => getOwnerChannelUseCase()).called(1);
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Loaded with operation failures when some setup operations fail',
      build: buildCubit,
      setUp: () {
        when(
          () => createOwnerChannelUseCase(),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        when(
          () => updateChannelInfoUseCase(
            title: 'My Channel',
            description: 'My description',
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        when(() => uploadChannelAvatarUseCase('avatar.png')).thenAnswer(
          (_) async => const Left<Failure, String>(
            ServerFailure('Avatar upload failed', statusCode: 500),
          ),
        );

        when(() => uploadChannelThumbnailUseCase('thumbnail.png')).thenAnswer(
          (_) async => const Right<Failure, String>('thumbnail-url'),
        );

        when(() => getOwnerChannelUseCase()).thenAnswer(
          (_) async => const Right<Failure, OwnerChannelEntity>(channel),
        );
      },
      act: (cubit) => cubit.createAndSetupChannel(
        title: 'My Channel',
        description: 'My description',
        avatarPath: 'avatar.png',
        thumbnailPath: 'thumbnail.png',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelLoadedState(channel, hasOperationFailures: true),
      ],
      verify: (_) {
        verify(() => createOwnerChannelUseCase()).called(1);
        verify(
          () => updateChannelInfoUseCase(
            title: 'My Channel',
            description: 'My description',
          ),
        ).called(1);
        verify(() => uploadChannelAvatarUseCase('avatar.png')).called(1);
        verify(() => uploadChannelThumbnailUseCase('thumbnail.png')).called(1);
        verify(() => getOwnerChannelUseCase()).called(1);
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'still fetches the channel when all setup operations fail',
      build: buildCubit,
      setUp: () {
        when(
          () => createOwnerChannelUseCase(),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        when(
          () => updateChannelInfoUseCase(
            title: 'My Channel',
            description: 'My description',
          ),
        ).thenAnswer(
          (_) async => const Left<Failure, void>(
            ServerFailure('Channel info update failed', statusCode: 500),
          ),
        );

        when(() => uploadChannelAvatarUseCase('avatar.png')).thenAnswer(
          (_) async => const Left<Failure, String>(
            ServerFailure('Avatar upload failed', statusCode: 500),
          ),
        );

        when(() => uploadChannelThumbnailUseCase('thumbnail.png')).thenAnswer(
          (_) async => const Left<Failure, String>(
            ServerFailure('Thumbnail upload failed', statusCode: 500),
          ),
        );

        when(() => getOwnerChannelUseCase()).thenAnswer(
          (_) async => const Right<Failure, OwnerChannelEntity>(channel),
        );
      },
      act: (cubit) => cubit.createAndSetupChannel(
        title: 'My Channel',
        description: 'My description',
        avatarPath: 'avatar.png',
        thumbnailPath: 'thumbnail.png',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelLoadedState(channel, hasOperationFailures: true),
      ],
      verify: (_) {
        verify(() => createOwnerChannelUseCase()).called(1);
        verify(
          () => updateChannelInfoUseCase(
            title: 'My Channel',
            description: 'My description',
          ),
        ).called(1);
        verify(() => uploadChannelAvatarUseCase('avatar.png')).called(1);
        verify(() => uploadChannelThumbnailUseCase('thumbnail.png')).called(1);
        verify(() => getOwnerChannelUseCase()).called(1);
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Error with isCreationCompleted when fetching fails after creation',
      build: buildCubit,
      setUp: () {
        when(
          () => createOwnerChannelUseCase(),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        when(
          () => updateChannelInfoUseCase(
            title: 'My Channel',
            description: 'My description',
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        when(() => getOwnerChannelUseCase()).thenAnswer(
          (_) async => const Left<Failure, OwnerChannelEntity>(
            ServerFailure('Could not fetch channel', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.createAndSetupChannel(
        title: 'My Channel',
        description: 'My description',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelErrorState(
          message: 'Could not fetch channel',
          isCreationCompleted: true,
        ),
      ],
      verify: (_) {
        verify(() => createOwnerChannelUseCase()).called(1);
        verify(
          () => updateChannelInfoUseCase(
            title: 'My Channel',
            description: 'My description',
          ),
        ).called(1);
        verifyNever(() => uploadChannelAvatarUseCase(any<String>()));
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
        verify(() => getOwnerChannelUseCase()).called(1);
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Error instead of NoChannel when fetching returns 404 after creation',
      build: buildCubit,
      setUp: () {
        when(
          () => createOwnerChannelUseCase(),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        when(
          () => updateChannelInfoUseCase(
            title: 'My Channel',
            description: 'My description',
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        when(() => getOwnerChannelUseCase()).thenAnswer(
          (_) async => const Left<Failure, OwnerChannelEntity>(
            ServerFailure('Channel not found', statusCode: 404),
          ),
        );
      },
      act: (cubit) => cubit.createAndSetupChannel(
        title: 'My Channel',
        description: 'My description',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelErrorState(
          message: 'Channel not found',
          isCreationCompleted: true,
        ),
      ],
      verify: (_) {
        verify(() => createOwnerChannelUseCase()).called(1);
        verify(
          () => updateChannelInfoUseCase(
            title: 'My Channel',
            description: 'My description',
          ),
        ).called(1);
        verifyNever(() => uploadChannelAvatarUseCase(any<String>()));
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
        verify(() => getOwnerChannelUseCase()).called(1);
      },
    );
  });

  group('updateChannelDetails', () {
    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'does nothing when there is no channel loaded',
      build: buildCubit,
      act: (cubit) => cubit.updateChannelDetails(
        title: 'Updated Channel',
        description: 'Updated description',
        avatarPath: 'avatar.png',
        thumbnailPath: 'thumbnail.png',
      ),
      expect: () => [],
      verify: (_) {
        verifyNever(
          () => updateChannelInfoUseCase(
            title: any<String>(named: 'title'),
            description: any<String?>(named: 'description'),
          ),
        );
        verifyNever(() => uploadChannelAvatarUseCase(any<String>()));
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Loading and Loaded when updating title and description succeeds',
      build: buildCubit,
      seed: () => const OwnerChannelLoadedState(channel),
      setUp: () {
        when(
          () => updateChannelInfoUseCase(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));
      },
      act: (cubit) => cubit.updateChannelDetails(
        title: 'Updated Channel',
        description: 'Updated description',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelLoadedState(
          OwnerChannelEntity(
            id: 'channel-1',
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ),
      ],
      verify: (_) {
        verify(
          () => updateChannelInfoUseCase(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ).called(1);
        verifyNever(() => uploadChannelAvatarUseCase(any<String>()));
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Loaded with a null description when clearing it succeeds',
      build: buildCubit,
      seed: () => const OwnerChannelLoadedState(channel),
      setUp: () {
        when(
          () =>
              updateChannelInfoUseCase(title: 'My Channel', description: null),
        ).thenAnswer((_) async => const Right<Failure, void>(null));
      },
      act: (cubit) =>
          cubit.updateChannelDetails(title: 'My Channel', description: null),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelLoadedState(
          OwnerChannelEntity(id: 'channel-1', title: 'My Channel'),
        ),
      ],
      verify: (_) {
        verify(
          () =>
              updateChannelInfoUseCase(title: 'My Channel', description: null),
        ).called(1);
        verifyNever(() => uploadChannelAvatarUseCase(any<String>()));
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Error and preserves the old description when clearing it fails',
      build: buildCubit,
      seed: () => const OwnerChannelLoadedState(channel),
      setUp: () {
        when(
          () =>
              updateChannelInfoUseCase(title: 'My Channel', description: null),
        ).thenAnswer(
          (_) async => const Left<Failure, void>(
            ServerFailure('Could not clear description', statusCode: 500),
          ),
        );
      },
      act: (cubit) =>
          cubit.updateChannelDetails(title: 'My Channel', description: null),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelErrorState(
          message: 'Could not clear description',
          channel: channel,
        ),
      ],
      verify: (_) {
        verify(
          () =>
              updateChannelInfoUseCase(title: 'My Channel', description: null),
        ).called(1);
        verifyNever(() => uploadChannelAvatarUseCase(any<String>()));
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Loaded with updated image URLs when both image uploads succeed',
      build: buildCubit,
      seed: () => const OwnerChannelLoadedState(channelWithImages),
      setUp: () {
        when(() => uploadChannelAvatarUseCase('new-avatar.png')).thenAnswer(
          (_) async => const Right<Failure, String>('new-avatar-url'),
        );

        when(
          () => uploadChannelThumbnailUseCase('new-thumbnail.png'),
        ).thenAnswer(
          (_) async => const Right<Failure, String>('new-thumbnail-url'),
        );
      },
      act: (cubit) => cubit.updateChannelDetails(
        title: 'My Channel',
        description: 'My channel description',
        avatarPath: 'new-avatar.png',
        thumbnailPath: 'new-thumbnail.png',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelLoadedState(
          OwnerChannelEntity(
            id: 'channel-1',
            title: 'My Channel',
            description: 'My channel description',
            channelImageUrl: 'new-avatar-url',
            thumbnailUrl: 'new-thumbnail-url',
          ),
        ),
      ],
      verify: (_) {
        verify(() => uploadChannelAvatarUseCase('new-avatar.png')).called(1);
        verify(
          () => uploadChannelThumbnailUseCase('new-thumbnail.png'),
        ).called(1);
        verifyNever(
          () => updateChannelInfoUseCase(
            title: any<String>(named: 'title'),
            description: any<String?>(named: 'description'),
          ),
        );
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits partial success when channel info succeeds but avatar upload fails',
      build: buildCubit,
      seed: () => const OwnerChannelLoadedState(channelWithImages),
      setUp: () {
        when(
          () => updateChannelInfoUseCase(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ).thenAnswer((_) async => const Right<Failure, void>(null));

        when(() => uploadChannelAvatarUseCase('new-avatar.png')).thenAnswer(
          (_) async => const Left<Failure, String>(
            ServerFailure('Avatar upload failed', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.updateChannelDetails(
        title: 'Updated Channel',
        description: 'Updated description',
        avatarPath: 'new-avatar.png',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        OwnerChannelLoadedState(
          channelWithImages.copyWith(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
          hasOperationFailures: true,
        ),
      ],
      verify: (_) {
        verify(
          () => updateChannelInfoUseCase(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ).called(1);
        verify(() => uploadChannelAvatarUseCase('new-avatar.png')).called(1);
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits partial success when channel info fails but avatar upload succeeds',
      build: buildCubit,
      seed: () => const OwnerChannelLoadedState(channelWithImages),
      setUp: () {
        when(
          () => updateChannelInfoUseCase(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ).thenAnswer(
          (_) async => const Left<Failure, void>(
            ServerFailure('Channel info update failed', statusCode: 500),
          ),
        );

        when(() => uploadChannelAvatarUseCase('new-avatar.png')).thenAnswer(
          (_) async => const Right<Failure, String>('new-avatar-url'),
        );
      },
      act: (cubit) => cubit.updateChannelDetails(
        title: 'Updated Channel',
        description: 'Updated description',
        avatarPath: 'new-avatar.png',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        OwnerChannelLoadedState(
          channelWithImages.copyWith(channelImageUrl: 'new-avatar-url'),
          hasOperationFailures: true,
        ),
      ],
      verify: (_) {
        verify(
          () => updateChannelInfoUseCase(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ).called(1);
        verify(() => uploadChannelAvatarUseCase('new-avatar.png')).called(1);
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Error with the first failure when all update operations fail',
      build: buildCubit,
      seed: () => const OwnerChannelLoadedState(channelWithImages),
      setUp: () {
        when(
          () => updateChannelInfoUseCase(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ).thenAnswer(
          (_) async => const Left<Failure, void>(
            ServerFailure('Channel info update failed', statusCode: 500),
          ),
        );

        when(() => uploadChannelAvatarUseCase('new-avatar.png')).thenAnswer(
          (_) async => const Left<Failure, String>(
            ServerFailure('Avatar upload failed', statusCode: 500),
          ),
        );

        when(
          () => uploadChannelThumbnailUseCase('new-thumbnail.png'),
        ).thenAnswer(
          (_) async => const Left<Failure, String>(
            ServerFailure('Thumbnail upload failed', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.updateChannelDetails(
        title: 'Updated Channel',
        description: 'Updated description',
        avatarPath: 'new-avatar.png',
        thumbnailPath: 'new-thumbnail.png',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelErrorState(
          message: 'Channel info update failed',
          channel: channelWithImages,
        ),
      ],
      verify: (_) {
        verify(
          () => updateChannelInfoUseCase(
            title: 'Updated Channel',
            description: 'Updated description',
          ),
        ).called(1);
        verify(() => uploadChannelAvatarUseCase('new-avatar.png')).called(1);
        verify(
          () => uploadChannelThumbnailUseCase('new-thumbnail.png'),
        ).called(1);
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Error and preserves the channel when the only requested operation fails',
      build: buildCubit,
      seed: () => const OwnerChannelLoadedState(channelWithImages),
      setUp: () {
        when(() => uploadChannelAvatarUseCase('new-avatar.png')).thenAnswer(
          (_) async => const Left<Failure, String>(
            ServerFailure('Avatar upload failed', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.updateChannelDetails(
        title: 'My Channel',
        description: 'My channel description',
        avatarPath: 'new-avatar.png',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelErrorState(
          message: 'Avatar upload failed',
          channel: channelWithImages,
        ),
      ],
      verify: (_) {
        verify(() => uploadChannelAvatarUseCase('new-avatar.png')).called(1);
        verifyNever(
          () => updateChannelInfoUseCase(
            title: any<String>(named: 'title'),
            description: any<String?>(named: 'description'),
          ),
        );
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
      },
    );

    blocTest<OwnerChannelCubit, OwnerChannelState>(
      'emits Loaded without failures when there are no changes to apply',
      build: buildCubit,
      seed: () => const OwnerChannelLoadedState(channelWithImages),
      act: (cubit) => cubit.updateChannelDetails(
        title: 'My Channel',
        description: 'My channel description',
      ),
      expect: () => [
        const OwnerChannelLoadingState(),
        const OwnerChannelLoadedState(channelWithImages),
      ],
      verify: (_) {
        verifyNever(
          () => updateChannelInfoUseCase(
            title: any<String>(named: 'title'),
            description: any<String?>(named: 'description'),
          ),
        );
        verifyNever(() => uploadChannelAvatarUseCase(any<String>()));
        verifyNever(() => uploadChannelThumbnailUseCase(any<String>()));
      },
    );
  });
}
