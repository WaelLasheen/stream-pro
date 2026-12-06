import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/use_cases/get_subscriptions_use_case.dart';
import 'subscriptions_state.dart';

class SubscriptionsCubit extends Cubit<SubscriptionsState> {
  final GetSubscriptionsUseCase getSubscriptionsUseCase;

  SubscriptionsCubit({required this.getSubscriptionsUseCase})
    : super(const SubscriptionsInitialState());

  bool _isProcessing = false;

  Future<void> fetchUserSubscriptions({bool showLoading = true}) async {
    if (_isProcessing) return;
    _isProcessing = true;

    final previousSubscriptions = state.subscriptions;
    final shouldKeepCurrentData = !showLoading && previousSubscriptions != null;

    if (!shouldKeepCurrentData) {
      emit(const SubscriptionsLoadingState());
    }

    final result = await getSubscriptionsUseCase();
    _isProcessing = false;
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        SubscriptionsErrorState(
          message: failure.message,
          subscriptions: shouldKeepCurrentData ? previousSubscriptions : null,
        ),
      ),
      (response) => emit(SubscriptionsLoadedState(subscriptions: response)),
    );
  }

  Future<void> loadMore() async {
    if (_isProcessing) return;

    final currentState = state;
    final currentSubscriptions = currentState.subscriptions;

    if (currentSubscriptions == null ||
        !currentSubscriptions.hasMore ||
        currentSubscriptions.nextCursor == null) {
      return;
    }

    if (currentState is SubscriptionsLoadedState &&
        currentState.isLoadingMore) {
      return;
    }

    _isProcessing = true;

    emit(
      SubscriptionsLoadedState(
        subscriptions: currentSubscriptions,
        isLoadingMore: true,
      ),
    );

    final List<String> nextCursor = [currentSubscriptions.nextCursor!];

    final result = await getSubscriptionsUseCase(cursor: nextCursor);
    _isProcessing = false;
    if (isClosed) return;

    result.fold(
      (failure) => emit(
        SubscriptionsErrorState(
          message: failure.message,
          subscriptions: currentSubscriptions,
          isLoadMoreError: true,
        ),
      ),
      (response) => emit(
        SubscriptionsLoadedState(
          subscriptions: response.copyWith(
            subscriptions: [
              ...currentSubscriptions.subscriptions,
              ...response.subscriptions,
            ],
          ),
          isLoadingMore: false,
        ),
      ),
    );
  }
}
