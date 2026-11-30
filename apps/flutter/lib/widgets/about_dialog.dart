import 'ko_text.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

const sourceUrl = 'http://its.wonju.go.kr/bus/bus04.do';
const supportUrl = 'https://wonjubus.hellodoing.com';

Future<void> showAppInfo(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => const _AppInfoDialog(),
);

class _AppInfoDialog extends StatelessWidget {
  const _AppInfoDialog();

  Future<String> _version() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '버전 ${info.version} (${info.buildNumber})';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.bus;
    final link = TextStyle(
      color: Theme.of(context).colorScheme.primary,
      decoration: TextDecoration.underline,
      fontSize: 16,
    );
    Widget linkRow(String label, String url) => InkWell(
      onTap: () =>
          launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            link: true,
            label: '$label $url',
            excludeSemantics: true,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '$label '),
                  TextSpan(text: url, style: link),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return AlertDialog(
      title: const Text('원주버스 시간표'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FutureBuilder<String>(
              future: _version(),
              builder: (context, snapshot) => Text(
                snapshot.data ?? '',
                style: TextStyle(color: colors.muted),
              ),
            ),
            const SizedBox(height: 12),
            KoText(
              '원주시 ITS의 종점 출발 시간표를 조회하는 독립 앱입니다. 원주시 공식 앱이 아닙니다.\n\n'
              '실시간 위치나 도착 예측을 제공하지 않습니다. 도로 상황에 따라 실제 출발 시각이 달라질 수 있습니다. 방학·통학 운행은 시간표 비고와 원주시 공지를 확인하세요.',
            ),
            const SizedBox(height: 8),
            linkRow('자료 출처: 원주시 ITS', sourceUrl),
            linkRow('문의:', supportUrl),
            const SizedBox(height: 8),
            KoText(
              '개인정보: 회원가입, 광고, 분석 SDK, 위치 권한이 없습니다. 즐겨찾기와 시간표는 이 기기에 저장됩니다. 시간표 갱신 시 서버에 IP 등 일반 접속 정보가 전달될 수 있습니다.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              showLicensePage(context: context, applicationName: '원주버스'),
          child: const Text('오픈소스 고지'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('닫기'),
        ),
      ],
    );
  }
}
