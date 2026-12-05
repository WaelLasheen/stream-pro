import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/shimmer_list/shimmer_list.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_data.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_shimmer.dart';
import 'package:stream_pro/feature/Likes/presentation/controllers/liked_videos_cubit/liked_videos_cubit.dart';
import 'package:stream_pro/feature/Likes/presentation/controllers/liked_videos_cubit/liked_videos_state.dart';
import 'package:stream_pro/feature/Likes/presentation/widgets/liked_videos_list.dart';
import 'package:stream_pro/core/utils/extensions/snack_bar_extension.dart';
import 'package:stream_pro/generated/l10n.dart';

class LikedVideosScreen extends StatelessWidget {
  const LikedVideosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.current.likedVideos), centerTitle: true),
      body: BlocConsumer<LikedVideosCubit, LikedVideosState>(
        listener: (context, state) {
          if (state is LikedVideosError && state.feed != null) {
            context.showErrorSnackBar(message: state.message);
          }
        },
        builder: (context, state) {
          if (state is LikedVideosInitial || state is LikedVideosLoading) {
            return ShimmerList(
              itemBuilder: (_, __) =>
                  const VideoCardShimmer(variant: VideoCardVariant.horizontal),
              itemCount: 5,
            );
          }

          final feed = state.feed;

          if (feed != null) {
            if (feed.items.isEmpty) {
              return AppEmptyWidget(
                message: S.current.youHaventLikedAnyVideosYet,
                icon: Icons.favorite_border,
              );
            }

            return LikedVideosList(
              items: feed.items,
              onRefresh: () => context
                  .read<LikedVideosCubit>()
                  .fetchLikedVideos(showLoading: false),
            );
          }

          if (state is LikedVideosError) {
            return AppErrorWidget(
              message: state.message,
              retryIcon: Icons.refresh,
              onRetry: () =>
                  context.read<LikedVideosCubit>().fetchLikedVideos(),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
