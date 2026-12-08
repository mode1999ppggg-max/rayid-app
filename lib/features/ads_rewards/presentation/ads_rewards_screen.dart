
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../core/localization/app_strings.dart';
import '../data/ad_reward_service.dart';

class AdsRewardsScreen extends StatefulWidget {
  final String lang;

  const AdsRewardsScreen({
    super.key,
    required this.lang,
  });

  @override
  State<AdsRewardsScreen> createState() => _AdsRewardsScreenState();
}

class _AdsRewardsScreenState extends State<AdsRewardsScreen>
    with WidgetsBindingObserver {
  static const String _testAdUnitId =
      'ca-app-pub-8228503341286180/5998341138';

  bool _isLoading = false;
  bool _statusLoading = true;
  bool _statusError = false;
  bool _cooldownActive = false;

  int _remainingAds = 5;
  int _remainingSeconds = 0;

  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cooldownTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
    }
  }

  Future<bool> _refreshStatus() async {
    if (!mounted) return false;

    setState(() {
      _statusLoading = true;
      _statusError = false;
    });

    try {
      final data = await AdRewardService.getStatus();

      final remainingAds = data['remainingAds'];
      final cooldownActive = data['cooldownActive'];
      final remainingSeconds = data['remainingSeconds'];

      if (remainingAds is! num ||
          cooldownActive is! bool ||
          remainingSeconds is! num) {
        throw Exception('بيانات حالة الإعلانات غير صالحة');
      }

      if (!mounted) return false;

      _cooldownTimer?.cancel();

      setState(() {
        _remainingAds = remainingAds.toInt().clamp(0, 5);
        _cooldownActive = cooldownActive;
        _remainingSeconds = remainingSeconds.toInt().clamp(0, 86400);
        _statusLoading = false;
      });

      if (_cooldownActive && _remainingSeconds > 0) {
        _startCooldownTimer();
      }

      return true;
    } catch (error) {
      if (!mounted) return false;

      setState(() {
        _statusLoading = false;
        _statusError = true;
      });

      return false;
    }
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();

    _cooldownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_remainingSeconds <= 1) {
          timer.cancel();

          setState(() {
            _remainingSeconds = 0;
          });

          _refreshStatus();
          return;
        }

        setState(() {
          _remainingSeconds--;
        });
      },
    );
  }

  String _formatRemainingTime() {
    final hours = _remainingSeconds ~/ 3600;
    final minutes = (_remainingSeconds % 3600) ~/ 60;
    final seconds = _remainingSeconds % 60;

    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  Future<RewardedAd> _loadRewardedAd() {
    final completer = Completer<RewardedAd>();

    RewardedAd.load(
      adUnitId: _testAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (!completer.isCompleted) {
            completer.complete(ad);
          }
        },
        onAdFailedToLoad: (error) {
          if (!completer.isCompleted) {
            completer.completeError(
              Exception(error.message),
            );
          }
        },
      ),
    );

    return completer.future;
  }

  Future<void> _watchAd() async {
    if (_isLoading || _statusLoading || _statusError) return;

    setState(() {
      _isLoading = true;
    });

    RewardedAd? ad;

    try {
      final statusLoaded = await _refreshStatus();

      if (!statusLoaded) {
        throw Exception('تعذر التحقق من حالة الإعلانات');
      }

      if (_cooldownActive || _remainingAds <= 0) {
        _finishWatching();

        _showMessage(
          widget.lang == 'ar'
              ? 'اكتمل حد الإعلانات. انتظر انتهاء 24 ساعة.'
              : 'Ad limit reached. Wait for the 24-hour cooldown.',
        );
        return;
      }

      final customData =
          await AdRewardService.createChallenge();

      ad = await _loadRewardedAd();

      await ad.setServerSideOptions(
        ServerSideVerificationOptions(
          customData: customData,
        ),
      );

      bool rewardEarned = false;

      ad.fullScreenContentCallback =
          FullScreenContentCallback<RewardedAd>(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _finishWatching();

          if (mounted) {
            _showMessage(
              rewardEarned
                  ? (widget.lang == 'ar'
                      ? 'اكتملت المشاهدة. ننتظر تحقق الخادم من المكافأة.'
                      : 'Ad completed. Waiting for server verification.')
                  : (widget.lang == 'ar'
                      ? 'لم تكتمل مشاهدة الإعلان.'
                      : 'The ad was not completed.'),
            );

            Future.delayed(
              const Duration(seconds: 3),
              () {
                if (mounted) {
                  _refreshStatus();
                }
              },
            );
          }
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _finishWatching();

          if (mounted) {
            _showMessage(
              widget.lang == 'ar'
                  ? 'تعذر عرض الإعلان.'
                  : 'Failed to show the ad.',
            );
          }
        },
      );

      await ad.show(
        onUserEarnedReward: (ad, reward) {
          rewardEarned = true;
        },
      );
    } catch (error) {
      ad?.dispose();
      _finishWatching();

      if (mounted) {
        _showMessage(
          error.toString().replaceFirst('Exception: ', ''),
        );
        _refreshStatus();
      }
    }
  }

  void _finishWatching() {
    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.get(widget.lang, 'adsRewardsCenter'),
        ),
        backgroundColor: const Color(0xff090711),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildAdTile(
            widget.lang == 'ar' ? 'نقاط مجانية' : 'Free Points',
          ),
        ],
      ),
    );
  }

  Widget _buildAdTile(String title) {
    final rewardText = widget.lang == 'ar'
        ? '+4 نقطة مجانية'
        : '+4 Free Points';

    final statusText = _statusLoading
        ? (widget.lang == 'ar'
            ? 'جارٍ التحقق من حالة الإعلانات...'
            : 'Checking ad status...')
        : _statusError
            ? (widget.lang == 'ar'
                ? 'تعذر التحقق من حالة الإعلانات'
                : 'Could not verify ad status')
            : _cooldownActive
                ? (widget.lang == 'ar'
                    ? 'انتهى الحد. يتبقى ${_formatRemainingTime()}'
                    : 'Limit reached. Remaining: ${_formatRemainingTime()}')
                : (widget.lang == 'ar'
                    ? 'الإعلانات المتبقية: $_remainingAds من 5'
                    : 'Ads remaining: $_remainingAds of 5');

    final buttonDisabled = _isLoading ||
        _statusLoading ||
        _cooldownActive ||
        _remainingAds <= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xff171225),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  rewardText,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  statusText,
                  style: TextStyle(
                    color: _statusError
                        ? Colors.redAccent
                        : _cooldownActive
                            ? const Color(0xffFFD166)
                            : Colors.white70,
                    fontSize: 11,
                  ),
                ),
                if (_statusError)
                  TextButton(
                    onPressed: _statusLoading
                        ? null
                        : _refreshStatus,
                    child: Text(
                      widget.lang == 'ar'
                          ? 'إعادة المحاولة'
                          : 'Retry',
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xffFFD166),
              foregroundColor: Colors.black,
              disabledBackgroundColor: Colors.grey.shade700,
              disabledForegroundColor: Colors.white70,
            ),
            onPressed: buttonDisabled
                ? null
                : _watchAd,
            child: Text(
              _statusLoading
                  ? (widget.lang == 'ar' ? 'تحقق...' : 'Checking...')
                  : _statusError
                      ? (widget.lang == 'ar' ? 'مغلق' : 'Unavailable')
                      : _cooldownActive || _remainingAds <= 0
                          ? (widget.lang == 'ar' ? 'مغلق' : 'Locked')
                          : _isLoading
                              ? (widget.lang == 'ar'
                                  ? 'انتظر...'
                                  : 'Please wait...')
                              : AppStrings.get(widget.lang, 'watchNow'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
