import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quran_app/services/adzan_service.dart';
import 'package:quran_app/theme/app_color.dart';
import 'package:quran_app/theme/font.dart';

/// Shown above every screen while the adzan plays, with the only stop button.
class AdzanBanner extends StatelessWidget {
  const AdzanBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final prayer = AdzanService.to.playingPrayer.value;
      if (prayer == null) return const SizedBox.shrink();

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            color: AppColor.primaryColor,
            elevation: 6,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  const Icon(Icons.volume_up_rounded, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Adzan $prayer berkumandang',
                      style: pSemiBold14.copyWith(color: Colors.white),
                    ),
                  ),
                  TextButton(
                    onPressed: AdzanService.to.stop,
                    child: Text(
                      'Hentikan',
                      style: pSemiBold14.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
