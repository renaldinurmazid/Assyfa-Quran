import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/controller/global/global_audio_controller.dart';
import 'package:quran_app/theme/app_color.dart';
import 'package:quran_app/theme/font.dart';

/// Player for an Al-Matsurat recitation. Nothing is downloaded until play is pressed.
class DzikirAudioBar extends StatelessWidget {
  const DzikirAudioBar({super.key, required this.slug, required this.title});

  final String slug;
  final String title;

  String _clock(Duration value) {
    final minutes = value.inMinutes.toString().padLeft(2, '0');
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final audio = GlobalAudioController.to;

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColor.globalBorder)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Obx(() {
              final isCurrent = audio.playingDzikirSlug.value == slug;
              final isLoading = isCurrent && audio.isAudioLoading.value;
              final total = isCurrent ? audio.duration.value : Duration.zero;
              var position = isCurrent ? audio.position.value : Duration.zero;
              if (position > total) position = total;
              final canSeek = isCurrent && total > Duration.zero;

              void seekBy(int seconds) {
                var target = position + Duration(seconds: seconds);
                if (target < Duration.zero) target = Duration.zero;
                if (target > total) target = total;
                audio.audioPlayer.seek(target);
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Slider(
                    value: position.inMilliseconds.toDouble(),
                    max: canSeek ? total.inMilliseconds.toDouble() : 1,
                    activeColor: AppColor.primaryColor,
                    onChanged: canSeek
                        ? (value) => audio.audioPlayer.seek(
                            Duration(milliseconds: value.round()),
                          )
                        : null,
                  ),
                  Row(
                    children: [
                      Expanded(child: Text(_clock(position), style: pMedium12)),
                      IconButton(
                        tooltip: 'Mundur 10 detik',
                        icon: const Icon(LucideIcons.rotateCcw),
                        onPressed: canSeek ? () => seekBy(-10) : null,
                      ),
                      const SizedBox(width: 8),
                      _playButton(audio, isCurrent, isLoading),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Maju 10 detik',
                        icon: const Icon(LucideIcons.rotateCw),
                        onPressed: canSeek ? () => seekBy(10) : null,
                      ),
                      Expanded(
                        child: Text(
                          canSeek ? _clock(total) : '--:--',
                          style: pMedium12,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Dibacakan oleh Ahmad Sahal Hasan, Lc.',
                    style: pRegular12.copyWith(
                      color: AppColor.globalTextSecondary,
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _playButton(
    GlobalAudioController audio,
    bool isCurrent,
    bool isLoading,
  ) {
    return StreamBuilder<PlayerState>(
      stream: audio.audioPlayer.playerStateStream,
      builder: (context, snapshot) {
        final state = snapshot.data;
        final isDone =
            isCurrent && state?.processingState == ProcessingState.completed;
        final isPlaying = isCurrent && (state?.playing ?? false) && !isDone;

        return IconButton.filled(
          tooltip: isPlaying ? 'Jeda' : 'Putar',
          iconSize: 28,
          style: IconButton.styleFrom(backgroundColor: AppColor.primaryColor),
          icon: isLoading
              ? const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                ),
          onPressed: isLoading
              ? null
              : () {
                  if (!isCurrent) {
                    audio.loadAndPlayDzikir(slug, title);
                  } else if (isDone) {
                    audio.audioPlayer.seek(Duration.zero);
                    audio.audioPlayer.play();
                  } else {
                    audio.togglePlay();
                  }
                },
        );
      },
    );
  }
}
