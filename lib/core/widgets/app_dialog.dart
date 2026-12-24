import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../utils/platform_utils.dart';

class AppDialog {
  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required String message,
    String confirmText = 'OK',
    String? cancelText,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    bool isDestructive = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isIOS = AppPlatform.isIOS(context);

    if (isIOS) {
      return showCupertinoDialog<T>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
          actions: [
            if (cancelText != null)
              CupertinoDialogAction(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (onCancel != null) onCancel();
                },
                child: Text(cancelText),
              ),
            CupertinoDialogAction(
              isDefaultAction: !isDestructive,
              isDestructiveAction: isDestructive,
              onPressed: () {
                Navigator.pop(ctx);
                if (onConfirm != null) onConfirm();
              },
              child: Text(confirmText),
            ),
          ],
        ),
      );
    }

    // Android Material AlertDialog
    return showDialog<T>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkCard : AppColors.lightCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color:
                isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        content: SingleChildScrollView(
          child: Text(
            message,
            style: TextStyle(
              fontSize: 14,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              height: 1.4,
            ),
          ),
        ),
        actionsPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        actions: [
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (cancelText != null)
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (onCancel != null) onCancel();
                  },
                  child: Text(cancelText),
                ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (onConfirm != null) onConfirm();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isDestructive ? AppColors.error : AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
                child: Text(confirmText),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
