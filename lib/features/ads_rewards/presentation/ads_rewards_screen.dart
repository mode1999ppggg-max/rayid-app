
import 'dart:async';

import 'package:flutter/material.dart';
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

class _AdsRewardsScreenState extends State<AdsRewardsScreen> {
    static const String _testAdUnitId =
      'ca-app-pub-8228503341286180/5998341138';

  bool _isLoading = false;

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
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    RewardedAd? ad;

    try {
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
            AppStrings.get(widget.lang, 'unlimitedAd'),
          ),
          _buildAdTile(
            AppStrings.get(widget.lang, 'featuredAd'),
          ),
        ],
      ),
    );
  }

  Widget _buildAdTile(String title) {
    final rewardText = widget.lang == 'ar'
        ? '+4 نقطة مجانية'
        : '+4 Free Points';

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
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xffFFD166),
              foregroundColor: Colors.black,
            ),
            onPressed: _isLoading ? null : _watchAd,
            child: Text(
              _isLoading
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
