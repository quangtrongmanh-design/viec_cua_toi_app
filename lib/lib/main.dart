import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
​
/// Điểm khởi chạy ứng dụng Flutter "Việc của tôi"
/// Package đề xuất trên Google Play Console: com.vip.vieccuatoi
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
​
  // Khởi tạo Google Mobile Ads SDK
  await MobileAds.instance.initialize();
​
  // Khóa hướng màn hình dọc để tối ưu cho giao diện điện thoại
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
​
  runApp(const ViecCuaToiApp());
}
​
class ViecCuaToiApp extends StatelessWidget {
  const ViecCuaToiApp({super.key});
​
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Việc của tôi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2459A6)),
        useMaterial3: true,
      ),
      home: const HomeWebViewPage(),
    );
  }
}
​
class HomeWebViewPage extends StatefulWidget {
  const HomeWebViewPage({super.key});
​
  @override
  State<HomeWebViewPage> createState() => _HomeWebViewPageState();
}
​
class _HomeWebViewPageState extends State<HomeWebViewPage> {
  late final WebViewController _webController;
  BannerAd? _bannerAd;
  bool _isBannerReady = false;
​
  /// ID Banner AdMob:
  /// Đang để Test Banner ID của Google để anh test an toàn.
  /// Khi đưa lên Google Play Console, thay bằng Ad Unit ID thật của anh.
  String get _bannerAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/6300978111';
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/2934735716';
    }
    throw UnsupportedError('Nền tảng chưa được hỗ trợ');
  }
​
  @override
  void initState() {
    super.initState();
    _initWebView();
    _loadBannerAd();
  }
​
  /// Khởi tạo WebView nhúng tệp assets/index.html (giữ nguyên localStorage offline)
  void _initWebView() {
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFF5F7FB))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) async {
            final uri = Uri.parse(request.url);
            // Xử lý bấm gọi trực tiếp "Liên hệ QC: 0819914199"
            if (uri.scheme == 'tel' || uri.scheme == 'mailto') {
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadFlutterAsset('assets/index.html');
  }
​
  /// Tải quảng cáo AdMob Banner cố định ở cạnh dưới màn hình
  void _loadBannerAd() {
    try {
      _bannerAd = BannerAd(
        adUnitId: _bannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (Ad ad) {
            if (!mounted) return;
            setState(() {
              _isBannerReady = true;
            });
          },
          onAdFailedToLoad: (Ad ad, LoadAdError error) {
            ad.dispose();
            debugPrint('AdMob Banner failed to load: ${error.message}');
          },
        ),
      )..load();
    } catch (e) {
      debugPrint('Lỗi khởi tạo BannerAd: $e');
    }
  }
​
  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }
​
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2459A6),
      body: SafeArea(
        child: Column(
          children: [
            // Toàn bộ giao diện app "Việc của tôi" từ assets/index.html
            Expanded(
              child: WebViewWidget(controller: _webController),
            ),
​
            // Thanh AdMob Banner thật đặt gọn phía dưới, không che nút bấm
            if (_isBannerReady && _bannerAd != null)
              Container(
                color: const Color(0xFFF1F5F9),
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                alignment: Alignment.center,
                child: AdWidget(ad: _bannerAd!),
              ),
          ],
        ),
      ),
    );
  }
}
