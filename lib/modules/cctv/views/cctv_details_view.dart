import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/cctv_controller.dart';
import '../../../core/widgets/app_app_bar.dart';

class CctvDetailsView extends GetView<CctvController> {
  const CctvDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppAppBar(title: 'CCTV Camera Details'),
      body: const Center(
        child: Text('CCTV Camera Configuration & Health Diagnostics'),
      ),
    );
  }
}
