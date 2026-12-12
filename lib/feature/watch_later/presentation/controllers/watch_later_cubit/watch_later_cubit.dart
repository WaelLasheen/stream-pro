import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/get_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/domain/use_cases/remove_from_watch_later_use_case.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_cubit/watch_later_state.dart';

class WatchLaterCubit extends Cubit<WatchLaterState> {
  final GetWatchLaterUseCase getWatchLaterUseCase;
  final RemoveFromWatchLaterUseCase removeFromWatchLaterUseCase;

  bool _isProcessing = false;

  WatchLaterCubit({
    required this.getWatchLaterUseCase,
    required this.removeFromWatchLaterUseCase,
  }) : super(const WatchLaterInitial());

  bool _startProcessing() {
    if (_isProcessing || isClosed) return false;

    _isProcessing = true;
    return true;
  }

  Future<void> fetchWatchLater({bool showLoading = true}) async {
    if (!_startProcessing()) return;

    final currentFeed = state.feed;

    if (showLoading) emit(const WatchLaterLoading());

    final result = await getWatchLaterUseCase();
    _isProcessing = false;
    if (isClosed) return;

    result.fold(
      (failure) {
        if (showLoading || currentFeed == null) {
          emit(
            WatchLaterError(
              message: failure.message,
              type: WatchLaterErrorType.initial,
            ),
          );
          return;
        }

        emit(
          WatchLaterError(
            message: failure.message,
            type: WatchLaterErrorType.refresh,
            feed: currentFeed,
          ),
        );
      },
      (feed) => emit(
        feed.items.isEmpty
            ? const WatchLaterEmpty()
            : WatchLaterLoaded(feed: feed),
      ),
    );
  }

  Future<void> fetchMore() async {
    if (_isProcessing) return;

    final currentState = state;
    final currentFeed = currentState.feed;

    if (currentFeed == null ||
        currentFeed.items.isEmpty ||
        !currentFeed.hasMore ||
        (currentState is WatchLaterLoaded && currentState.isLoadingMore)) {
      return;
    }

    if (!_startProcessing()) return;

    final cursor = currentFeed.items.last.id;

    emit(WatchLaterLoaded(feed: currentFeed, isLoadingMore: true));

    final result = await getWatchLaterUseCase(cursor: cursor);
    _isProcessing = false;
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        WatchLaterError(
          message: failure.message,
          type: WatchLaterErrorType.pagination,
          feed: currentFeed,
        ),
      ),
      (feed) => emit(
        WatchLaterLoaded(
          feed: currentFeed.copyWith(
            items: [...currentFeed.items, ...feed.items],
            videoCount: feed.videoCount,
          ),
        ),
      ),
    );
  }

  Future<void> removeFromWatchLater(String videoId) async {
    final currentFeed = state.feed;

    if (currentFeed == null ||
        !currentFeed.items.any((item) => item.video.id == videoId)) {
      return;
    }

    if (!_startProcessing()) return;

    final result = await removeFromWatchLaterUseCase(videoId: videoId);
    _isProcessing = false;
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        WatchLaterError(
          message: failure.message,
          type: WatchLaterErrorType.remove,
          feed: currentFeed,
        ),
      ),
      (_) {
        final updatedItems = currentFeed.items
            .where((item) => item.video.id != videoId)
            .toList();

        if (updatedItems.isEmpty) {
          emit(const WatchLaterEmpty());
          return;
        }

        emit(
          WatchLaterLoaded(
            feed: currentFeed.copyWith(
              items: updatedItems,
              videoCount: currentFeed.videoCount - 1,
            ),
          ),
        );
      },
    );
  }
}
