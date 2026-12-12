import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:lantern/core/common/common.dart';
import 'package:lantern/features/vpn/connect_with_warnings.dart';
import 'package:lantern/features/vpn/provider/vpn_notifier.dart';

class HaftKhanVpnTab extends ConsumerStatefulWidget {
  const HaftKhanVpnTab({super.key});

  @override
  ConsumerState<HaftKhanVpnTab> createState() => _HaftKhanVpnTabState();
}

class _HaftKhanVpnTabState extends ConsumerState<HaftKhanVpnTab> {
  InAppWebViewController? _controller;
  late final Future<String> _html;

  @override
  void initState() {
    super.initState();
    _html = rootBundle.loadString('assets/haftkhan/index _final.html');
  }

  Future<bool> _toggleLantern() async {
    if (!mounted) return false;

    final vpn = ref.read(vpnProvider.notifier);
    return connectWithWarnings(
      context,
      ref,
      (skipConflictCheck) => skipConflictCheck
          ? vpn.startVPN(skipConflictCheck: true)
          : vpn.onVPNStateChange(),
    );
  }

  void _sendStatus(VPNStatus status) {
    final controller = _controller;
    if (controller == null) return;

    controller.evaluateJavascript(
      source: "window.setLanternStatus?.('${status.name}');",
    );
  }

  @override
  Widget build(BuildContext context) {

    ref.listen<VPNStatus>(vpnProvider, (previous, next) {
      _sendStatus(next);
    });

    return FutureBuilder<String>(
      future: _html,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('خطا در بارگذاری رابط هفت‌خان: ${snapshot.error}'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        return InAppWebView(
          initialData: InAppWebViewInitialData(
            data: snapshot.data!,
            baseUrl: WebUri(Uri(scheme: 'https', host: 'haftkhan.local', path: '/').toString()),
          ),
          initialSettings: InAppWebViewSettings(
            javaScriptEnabled: true,
            useShouldOverrideUrlLoading: true,
            allowFileAccess: false,
            allowContentAccess: false,
            allowFileAccessFromFileURLs: false,
            allowUniversalAccessFromFileURLs: false,
            supportZoom: false,
          ),
          onWebViewCreated: (controller) {
            _controller = controller;

            controller.addJavaScriptHandler(
              handlerName: 'haftkhanToggleVpn',
              callback: (args) async {
                return await _toggleLantern();
              },
            );
          },
          onLoadStop: (controller, url) {
            _sendStatus(ref.read(vpnProvider));
          },
          shouldOverrideUrlLoading: (controller, navigationAction) async {
            final url = navigationAction.request.url;
            if (url?.host == 'haftkhan.local') {
              return NavigationActionPolicy.ALLOW;
            }
            return NavigationActionPolicy.CANCEL;
          },
        );
      },
    );
  }
}
