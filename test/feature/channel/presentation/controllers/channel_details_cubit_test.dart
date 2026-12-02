import 'package:dartz/dartz.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_details_entity.dart';
import 'package:stream_pro/feature/channel/domain/use_cases/get_channel_details_use_case.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_details_cubit/channel_details_cubit.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_details_cubit/channel_details_state.dart';

class MockGetChannelDetailsUseCase extends Mock
    implements GetChannelDetailsUseCase {}

void main() {
  late MockGetChannelDetailsUseCase mockUseCase;

  const channelId = 'channel-123';

  const failureMessage = 'Failed to load channel details';
  const failure = ServerFailure(failureMessage);

  final channelDetails = ChannelDetailsEntity(
    channelId: channelId,
    title: 'Stream Pro',
    description: 'Flutter and programming content',
    thumbnailUrl: 'https://example.com/thumbnail.png',
    channelImageUrl: 'https://example.com/avatar.png',
    videosCount: 120,
    subscriptionsCount: 500,
    totalViews: 25000,
    isSubscribed: true,
    isOwner: false,
    createdAt: DateTime.utc(2026, 1, 10),
  );

  setUp(() {
    mockUseCase = MockGetChannelDetailsUseCase();
  });

  group('ChannelDetailsCubit', () {
    blocTest<ChannelDetailsCubit, ChannelDetailsState>(
      'should emit Loading then Loaded when fetching channel details succeeds',
      build: () {
        when(() => mockUseCase(channelId)).thenAnswer(
          (_) async => Right<Failure, ChannelDetailsEntity>(channelDetails),
        );

        return ChannelDetailsCubit(getChannelDetailsUseCase: mockUseCase);
      },
      act: (cubit) => cubit.fetchChannelDetails(channelId),
      expect: () => [
        const ChannelDetailsLoadingState(),
        ChannelDetailsLoadedState(details: channelDetails),
      ],
      verify: (_) {
        verify(() => mockUseCase(channelId)).called(1);
      },
    );

    blocTest<ChannelDetailsCubit, ChannelDetailsState>(
      'should emit Loading then Error when fetching channel details fails',
      build: () {
        when(
          () => mockUseCase(channelId),
        ).thenAnswer((_) async => Left<Failure, ChannelDetailsEntity>(failure));

        return ChannelDetailsCubit(getChannelDetailsUseCase: mockUseCase);
      },
      act: (cubit) => cubit.fetchChannelDetails(channelId),
      expect: () => [
        const ChannelDetailsLoadingState(),
        const ChannelDetailsErrorState(message: failureMessage),
      ],
      verify: (_) {
        verify(() => mockUseCase(channelId)).called(1);
      },
    );
  });
}
