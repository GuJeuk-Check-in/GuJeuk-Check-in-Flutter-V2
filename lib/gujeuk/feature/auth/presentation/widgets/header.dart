import 'package:flutter/cupertino.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/gujeuk_components.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/theme/gujeuk_theme.dart';

class Header extends StatelessWidget {
  final String title;

  /// 뒤로가기를 눌렀을 때 할 일. null이면 바로 이전 화면으로 돌아갑니다.
  final VoidCallback? onBack;

  const Header({super.key, required this.title, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: '뒤로가기',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onBack ?? () => Navigator.of(context).maybePop(),
            // 아이콘(24)보다 넉넉한 터치 영역을 줍니다.
            child: const SizedBox(
              width: GujeukSpacing.s48,
              height: GujeukSpacing.s48,
              child: Center(child: GujeukIcon(GujeukIcons.arrowLeft)),
            ),
          ),
        ),
        // 남은 너비만 쓰고, 좁으면 제목을 한 줄 그대로 줄여서 넘치지 않게 합니다.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(
                  title,
                  style: GujeukTypography.titleLg.copyWith(
                    color: GujeukColors.iconBrand,
                  ),
                ),
                const SizedBox(height: GujeukSpacing.s12),
                Text(
                  '시설을 이용하려면 작성해줘',
                  style: GujeukTypography.headingMd.copyWith(
                    color: GujeukColors.iconBrand,
                  ),
                ),
              ],
            ),
          ),
        ),
        // 왼쪽 뒤로가기 영역과 같은 너비를 비워 제목이 화면 가운데에 오게 합니다.
        const SizedBox(width: GujeukSpacing.s48),
      ],
    );
  }
}
