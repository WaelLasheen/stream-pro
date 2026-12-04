import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/error/failures/failure.dart';
import 'package:stream_pro/core/error/failures/server_failure.dart';
import 'package:stream_pro/feature/owner_channel/domain/entities/owner_playlist_entity.dart';
import 'package:stream_pro/feature/owner_channel/domain/use_cases/get_owner_playlists_use_case.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_playlists_cubit/owner_playlists_cubit.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_playlists_cubit/owner_playlists_state.dart';

class MockGetOwnerPlaylistsUseCase extends Mock
    implements GetOwnerPlaylistsUseCase {}

OwnerPlaylistEntity createPlaylist({
  required String id,
  required String title,
}) {
  return OwnerPlaylistEntity(
    id: id,
    title: title,
    description: 'Playlist description',
    isPublic: true,
    createdAt: DateTime(2025, 1, 1),
    updatedAt: DateTime(2025, 1, 2),
    videoCount: 3,
    thumbnails: ['https://example.com/$id.jpg'],
  );
}

void main() {
  late MockGetOwnerPlaylistsUseCase getOwnerPlaylistsUseCase;

  setUp(() {
    getOwnerPlaylistsUseCase = MockGetOwnerPlaylistsUseCase();
  });

  OwnerPlaylistsCubit buildCubit() {
    return OwnerPlaylistsCubit(
      getOwnerPlaylistsUseCase: getOwnerPlaylistsUseCase,
    );
  }

  final playlist1 = createPlaylist(
    id: 'playlist-1',
    title: 'My First Playlist',
  );

  final playlist2 = createPlaylist(
    id: 'playlist-2',
    title: 'My Second Playlist',
  );

  final playlists = [playlist1, playlist2];

  final updatedPlaylists = [
    createPlaylist(id: 'playlist-1', title: 'Updated Playlist'),
  ];

  group('fetchOwnerPlaylists', () {
    blocTest<OwnerPlaylistsCubit, OwnerPlaylistsState>(
      'emits Loading and Loaded when fetching succeeds',
      build: buildCubit,
      setUp: () {
        when(() => getOwnerPlaylistsUseCase()).thenAnswer(
          (_) async => Right<Failure, List<OwnerPlaylistEntity>>(playlists),
        );
      },
      act: (cubit) => cubit.fetchOwnerPlaylists(),
      expect: () => [
        const OwnerPlaylistsLoadingState(),
        OwnerPlaylistsLoadedState(playlists: playlists),
      ],
      verify: (_) {
        verify(() => getOwnerPlaylistsUseCase()).called(1);
      },
    );

    blocTest<OwnerPlaylistsCubit, OwnerPlaylistsState>(
      'emits Loading and Error when fetching fails',
      build: buildCubit,
      setUp: () {
        when(() => getOwnerPlaylistsUseCase()).thenAnswer(
          (_) async => Left<Failure, List<OwnerPlaylistEntity>>(
            ServerFailure('Could not fetch playlists', statusCode: 500),
          ),
        );
      },
      act: (cubit) => cubit.fetchOwnerPlaylists(),
      expect: () => [
        const OwnerPlaylistsLoadingState(),
        const OwnerPlaylistsErrorState(message: 'Could not fetch playlists'),
      ],
      verify: (_) {
        verify(() => getOwnerPlaylistsUseCase()).called(1);
      },
    );

    blocTest<OwnerPlaylistsCubit, OwnerPlaylistsState>(
      'emits Loaded with an empty list when the response contains no playlists',
      build: buildCubit,
      setUp: () {
        when(() => getOwnerPlaylistsUseCase()).thenAnswer(
          (_) async => const Right<Failure, List<OwnerPlaylistEntity>>([]),
        );
      },
      act: (cubit) => cubit.fetchOwnerPlaylists(),
      expect: () => [
        const OwnerPlaylistsLoadingState(),
        const OwnerPlaylistsLoadedState(playlists: []),
      ],
      verify: (_) {
        verify(() => getOwnerPlaylistsUseCase()).called(1);
      },
    );

    blocTest<OwnerPlaylistsCubit, OwnerPlaylistsState>(
      'does not emit Loading when fetching with showLoading false',
      build: buildCubit,
      seed: () => OwnerPlaylistsLoadedState(playlists: playlists),
      setUp: () {
        when(() => getOwnerPlaylistsUseCase()).thenAnswer(
          (_) async =>
              Right<Failure, List<OwnerPlaylistEntity>>(updatedPlaylists),
        );
      },
      act: (cubit) => cubit.fetchOwnerPlaylists(showLoading: false),
      expect: () => [OwnerPlaylistsLoadedState(playlists: updatedPlaylists)],
      verify: (_) {
        verify(() => getOwnerPlaylistsUseCase()).called(1);
      },
    );
  });
}
