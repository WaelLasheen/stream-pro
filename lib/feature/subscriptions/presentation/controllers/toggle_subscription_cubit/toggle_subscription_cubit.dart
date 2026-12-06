import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/use_cases/subscribe_to_channel_use_case.dart';
import '../../../domain/use_cases/unsubscribe_to_channel_use_case.dart';
import 'toggle_subscription_state.dart';

class ToggleSubscriptionCubit extends Cubit<ToggleSubscriptionState> {
  final SubscribeToChannelUseCase subscribeToChannelUseCase;
  final UnsubscribeToChannelUseCase unsubscribeFromChannelUseCase;

  bool _isProcessing = false;

  ToggleSubscriptionCubit({
    required this.subscribeToChannelUseCase,
    required this.unsubscribeFromChannelUseCase,
  }) : super(const ToggleSubscriptionInitialState(false));

  void init(bool initialSubscribed) {
    emit(ToggleSubscriptionInitialState(initialSubscribed));
    _isProcessing = false;
  }

  Future<void> toggleSubscription(
    String channelId,
    bool currentlySubscribed,
  ) async {
    if (_isProcessing) return;
    _isProcessing = true;

    final newSubscribedState = !currentlySubscribed;
    emit(ToggleSubscriptionInitialState(newSubscribedState));

    final result = newSubscribedState
        ? await subscribeToChannelUseCase(channelId)
        : await unsubscribeFromChannelUseCase(channelId);

    _isProcessing = false;
    if (isClosed) return;

    result.fold((failure) {
      emit(
        ToggleSubscriptionErrorState(
          isSubscribed: currentlySubscribed,
          message: failure.message,
        ),
      );
    }, (_) {});
  }
}
