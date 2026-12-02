import 'package:dartz/dartz.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_home_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_video_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_playlist_entity.dart';
import 'package:stream_pro/feature/channel/domain/use_cases/get_channel_home_use_case.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_home_tab_cubit/channel_home_tab_cubit.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_home_tab_cubit/channel_home_tab_state.dart';

class MockGetChannelHomeUseCase extends Mock implements GetChannelHomeUseCase {}

void main() {
  late MockGetChannelHomeUseCase mockUseCase;

  const channelId = 'channel-123';

  const failureMessage = 'Failed to load channel home';
  const failure = ServerFailure(failureMessage);

  final channelHome = ChannelHomeEntity(
    videos: [
      ChannelVideoEntity(
        id: 'video-1',
        title: 'Flutter Testing',
        thumbnailUrl: 'https://example.com/video.png',
        duration: 180,
        views: 1500,
        createdAt: DateTime.utc(2026, 1, 10),
        isLikedByUser: true,
        isInWatchLater: false,
      ),
    ],
    playlists: [
      ChannelPlaylistEntity(
        id: 'playlist-1',
        title: 'Flutter Basics',
        description: 'Learn Flutter',
        thumbnails: ['https://example.com/playlist.png'],
        videosCount: 8,
        isPublic: true,
      ),
    ],
  );

  setUp(() {
    mockUseCase = MockGetChannelHomeUseCase();
  });

  group('ChannelHomeTabCubit', () {
    blocTest<ChannelHomeTabCubit, ChannelHomeTabState>(
      'should emit Loading then Loaded when fetching channel home succeeds',
      build: () {
        when(() => mockUseCase(channelId)).thenAnswer(
          (_) async => Right<Failure, ChannelHomeEntity>(channelHome),
        );

        return ChannelHomeTabCubit(getChannelHomeUseCase: mockUseCase);
      },
      act: (cubit) => cubit.fetchChannelHome(channelId),
      expect: () => [
        const ChannelHomeTabLoadingState(),
        ChannelHomeTabLoadedState(home: channelHome),
      ],
      verify: (_) {
        verify(() => mockUseCase(channelId)).called(1);
      },
    );

    blocTest<ChannelHomeTabCubit, ChannelHomeTabState>(
      'should emit Loading then Error when fetching channel home fails',
      build: () {
        when(
          () => mockUseCase(channelId),
        ).thenAnswer((_) async => Left<Failure, ChannelHomeEntity>(failure));

        return ChannelHomeTabCubit(getChannelHomeUseCase: mockUseCase);
      },
      act: (cubit) => cubit.fetchChannelHome(channelId),
      expect: () => [
        const ChannelHomeTabLoadingState(),
        const ChannelHomeTabErrorState(message: failureMessage),
      ],
      verify: (_) {
        verify(() => mockUseCase(channelId)).called(1);
      },
    );
  });
}
