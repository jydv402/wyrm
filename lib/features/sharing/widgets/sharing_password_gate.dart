import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm_desk/features/sharing/sharing_auth.dart';
import 'package:wyrm_desk/features/sharing/sharing_notifier.dart';
import 'package:wyrm_desk/features/sharing/widgets/sharing_text_prompt_dialog.dart';
import 'package:wyrm_desk/theme/theme.dart';
import 'package:wyrm_desk/widgets/dusk_glass_button.dart';

/// Setup gate shown once storage access is granted but no sharing password is
/// configured: the Web Remote and QR links stay locked until one is set.
class SharingPasswordGate extends ConsumerWidget {
  /// Whether the enclosing card is in compact `CardSize.small` mode.
  final bool isCompact;

  /// Creates a [SharingPasswordGate].
  const SharingPasswordGate({super.key, this.isCompact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isCompact ? 260.0 : 380.0),
          child: Padding(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: isCompact ? 6.0 : 16.0,
              vertical: 4.0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: isCompact ? 6.0 : 12.0,
              children: [
                Icon(
                  Icons.key_rounded,
                  size: isCompact ? 26.0 : 34.0,
                  color: AppColors.cobaltAccent,
                ),
                Text(
                  'Set a Sharing Password',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: isCompact ? 13.0 : 15.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!isCompact)
                  const Text(
                    'File sharing stays locked until you set a password for the '
                    'Web Remote. Use at least 6 characters.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                DuskGlassButton(
                  key: const ValueKey<String>('sharing_set_password_button'),
                  onPressed: () => _setPassword(context, ref),
                  height: isCompact ? 34.0 : 38.0,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 14.0,
                  ),
                  icon: const Icon(
                    Icons.lock_rounded,
                    size: 16.0,
                    color: AppColors.cobaltAccent,
                  ),
                  label: const Text(
                    'Set Password',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _setPassword(BuildContext context, WidgetRef ref) async {
    final password = await SharingTextPromptDialog.show(
      context,
      title: 'Set Sharing Password',
      hintText: 'At least ${SharingAuthService.minPasswordLength} characters',
      confirmLabel: 'Set',
      minLength: SharingAuthService.minPasswordLength,
    );
    if (password == null) return;
    ref.read(sharingProvider.notifier).setPassword(password);
  }
}
