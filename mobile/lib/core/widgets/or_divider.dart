import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final lineColor = AppColors.hairline(context);
    return Row(
      children: [
        Expanded(child: Divider(color: lineColor)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('or', style: TextStyle(color: AppColors.unknownGray, fontWeight: FontWeight.w500)),
        ),
        Expanded(child: Divider(color: lineColor)),
      ],
    );
  }
}
