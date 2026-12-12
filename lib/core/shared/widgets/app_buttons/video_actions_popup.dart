import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stream_pro/core/di/di.dart';
import 'package:stream_pro/core/services/share/share_service.dart';
import 'package:stream_pro/core/shared/widgets/app_buttons/app_popup_menu.dart';
import 'package:stream_pro/core/utils/extensions/get_app_theme.dart';
import 'package:stream_pro/core/utils/extensions/snack_bar_extension.dart';
import 'package:stream_pro/feature/playlist/presentation/widgets/playlist_selector_sheet.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_state.dart';
import 'package:stream_pro/generated/l10n.dart';

enum VideoAction { saveToPlaylist, watchLater, share }

enum WatchLaterCardAction { add, remove }

class VideoActionsPopup extends StatelessWidget {
  final String videoId;
  final WatchLaterCardAction watchLaterAction;
  final Future<void> Function(String videoId)? onRemoveRequested;

  const VideoActionsPopup({
    super.key,
    required this.videoId,
    this.watchLaterAction = WatchLaterCardAction.add,
    this.onRemoveRequested,
  });

  bool get _isRemoving => watchLaterAction == WatchLaterCardAction.remove;

  @override
  Widget build(BuildContext context) {
    if (_isRemoving) {
      return _buildPopupMenu(context);
    }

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

        if (state is WatchLaterButtonLoaded) {
          if (state.actionChangedStatus == true) {
            context.showSuccessSnackBar(message: S.current.addedToWatchLater);
          } else if (state.actionChangedStatus == false) {
            context.showSuccessSnackBar(message: S.current.alreadyInWatchLater);
          }
        }
      },
      builder: (context, state) {
        return _buildPopupMenu(context);
      },
    );
  }

  Widget _buildPopupMenu(BuildContext context) {
    return AppPopupMenu<VideoAction>(
      trigger: _Trigger(),
      menuWidth: 210.w,
      items: [
        AppMenuItem(
          value: VideoAction.saveToPlaylist,
          title: S.current.saveToPlaylist,
          icon: Icons.playlist_add_outlined,
        ),
        AppMenuItem(
          value: VideoAction.watchLater,
          title: _isRemoving
              ? S.current.removeFromWatchLater
              : S.current.addToWatchLater,
          icon: _isRemoving ? Icons.watch_later : Icons.watch_later_outlined,
        ),
        AppMenuItem(
          value: VideoAction.share,
          title: S.current.share,
          icon: Icons.share_outlined,
        ),
      ],
      onSelected: (action) => _handleAction(context, action),
    );
  }

  Future<void> _handleAction(BuildContext context, VideoAction action) async {
    switch (action) {
      case VideoAction.saveToPlaylist:
        PlaylistSelectorSheet.show(context, videoId: videoId);
        break;

      case VideoAction.watchLater:
        if (_isRemoving) {
          await onRemoveRequested!(videoId);
        } else {
          await context.read<WatchLaterButtonCubit>().addToWatchLater(videoId);
        }
        break;

      case VideoAction.share:
        try {
          await getIt<ShareService>().shareVideo(context, videoId: videoId);
        } catch (_) {
          if (context.mounted) {
            context.showErrorSnackBar(message: S.current.unexpectedError);
          }
        }
        break;
    }
  }
}

class _Trigger extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final appTheme = context.appTheme;

    return Container(
      width: 30.w,
      height: 30.h,
      decoration: BoxDecoration(
        color: appTheme.textPrimary.withValues(alpha: 0.45),
        shape: BoxShape.circle,
        border: Border.all(color: appTheme.grey600.withValues(alpha: 0.4)),
      ),
      child: Icon(Icons.more_vert, size: 16.r, color: appTheme.surfaceColor),
    );
  }
}
