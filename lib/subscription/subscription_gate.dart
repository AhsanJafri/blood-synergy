import 'dart:io';

import 'package:blood_synergy_app/subscription/subscription_service.dart';
import 'package:blood_synergy_app/views/screens/PrivacyPolicyScreen.dart';
import 'package:blood_synergy_app/views/screens/TermsCondition.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class SubscriptionGate extends StatefulWidget {
  const SubscriptionGate({super.key, required this.child});

  final Widget child;

  @override
  State<SubscriptionGate> createState() => _SubscriptionGateState();
}

class _SubscriptionGateState extends State<SubscriptionGate>
    with WidgetsBindingObserver {
  final _subscription = SubscriptionService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscription.refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _subscription.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _subscription,
      builder: (context, _) {
        if (_subscription.loading) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (_subscription.active) return widget.child;
        return _SubscriptionPaywall(subscription: _subscription);
      },
    );
  }
}

class _SubscriptionPaywall extends StatelessWidget {
  const _SubscriptionPaywall({required this.subscription});

  final SubscriptionService subscription;

  Future<void> _manageSubscription() async {
    final uri = Uri.parse(Platform.isIOS
        ? 'https://apps.apple.com/account/subscriptions'
        : 'https://play.google.com/store/account/subscriptions');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final price = subscription.recurringPrice;
    final trial = subscription.hasTrialOffer;
    final canPurchase = subscription.storeAvailable &&
        subscription.product != null &&
        !subscription.purchasing &&
        subscription.backendAvailable;

    return Scaffold(
      appBar: AppBar(title: const Text('Blood Synergy subscription')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Icon(Icons.favorite, size: 56, color: Color(0xFFCF1B21)),
                const SizedBox(height: 20),
                const Text('Unlock Home and Chatbot',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                const Text(
                  'Use the home dashboard and chat about your lab results with the educational chatbot.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                if (price != null) ...[
                  Text(
                    trial
                        ? '7 days free for eligible new subscribers'
                        : 'Monthly subscription',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trial
                        ? 'Then $price per month. Cancel anytime before the trial ends to avoid a charge.'
                        : '$price per month. Cancel anytime.',
                    textAlign: TextAlign.center,
                  ),
                ] else
                  const Text('Subscription pricing is currently unavailable.',
                      textAlign: TextAlign.center),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: canPurchase ? subscription.subscribe : null,
                  child: Text(subscription.purchasing
                      ? 'Processing…'
                      : trial
                          ? 'Start free trial'
                          : 'Subscribe'),
                ),
                TextButton(
                  onPressed:
                      subscription.purchasing ? null : subscription.restore,
                  child: const Text('Restore purchases'),
                ),
                TextButton(
                  onPressed: subscription.refresh,
                  child: const Text('Retry'),
                ),
                if (subscription.error != null) ...[
                  const SizedBox(height: 8),
                  Text(subscription.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 20),
                TextButton(
                  onPressed: _manageSubscription,
                  child: const Text('Manage or cancel subscription'),
                ),
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const Termscondition())),
                      child: const Text('Terms of Use'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const PrivacyPolicyScreen())),
                      child: const Text('Privacy Policy'),
                    ),
                  ],
                ),
                const Text(
                  'Subscriptions renew automatically unless cancelled in your Apple or Google account. The store confirms the final price and trial eligibility before purchase.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
