import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/brand/google_logo.dart';
import 'package:material_ui/material_ui.dart';

class const GoogleSignInButton({
  super.key,
  required this.onPressed,
  this.isLoading = false,
  this.label = 'Continue with Google',
}) extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;
  final String label;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 20,
            child: isLoading
                ? CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    semanticsLabel: 'Signing in with Google',
                  )
                : const ExcludeSemantics(child: GoogleLogo(size: 20)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
