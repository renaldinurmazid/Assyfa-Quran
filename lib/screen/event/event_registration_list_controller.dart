import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:quran_app/api/request.dart';
import 'package:quran_app/api/url.dart';
import 'package:quran_app/models/event_registration_list_model.dart';
import 'package:quran_app/screen/event/certificate_preview_screen.dart';
import 'package:quran_app/widgets/app_toast.dart';

class EventRegistrationListController extends GetxController {
  final isLoading = false.obs;
  final registrations = <EventRegistrationItem>[].obs;

  /// Registration whose certificate is being downloaded, if any.
  final downloadingId = RxnInt();

  @override
  void onInit() {
    super.onInit();
    fetchRegistrations();
  }

  Future<void> openCertificate(EventRegistrationItem registration) async {
    if (downloadingId.value != null) return;
    downloadingId.value = registration.id;
    try {
      final response = await Request().dio.get<List<int>>(
        Url.eventCertificate(registration.id),
        options: Options(responseType: ResponseType.bytes),
      );
      Get.to(
        () => CertificatePreviewScreen(
          bytes: Uint8List.fromList(response.data!),
          fileName: 'sertifikat-${registration.registrationCode}',
        ),
      );
    } on DioException catch (e) {
      AppToast.error(
        message: e.response?.statusCode == 403
            ? 'Sertifikat belum tersedia'
            : 'Gagal mengunduh sertifikat',
      );
    } finally {
      downloadingId.value = null;
    }
  }

  Future<void> fetchRegistrations() async {
    isLoading.value = true;
    try {
      final response = await Request().get(Url.myEventRegistrations);
      print(response);
      final model = EventRegistrationListResponseModel.fromJson(response.data);
      if (model.status == 'success') {
        registrations.value = model.data;
      } else {
        AppToast.error(message: model.message);
      }
    } on DioException catch (e) {
      if (e.response != null && e.response?.data != null) {
        AppToast.error(
          message: e.response?.data['message'] ?? 'Gagal memuat data event',
        );
      } else {
        AppToast.error(message: 'Terjadi kesalahan jaringan');
      }
    } catch (e) {
      AppToast.error(message: 'Terjadi kesalahan sistem');
    } finally {
      isLoading.value = false;
    }
  }
}
