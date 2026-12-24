import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../utils/platform_utils.dart';

class AppAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double elevation;
  final bool centerTitle;
  final PreferredSizeWidget? bottom;

  const AppAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.actions,
    this.showBackButton = true,
    this.onBackPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation = 0.0,
    this.centerTitle = false,
    this.bottom,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0.0));

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isIOS = AppPlatform.isIOS(context);

    final defaultBg = backgroundColor ??
        (isDark
            ? AppColors.darkAppBar
            : (isIOS ? AppColors.lightCard : AppColors.lightBlueAppBar));
    final defaultFg = foregroundColor ??
        (isDark
            ? AppColors.textPrimaryDark
            : (isIOS ? AppColors.textPrimaryLight : Colors.white));

    if (isIOS) {
      final canPop = ModalRoute.of(context)?.canPop ?? false;
      Widget? leadingWidget = leading;
      if (leadingWidget == null && showBackButton && canPop) {
        leadingWidget = CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: onBackPressed ?? () => Navigator.of(context).maybePop(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                CupertinoIcons.chevron_left,
                color: defaultFg,
                size: 24,
              ),
            ],
          ),
        );
      }

      Widget? effectiveTitle = titleWidget;
      if (effectiveTitle == null && title != null) {
        effectiveTitle = Text(
          title!,
          style: TextStyle(
            color: defaultFg,
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.41,
          ),
        );
      }

      return Container(
        color: defaultBg.withValues(alpha: 0.85),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: SafeArea(
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: kToolbarHeight,
                    child: NavigationToolbar(
                      leading: leadingWidget,
                      middle: effectiveTitle,
                      trailing: actions != null
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: actions!,
                            )
                          : null,
                      centerMiddle: centerTitle,
                    ),
                  ),
                  if (bottom != null) bottom!,
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Android Material AppBar
    return AppBar(
      title: titleWidget ??
          (title != null
              ? Text(
                  title!,
                  style: TextStyle(
                    color: defaultFg,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                )
              : null),
      leading: leading ??
          (showBackButton && (ModalRoute.of(context)?.canPop ?? false)
              ? IconButton(
                  icon: Icon(Icons.arrow_back, color: defaultFg),
                  onPressed:
                      onBackPressed ?? () => Navigator.of(context).maybePop(),
                )
              : null),
      actions: actions,
      backgroundColor: defaultBg,
      foregroundColor: defaultFg,
      elevation: elevation,
      surfaceTintColor: Colors.transparent,
      centerTitle: centerTitle,
      bottom: bottom,
      iconTheme: IconThemeData(color: defaultFg),
      actionsIconTheme: IconThemeData(color: defaultFg),
    );
  }
}
