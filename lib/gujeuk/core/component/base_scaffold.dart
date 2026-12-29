import 'package:flutter/material.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/gujeuk_icon.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/theme/gujeuk_theme.dart';

class BaseScaffold extends StatelessWidget {
  final Widget child;
  final double? horizontal;
  final double? vertical;

  /// 왼쪽 위에 뒤로가기 버튼을 띄웁니다. 시스템 뒤로가기가 막힌 키오스크에서도 돌아갈 수 있게 합니다.
  final bool showBackButton;

  /// 오른쪽 아래 구석에 작게 띄울 위젯. 앱 버전 표시처럼 본문과 상관없는 정보에 씁니다.
  final Widget? footer;

  /// 뒤로가기 버튼 아이콘 색. null이면 아이콘 원래 색을 씁니다.
  final Color? buttonColor;

  const BaseScaffold({
    super.key,
    required this.child,
    this.showBackButton = false,
    this.footer,
    this.horizontal,
    this.vertical,
    this.buttonColor,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: EdgeInsets.symmetric(
          horizontal: horizontal ?? GujeukSpacing.s20,
          vertical: vertical ?? 0,
        ),
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          color: GujeukColors.bgPage,
          // 가로로 그린 이미지라 세로 화면을 꽉 채우면 양옆 원이 잘립니다.
          // 너비에 맞춰 위에 붙이고, 남는 아래쪽은 같은 흰색으로 둡니다.
          image: DecorationImage(
            image: AssetImage('assets/images/gujeuk/background.png'),
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // 화면보다 길어지면(세로 모드·키보드) 스크롤하고, 짧으면 가운데 정렬합니다.
              LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(child: child),
                  ),
                ),
              ),
              if (showBackButton)
                Positioned(
                  top: GujeukSpacing.s20,
                  left: 0,
                  child: Semantics(
                    button: true,
                    label: '뒤로가기',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      // maybePop은 PopScope(canPop: false)에 막히므로 pop으로 직접 닫습니다.
                      // 시스템 뒤로가기를 막은 화면에서도 이 버튼으로는 돌아갈 수 있습니다.
                      onTap: () {
                        final navigator = Navigator.of(context);
                        if (navigator.canPop()) navigator.pop();
                      },
                      // 아이콘(24)보다 넉넉한 터치 영역을 줍니다.
                      child: SizedBox(
                        width: GujeukSpacing.s48,
                        height: GujeukSpacing.s48,
                        child: Center(
                          child: GujeukIcon(
                            GujeukIcons.arrowLeft,
                            color: buttonColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (footer != null)
                Positioned(right: 0, bottom: GujeukSpacing.s20, child: footer!),
            ],
          ),
        ),
      ),
    );
  }
}
