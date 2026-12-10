import 'package:material_ui/material_ui.dart';

import '../../../core/config/links.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/link_opener.dart';
import '../../../core/widgets/app_snack.dart';

/// "I am 18 or older and accept the Terms and Privacy Policy", with links.
class TermsCheckbox extends StatelessWidget {
  const TermsCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  Future<void> _open(BuildContext context, Uri uri) async {
    final opened = await openLink(uri);
    if (!opened && context.mounted) {
      showAppSnack(context, "Couldn't open the link.", isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final linkStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      minimumSize: const Size(
        AppSpacing.minTouchTarget,
        AppSpacing.minTouchTarget,
      ),
      textStyle: const TextStyle(decoration: TextDecoration.underline),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: value,
          onChanged: (checked) => onChanged(checked ?? false),
          semanticLabel:
              'I am 18 or older and accept the Terms and Privacy '
              'Policy',
        ),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              GestureDetector(
                onTap: () => onChanged(!value),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text('I am 18 or older and accept the'),
                ),
              ),
              TextButton(
                style: linkStyle,
                onPressed: () => _open(context, Links.terms),
                child: const Text('Terms'),
              ),
              const Text('and'),
              TextButton(
                style: linkStyle,
                onPressed: () => _open(context, Links.privacy),
                child: const Text('Privacy Policy'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
