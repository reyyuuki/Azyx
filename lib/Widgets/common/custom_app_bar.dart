import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
class CustomAppBar extends StatelessWidget {
  final String title;
  final IconData icon;
  final double? size;
  final VoidCallback? ontap;
  const CustomAppBar(
      {super.key,
      required this.title,
      required this.icon,
      this.size,
      this.ontap});
  @override
  Widget build(BuildContext context) {
    final topInset = AzyxTitleBar.isDesktop ? 42.0 : 0.0;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(top: topInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 4),
              child: IconButton(
                onPressed: () {
                  Get.back();
                },
                icon: const Icon(
                  Broken.arrow_left_2,
                  size: 28,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AzyXText(
                    text: title,
                    fontVariant: FontVariant.bold,
                    fontSize: size ?? 24,
                  ),
                  GestureDetector(
                    onTap: ontap,
                    child: Icon(
                      icon,
                      size: 28,
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
