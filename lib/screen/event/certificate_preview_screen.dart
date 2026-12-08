import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quran_app/theme/app_color.dart';
import 'package:quran_app/theme/font.dart';
import 'package:quran_app/widgets/app_toast.dart';
import 'package:share_plus/share_plus.dart';

class CertificatePreviewScreen extends StatelessWidget {
  const CertificatePreviewScreen({
    super.key,
    required this.bytes,
    required this.fileName,
  });

  final Uint8List bytes;

  /// Without extension.
  final String fileName;

  Future<void> _saveToGallery() async {
    try {
      if (!await Gal.hasPermission()) await Gal.requestPermission();
      await Gal.putImageBytes(bytes, name: fileName);
      AppToast.success(message: 'Sertifikat tersimpan di galeri');
    } on GalException catch (e) {
      AppToast.error(
        message: e.type == GalExceptionType.permissionDenied
            ? 'Izinkan akses galeri untuk menyimpan sertifikat'
            : 'Gagal menyimpan sertifikat',
      );
    }
  }

  Future<void> _share(BuildContext context) async {
    // iPad needs the rectangle the share sheet pops out of.
    final box = context.findRenderObject() as RenderBox?;
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$fileName.jpg');
    await file.writeAsBytes(bytes);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/jpeg')],
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Sertifikat', style: pSemiBold16),
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            LucideIcons.arrowLeft,
            color: context.theme.colorScheme.onSurface,
          ),
          onPressed: () => Get.back(),
        ),
      ),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Image.memory(bytes),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Builder(
                  builder: (buttonContext) => OutlinedButton.icon(
                    onPressed: () => _share(buttonContext),
                    icon: const Icon(LucideIcons.share2, size: 18),
                    label: const Text('Bagikan'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColor.primaryColor,
                  ),
                  onPressed: _saveToGallery,
                  icon: const Icon(LucideIcons.download, size: 18),
                  label: const Text('Simpan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
