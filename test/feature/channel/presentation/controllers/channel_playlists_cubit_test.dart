import 'package:dartz/dartz.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/channel/domain/entities/channel_playlist_entity.dart';
import 'package:stream_pro/feature/channel/domain/entities/paginated_channel_playlists_entity.dart';
import 'package:stream_pro/feature/channel/domain/use_cases/get_channel_playlists_use_case.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_playlists_cubit/channel_playlists_cubit.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_playlists_cubit/channel_playlists_state.dart';

class MockGetChannelPlaylistsUseCase extends Mock
    implements GetChannelPlaylistsUseCase {}

PaginatedChannelPlaylistsEntity createPlaylistsPage({
  required List<ChannelPlaylistEntity> items,
  required int pageNumber,
  required bool hasNextPage,
  required int totalCount,
  required int totalPages,
}) {
  return PaginatedChannelPlaylistsEntity(
    items: items,
    pageNumber: pageNumber,
    pageSize: 10,
    totalCount: totalCount,
    totalPages: totalPages,
    hasNextPage: hasNextPage,
  );
}

ChannelPlaylistEntity createPlaylist(String id) {
  return ChannelPlaylistEntity(
    id: id,
    title: 'Playlist $id',
    description: 'Description $id',
    thumbnails: ['https://example.com/$id.png'],
    videosCount: 5,
    isPublic: true,
  );
}

void main() {
  late MockGetChannelPlaylistsUseCase mockUseCase;

  const channelId = 'channel-123';

  const failureMessage = 'Failed to load channel playlists';
  const failure = ServerFailure(failureMessage);

  final firstPlaylist = createPlaylist('playlist-1');
  final secondPlaylist = createPlaylist('playlist-2');

  final firstPage = createPlaylistsPage(
    items: [firstPlaylist],
    pageNumber: 1,
    hasNextPage: true,
    totalCount: 2,
    totalPages: 2,
  );

  final secondPage = createPlaylistsPage(
    items: [secondPlaylist],
    pageNumber: 2,
    hasNextPage: false,
    totalCount: 2,
    totalPages: 2,
  );

  final mergedPage = secondPage.copyWith(
    items: [firstPlaylist, secondPlaylist],
  );

  final lastPage = createPlaylistsPage(
    items: [firstPlaylist],
    pageNumber: 1,
    hasNextPage: false,
    totalCount: 1,
    totalPages: 1,
  );

  setUp(() {
    mockUseCase = MockGetChannelPlaylistsUseCase();
  });

  group('ChannelPlaylistsCubit', () {
    // --------------------------------------------------
    // fetchChannelPlaylists
    // --------------------------------------------------

    blocTest<ChannelPlaylistsCubit, ChannelPlaylistsState>(
      'should emit Loading then Loaded when fetching playlists succeeds',
      build: () {
        when(
          () => mockUseCase(channelId, pageNumber: 1, pageSize: 10),
        ).thenAnswer(
          (_) async =>
              Right<Failure, PaginatedChannelPlaylistsEntity>(firstPage),
        );

        return ChannelPlaylistsCubit(getChannelPlaylistsUseCase: mockUseCase);
      },
      act: (cubit) => cubit.fetchChannelPlaylists(channelId),
      expect: () => [
        const ChannelPlaylistsLoadingState(),
        ChannelPlaylistsLoadedState(playlists: firstPage),
      ],
      verify: (_) {
        verify(
          () => mockUseCase(channelId, pageNumber: 1, pageSize: 10),
        ).called(1);
      },
    );

    blocTest<ChannelPlaylistsCubit, ChannelPlaylistsState>(
      'should emit Loading then Error when fetching playlists fails',
      build: () {
        when(
          () => mockUseCase(channelId, pageNumber: 1, pageSize: 10),
        ).thenAnswer(
          (_) async => Left<Failure, PaginatedChannelPlaylistsEntity>(failure),
        );

        return ChannelPlaylistsCubit(getChannelPlaylistsUseCase: mockUseCase);
      },
      act: (cubit) => cubit.fetchChannelPlaylists(channelId),
      expect: () => [
        const ChannelPlaylistsLoadingState(),
        const ChannelPlaylistsErrorState(message: failureMessage),
      ],
      verify: (_) {
        verify(
          () => mockUseCase(channelId, pageNumber: 1, pageSize: 10),
        ).called(1);
      },
    );

    // --------------------------------------------------
    // loadMorePlaylists
    // --------------------------------------------------

    blocTest<ChannelPlaylistsCubit, ChannelPlaylistsState>(
      'should append new playlists when loading more succeeds',
      build: () {
        when(
          () => mockUseCase(channelId, pageNumber: 2, pageSize: 10),
        ).thenAnswer(
          (_) async =>
              Right<Failure, PaginatedChannelPlaylistsEntity>(secondPage),
        );

        return ChannelPlaylistsCubit(getChannelPlaylistsUseCase: mockUseCase);
      },
      seed: () => ChannelPlaylistsLoadedState(playlists: firstPage),
      act: (cubit) => cubit.loadMorePlaylists(channelId),
      expect: () => [
        ChannelPlaylistsLoadedState(playlists: firstPage, isLoadingMore: true),
        ChannelPlaylistsLoadedState(
          playlists: mergedPage,
          isLoadingMore: false,
        ),
      ],
      verify: (_) {
        verify(
          () => mockUseCase(channelId, pageNumber: 2, pageSize: 10),
        ).called(1);
      },
    );

    blocTest<ChannelPlaylistsCubit, ChannelPlaylistsState>(
      'should preserve previous playlists when loading more fails',
      build: () {
        when(
          () => mockUseCase(channelId, pageNumber: 2, pageSize: 10),
        ).thenAnswer(
          (_) async => Left<Failure, PaginatedChannelPlaylistsEntity>(failure),
        );

        return ChannelPlaylistsCubit(getChannelPlaylistsUseCase: mockUseCase);
      },
      seed: () => ChannelPlaylistsLoadedState(playlists: firstPage),
      act: (cubit) => cubit.loadMorePlaylists(channelId),
      expect: () => [
        ChannelPlaylistsLoadedState(playlists: firstPage, isLoadingMore: true),
        ChannelPlaylistsErrorState(
          message: failureMessage,
          playlists: firstPage,
        ),
      ],
      verify: (_) {
        verify(
          () => mockUseCase(channelId, pageNumber: 2, pageSize: 10),
        ).called(1);
      },
    );

    // --------------------------------------------------
    // Pagination guards
    // --------------------------------------------------

    blocTest<ChannelPlaylistsCubit, ChannelPlaylistsState>(
      'should not request more playlists when there is no next page',
      build: () =>
          ChannelPlaylistsCubit(getChannelPlaylistsUseCase: mockUseCase),
      seed: () => ChannelPlaylistsLoadedState(playlists: lastPage),
      act: (cubit) => cubit.loadMorePlaylists(channelId),
      expect: () => [],
      verify: (_) {
        verifyNever(() => mockUseCase(channelId, pageNumber: 2, pageSize: 10));
      },
    );

    blocTest<ChannelPlaylistsCubit, ChannelPlaylistsState>(
      'should ignore load more when another request is already running',
      build: () =>
          ChannelPlaylistsCubit(getChannelPlaylistsUseCase: mockUseCase),
      seed: () => ChannelPlaylistsLoadedState(
        playlists: firstPage,
        isLoadingMore: true,
      ),
      act: (cubit) => cubit.loadMorePlaylists(channelId),
      expect: () => [],
      verify: (_) {
        verifyNever(() => mockUseCase(channelId, pageNumber: 2, pageSize: 10));
      },
    );
  });
}
