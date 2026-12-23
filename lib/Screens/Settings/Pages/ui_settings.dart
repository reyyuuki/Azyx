import 'package:azyx/Controllers/settings_controller.dart';
import 'package:azyx/Controllers/ui_setting_controller.dart';
import 'package:azyx/Screens/Settings/sub_settings/settings_carousel_style.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_expressive_tile.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/common/slider_bar.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ionicons/ionicons.dart';
import '../../../Widgets/common/custom_app_bar.dart';

class UiSettings extends StatelessWidget {
  const UiSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: AzyXGradientContainer(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 30),
          physics: const BouncingScrollPhysics(),
          children: [
            const CustomAppBar(title: "UI Settings", icon: Broken.designtools),
            _buildSectionHeader(context, "PERFORMANCE & EFFECTS"),
            AzyxExpressiveGroup(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                _buildSettingTile(
                  context,
                  title: "Gradient Effect",
                  subtitle: "Enable gradient background across application",
                  icon: Icons.gradient_rounded,
                  iconColor: theme.colorScheme.primary,
                  isFirst: true,
                  isLast: true,
                  trailing: Obx(
                    () => Switch(
                      value: settingsController.isGradient.value,
                      onChanged: (value) {
                        settingsController.gradientToggler(value);
                      },
                    ),
                  ),
                ),
              ],
            ),
            _buildSectionHeader(context, "VISUAL EFFECTS & INTENSITY"),
            AzyxExpressiveGroup(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                _buildSliderTile(
                  context,
                  title: "Glow Multiplier",
                  subtitle: "Adjust UI glow accent intensity",
                  icon: Ionicons.color_fill,
                  iconColor: theme.colorScheme.secondary,
                  min: 0.0,
                  max: 1.0,
                  divisions: 10,
                  isFirst: true,
                  getValue: () => uiSettingController.glowMultiplier,
                  onChanged: (val) => uiSettingController.glowMultiplier = val,
                ),
                _buildSliderTile(
                  context,
                  title: "Blur Multiplier",
                  subtitle: "Adjust backdrop blur filter intensity",
                  icon: Ionicons.color_wand,
                  iconColor: theme.colorScheme.tertiary,
                  min: 1.0,
                  max: 5.0,
                  divisions: 10,
                  getValue: () => uiSettingController.blurMultiplier,
                  onChanged: (val) => uiSettingController.blurMultiplier = val,
                ),
                _buildSliderTile(
                  context,
                  title: "Corner Radius Multiplier",
                  subtitle: "Adjust container corner roundness",
                  icon: Broken.category,
                  iconColor: theme.colorScheme.primary,
                  min: 0.5,
                  max: 2.0,
                  divisions: 15,
                  getValue: () => uiSettingController.radiusMultiplier,
                  onChanged: (val) =>
                      uiSettingController.radiusMultiplier = val,
                ),
                _buildSliderTile(
                  context,
                  title: "Shadow Spread Multiplier",
                  subtitle: "Adjust drop shadow spread distance",
                  icon: Icons.layers_outlined,
                  iconColor: theme.colorScheme.secondary,
                  min: 0.0,
                  max: 3.0,
                  divisions: 12,
                  isLast: true,
                  getValue: () => uiSettingController.spreadMultiplier,
                  onChanged: (val) =>
                      uiSettingController.spreadMultiplier = val,
                ),
              ],
            ),
            if (MediaQuery.sizeOf(context).width < 950) ...[
              _buildSectionHeader(context, "MOBILE"),
              AzyxExpressiveGroup(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  AzyxExpressiveTile(
                    isFirst: true,
                    isLast: true,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CarouselStyleSettings(),
                        ),
                      );
                    },
                    leading: AzyxExpressiveIconBadge(
                      icon: Icons.view_carousel_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: "Spotlight Carousel Design",
                    subtitleWidget: Obx(
                      () => AzyXText(
                        text: uiSettingController.mobileCarouselStyle == 'card'
                            ? "Floating Card"
                            : "Classic Poster (Default)",
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 18, right: 18, top: 16, bottom: 6),
      child: AzyXText(
        text: title,
        fontSize: 11,
        fontVariant: FontVariant.bold,
        color: theme.colorScheme.primary,
      ),
    );
  }

  Widget _buildSettingTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Widget trailing,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return AzyxExpressiveTile(
      isFirst: isFirst,
      isLast: isLast,
      leading: AzyxExpressiveIconBadge(
        icon: icon,
        color: iconColor,
        size: 36,
        iconSize: 18,
      ),
      title: title,
      subtitle: subtitle,
      trailing: trailing,
    );
  }

  Widget _buildSliderTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required double min,
    required double max,
    required int divisions,
    required double Function() getValue,
    required Function(double) onChanged,
    bool isFirst = false,
    bool isLast = false,
  }) {
    final theme = Theme.of(context);
    return AzyxExpressiveTile(
      isFirst: isFirst,
      isLast: isLast,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              AzyxExpressiveIconBadge(
                icon: icon,
                color: iconColor,
                size: 36,
                iconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AzyXText(
                      text: title,
                      fontVariant: FontVariant.bold,
                      fontSize: 14,
                    ),
                    const SizedBox(height: 2),
                    AzyXText(
                      text: subtitle,
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Obx(
                () => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: AzyXText(
                    text: getValue().toStringAsFixed(1),
                    fontSize: 11,
                    fontVariant: FontVariant.bold,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Obx(
            () => CustomSlider(
              onChanged: onChanged,
              divisions: divisions,
              max: max,
              min: min,
              value: getValue().clamp(min, max),
            ),
          ),
        ],
      ),
    );
  }
}
