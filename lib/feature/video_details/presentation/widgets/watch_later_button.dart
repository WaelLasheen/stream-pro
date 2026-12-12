import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_pro/core/utils/extensions/snack_bar_extension.dart';
import 'package:stream_pro/feature/video_details/presentation/widgets/action_button.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_state.dart';
import 'package:stream_pro/generated/l10n.dart';

class WatchLaterButton extends StatelessWidget {
  final String videoId;

  const WatchLaterButton({super.key, required this.videoId});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WatchLaterButtonCubit, WatchLaterButtonState>(
      buildWhen: (previous, current) {
        return current.videoId == videoId;
      },
      listenWhen: (previous, current) {
        return current.videoId == videoId &&
            (current is WatchLaterButtonError ||
                (current is WatchLaterButtonLoaded &&
                    current.actionChangedStatus != null));
      },
      listener: (context, state) {
        if (state is WatchLaterButtonError) {
          context.showErrorSnackBar(message: state.message);
          return;
        }

        if (state is WatchLaterButtonLoaded &&
            state.actionChangedStatus == true) {
          context.showSuccessSnackBar(
            message: state.isInWatchLater == true
                ? S.current.addedToWatchLater
                : S.current.removedFromWatchLater,
          );
        }
      },
      builder: (context, state) {
        final belongsToThisVideo = state.videoId == videoId;

        final isInWatchLater =
            belongsToThisVideo && state.isInWatchLater == true;

        final isBusy = belongsToThisVideo && state.isBusy;

        return ActionButton(
          icon: isBusy
              ? Icons.hourglass_top_rounded
              : isInWatchLater
              ? Icons.watch_later
              : Icons.watch_later_outlined,
          label: isInWatchLater ? S.current.added : S.current.watchLater,
          onTap: () {
            if (isBusy) return;

            context.read<WatchLaterButtonCubit>().toggle(videoId);
          },
        );
      },
    );
  }
}
