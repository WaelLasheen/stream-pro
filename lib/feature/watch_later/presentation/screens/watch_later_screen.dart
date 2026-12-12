import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stream_pro/core/routing/app_routes.dart';
import 'package:stream_pro/core/shared/widgets/app_buttons/video_actions_popup.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/load_more_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_refresh_indicator.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/load_more_listener.dart';
import 'package:stream_pro/core/shared/widgets/shimmer_list/shimmer_list.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_data.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_shimmer.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_widget.dart';
import 'package:stream_pro/core/utils/extensions/navigation_extension.dart';
import 'package:stream_pro/core/utils/extensions/snack_bar_extension.dart';
import 'package:stream_pro/feature/video_details/presentation/args/video_details_args.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_cubit/watch_later_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_cubit/watch_later_state.dart';
import 'package:stream_pro/feature/watch_later/presentation/mapper/watch_later_mapper.dart';
import 'package:stream_pro/generated/l10n.dart';

class WatchLaterScreen extends StatelessWidget {
  const WatchLaterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.current.watchLater), centerTitle: true),
      body: BlocConsumer<WatchLaterCubit, WatchLaterState>(
        listenWhen: (previous, current) {
          return current is WatchLaterError &&
              (current.type == WatchLaterErrorType.refresh ||
                  current.type == WatchLaterErrorType.remove);
        },
        listener: (context, state) {
          if (state is! WatchLaterError) return;

          final message = switch (state.type) {
            WatchLaterErrorType.refresh => S.current.watchLaterRefreshFailed,
            WatchLaterErrorType.remove => S.current.watchLaterRemoveFailed,
            _ => null,
          };

          if (message != null) {
            context.showErrorSnackBar(message: message);
          }
        },
        builder: (context, state) {
          final items = state.feed?.items ?? [];

          final errorState = state is WatchLaterError ? state : null;

          final isInitialLoading =
              state is WatchLaterInitial || state is WatchLaterLoading;

          final initialError = errorState?.type == WatchLaterErrorType.initial;

          final loadMoreError =
              errorState?.type == WatchLaterErrorType.pagination;

          final isLoadingMore =
              state is WatchLaterLoaded && state.isLoadingMore;

          if (isInitialLoading) {
            return ShimmerList(
              itemBuilder: (_, __) =>
                  const VideoCardShimmer(variant: VideoCardVariant.horizontal),
              itemCount: 10,
            );
          }

          if (initialError) {
            return AppErrorWidget(
              message: errorState!.message,
              retryIcon: Icons.refresh,
              onRetry: () => context.read<WatchLaterCubit>().fetchWatchLater(),
            );
          }

          if (state is WatchLaterEmpty) {
            return AppEmptyWidget(
              icon: Icons.watch_later_outlined,
              message: S.current.watchLaterEmptyMessage,
            );
          }

          return AppRefreshIndicator(
            onRefresh: () => context.read<WatchLaterCubit>().fetchWatchLater(
              showLoading: false,
            ),
            child: LoadMoreListener(
              onLoadMore: () {
                final canLoadMore =
                    state is WatchLaterLoaded ||
                    errorState?.type == WatchLaterErrorType.refresh ||
                    errorState?.type == WatchLaterErrorType.remove;

                if (canLoadMore) {
                  context.read<WatchLaterCubit>().fetchMore();
                }
              },
              child: ListView.builder(
                padding: EdgeInsets.all(16.r),
                itemCount:
                    items.length + (loadMoreError || isLoadingMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= items.length) {
                    if (loadMoreError) {
                      return LoadMoreErrorWidget(
                        message: errorState!.message,
                        onRetry: () =>
                            context.read<WatchLaterCubit>().fetchMore(),
                      );
                    }

                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.h),
                      child: const Center(
                        child: CircularProgressIndicator.adaptive(),
                      ),
                    );
                  }

                  final item = items[index];

                  return VideoCardWidget(
                    video: item.toVideoCardData(),
                    variant: VideoCardVariant.horizontal,
                    onTap: () => context.navigateTo(
                      AppRoutes.videoDetails,
                      arguments: VideoDetailsArgs(item.video.id),
                    ),
                    onChannelTap: () => context.navigateTo(
                      AppRoutes.channelDetails,
                      arguments: item.video.channel.id,
                    ),
                    watchLaterAction: WatchLaterCardAction.remove,
                    onRemoveRequested: (videoId) {
                      return context
                          .read<WatchLaterCubit>()
                          .removeFromWatchLater(videoId);
                    },
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
