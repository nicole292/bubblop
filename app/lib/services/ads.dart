import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../dev/shot_driver.dart';

/// AdMob ad units. Until the studio's own units exist these are Google's
/// test units, which always fill and never pay. Real ones are passed at
/// build time, e.g.
///   --dart-define=ADMOB_ANDROID_REWARDED=ca-app-pub-xxxx/yyyy
/// (the app IDs live in AndroidManifest.xml and ios/Runner/Info.plist).
/// See docs/ads.md.
abstract final class AdUnits {
  static const _androidBanner = String.fromEnvironment('ADMOB_ANDROID_BANNER', defaultValue: 'ca-app-pub-3940256099942544/9214589741');
  static const _androidInterstitial = String.fromEnvironment('ADMOB_ANDROID_INTERSTITIAL', defaultValue: 'ca-app-pub-3940256099942544/1033173712');
  static const _androidRewarded = String.fromEnvironment('ADMOB_ANDROID_REWARDED', defaultValue: 'ca-app-pub-3940256099942544/5224354917');
  static const _iosBanner = String.fromEnvironment('ADMOB_IOS_BANNER', defaultValue: 'ca-app-pub-3940256099942544/2435281174');
  static const _iosInterstitial = String.fromEnvironment('ADMOB_IOS_INTERSTITIAL', defaultValue: 'ca-app-pub-3940256099942544/4411468910');
  static const _iosRewarded = String.fromEnvironment('ADMOB_IOS_REWARDED', defaultValue: 'ca-app-pub-3940256099942544/1712485313');

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;
  static String get banner => _ios ? _iosBanner : _androidBanner;
  static String get interstitial => _ios ? _iosInterstitial : _androidInterstitial;
  static String get rewarded => _ios ? _iosRewarded : _androidRewarded;
}

/// Ads, on Android and iOS only (Windows, web and screenshot runs have
/// none, and every rewarded button hides itself there).
///
/// * Rewarded videos the player chooses to watch: +5 drops after running
///   out, double coins after a win, free coins in the shop.
/// * A full-screen ad now and then between rounds: after every 3–5
///   finished rounds, never in the first [freeLevels] levels, never twice
///   within [minGap], and not right after a rewarded video.
/// * A small banner at the bottom of the home screen and the level map.
///
/// Ads are family-safe (rated G). Where the law asks for consent (EU, UK…)
/// Google's consent form shows first, and Settings has "Privacy choices".
class Ads extends ChangeNotifier {
  Ads._();

  static final instance = Ads._();

  /// No interstitials before this level.
  static const freeLevels = 10;

  /// Shortest time between two interstitials.
  static const minGap = Duration(seconds: 90);

  /// Coins for a free-coins video, and how many a day.
  static const freeCoins = 40;
  static const freeCoinsPerDay = 5;

  static bool get supported =>
      !kIsWeb && !DevPhone.enabled && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  bool _canRequest = false;
  bool _privacyOptions = false;
  RewardedAd? _rewarded;
  InterstitialAd? _interstitial;
  SharedPreferences? _prefs;
  bool _showing = false;

  /// Called with true when a full-screen ad opens and false when it closes
  /// (the game quiets its music).
  ValueChanged<bool>? onFullScreen;

  final _random = math.Random();
  int _roundsSinceAd = 0;
  late int _roundsBetween = _nextGap();
  DateTime _lastFullScreen = DateTime.fromMillisecondsSinceEpoch(0);

  int _nextGap() => 3 + _random.nextInt(3);

  /// Ads may be shown (supported here, consent sorted out).
  bool get ready => supported && _canRequest;

  /// A rewarded video is loaded and can be shown right now.
  bool get rewardedReady => ready && _rewarded != null && !_showing;

  /// Settings should offer "Privacy choices" (where the law asks for it).
  bool get privacyOptionsRequired => _privacyOptions;

  /// Asks for consent where needed, then starts the SDK and loads ads.
  /// Never throws and never holds up the game.
  Future<void> init() async {
    if (!supported) return;
    try {
      _prefs = await SharedPreferences.getInstance();
      final info = ConsentInformation.instance;
      final updated = Completer<void>();
      info.requestConsentInfoUpdate(ConsentRequestParameters(), () => updated.complete(), (e) {
        debugPrint('Ads: consent update failed: ${e.message}');
        updated.complete();
      });
      await updated.future;
      final shown = Completer<void>();
      await ConsentForm.loadAndShowConsentFormIfRequired((e) {
        if (e != null) debugPrint('Ads: consent form: ${e.message}');
        shown.complete();
      });
      await shown.future;
      _privacyOptions = await info.getPrivacyOptionsRequirementStatus() == PrivacyOptionsRequirementStatus.required;
      _canRequest = await info.canRequestAds();
      if (!_canRequest) {
        notifyListeners();
        return;
      }
      await MobileAds.instance.initialize();
      await MobileAds.instance.updateRequestConfiguration(RequestConfiguration(maxAdContentRating: MaxAdContentRating.g));
      _loadRewarded();
      _loadInterstitial();
      notifyListeners();
    } catch (e) {
      debugPrint('Ads unavailable: $e');
    }
  }

  /// Google's form to change ad consent.
  Future<void> showPrivacyOptions() async {
    if (!supported) return;
    final done = Completer<void>();
    await ConsentForm.showPrivacyOptionsForm((e) => done.complete());
    await done.future;
    final could = _canRequest;
    _canRequest = await ConsentInformation.instance.canRequestAds();
    if (_canRequest && !could) {
      await MobileAds.instance.initialize();
      _loadRewarded();
      _loadInterstitial();
    }
    notifyListeners();
  }

  void _loadRewarded() {
    if (!ready || _rewarded != null) return;
    RewardedAd.load(
      adUnitId: AdUnits.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          notifyListeners();
        },
        onAdFailedToLoad: (e) {
          debugPrint('Ads: rewarded failed to load: ${e.message}');
          Future.delayed(const Duration(seconds: 30), _loadRewarded);
        },
      ),
    );
  }

  void _loadInterstitial() {
    if (!ready || _interstitial != null) return;
    InterstitialAd.load(
      adUnitId: AdUnits.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (e) {
          debugPrint('Ads: interstitial failed to load: ${e.message}');
          Future.delayed(const Duration(seconds: 60), _loadInterstitial);
        },
      ),
    );
  }

  void _setShowing(bool showing) {
    _showing = showing;
    onFullScreen?.call(showing);
    notifyListeners();
  }

  /// Shows a rewarded video. True if the player watched it to the end (and
  /// should get the reward).
  Future<bool> showRewarded() async {
    final ad = _rewarded;
    if (!rewardedReady || ad == null) return false;
    _rewarded = null;
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => _setShowing(true),
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _setShowing(false);
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        ad.dispose();
        _setShowing(false);
        if (!done.isCompleted) done.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    final result = await done.future;
    // A video counts as this stretch's ad: no full-screen one right after.
    _roundsSinceAd = 0;
    _lastFullScreen = DateTime.now();
    _loadRewarded();
    return result;
  }

  /// Call when the player leaves a finished round. Every 3–5 rounds (from
  /// level [freeLevels] on) this shows a full-screen ad first; [then]
  /// runs once it's closed, or straight away.
  void roundFinished({required int level, required VoidCallback then}) {
    _roundsSinceAd++;
    final ad = _interstitial;
    final due = _roundsSinceAd >= _roundsBetween &&
        level > freeLevels &&
        DateTime.now().difference(_lastFullScreen) >= minGap;
    if (!ready || ad == null || !due || _showing) {
      then();
      return;
    }
    _interstitial = null;
    _roundsSinceAd = 0;
    _roundsBetween = _nextGap();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => _setShowing(true),
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _lastFullScreen = DateTime.now();
        _setShowing(false);
        _loadInterstitial();
        then();
      },
      onAdFailedToShowFullScreenContent: (ad, e) {
        ad.dispose();
        _setShowing(false);
        _loadInterstitial();
        then();
      },
    );
    ad.show();
  }

  // --- Free coins in the shop -------------------------------------------

  static int _today() {
    final now = DateTime.now();
    return DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  }

  /// Free-coin videos left today.
  int get freeCoinsLeft {
    final prefs = _prefs;
    if (prefs == null) return freeCoinsPerDay;
    if (prefs.getInt('ads.freeCoinsDay') != _today()) return freeCoinsPerDay;
    return math.max(0, freeCoinsPerDay - (prefs.getInt('ads.freeCoinsUsed') ?? 0));
  }

  /// Plays a free-coins video. True if it was watched (give [freeCoins]).
  Future<bool> watchForFreeCoins() async {
    if (freeCoinsLeft <= 0) return false;
    if (!await showRewarded()) return false;
    final prefs = _prefs;
    if (prefs != null) {
      final day = _today();
      final used = prefs.getInt('ads.freeCoinsDay') == day ? (prefs.getInt('ads.freeCoinsUsed') ?? 0) : 0;
      await prefs.setInt('ads.freeCoinsDay', day);
      await prefs.setInt('ads.freeCoinsUsed', used + 1);
    }
    notifyListeners();
    return true;
  }
}

/// A small banner ad along the bottom, with the bottom safe area under it.
/// Takes no room at all when there's no ad (Windows, web, no consent, not
/// loaded yet).
class AdBanner extends StatefulWidget {
  const AdBanner({super.key});

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  int? _width;

  @override
  void initState() {
    super.initState();
    Ads.instance.addListener(_changed);
  }

  @override
  void dispose() {
    Ads.instance.removeListener(_changed);
    _ad?.dispose();
    super.dispose();
  }

  void _changed() {
    if (_ad == null && _width != null) _load(_width!);
  }

  Future<void> _load(int width) async {
    if (!Ads.instance.ready || _ad != null) return;
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSizeWithOrientation(Orientation.portrait, width);
    if (!mounted || size == null || _ad != null) return;
    final ad = BannerAd(
      adUnitId: AdUnits.banner,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, e) {
          ad.dispose();
          if (mounted) setState(() => _ad = null);
        },
      ),
    );
    _ad = ad;
    await ad.load();
  }

  @override
  Widget build(BuildContext context) {
    if (!Ads.supported) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth.isFinite ? box.maxWidth.truncate() : MediaQuery.sizeOf(context).width.truncate();
      if (_width == null) {
        _width = width;
        WidgetsBinding.instance.addPostFrameCallback((_) => _load(width));
      }
      final ad = _ad;
      if (ad == null || !_loaded) return const SizedBox.shrink();
      return Container(
        color: Colors.white,
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        alignment: Alignment.center,
        child: SizedBox(width: ad.size.width.toDouble(), height: ad.size.height.toDouble(), child: AdWidget(ad: ad)),
      );
    });
  }
}

/// A page with a banner along the bottom. While the banner shows, the page
/// no longer pads for the bottom safe area (the banner does).
class WithAdBanner extends StatelessWidget {
  const WithAdBanner({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!Ads.supported) return child;
    return Column(
      children: [
        Expanded(child: child),
        const AdBanner(),
      ],
    );
  }
}
