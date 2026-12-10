import 'dart:async';
import 'dart:io';

import 'package:blood_synergy_app/helpers/AppPreference.dart';
import 'package:blood_synergy_app/network_helpers/serverSettings.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

/// The product ID must be created with the same spelling in both stores.
const monthlySubscriptionId = 'blood_synergy_monthly';

bool hasActiveEntitlement(Map<String, dynamic>? data, DateTime now) {
  final expiresAt = DateTime.tryParse('${data?['expires_at'] ?? ''}');
  return data?['active'] == true &&
      expiresAt != null &&
      expiresAt.isAfter(now.toUtc());
}

class SubscriptionService extends ChangeNotifier {
  SubscriptionService._();

  static final instance = SubscriptionService._();
  final _store = InAppPurchase.instance;
  final _http = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 20),
  ));
  StreamSubscription<List<PurchaseDetails>>? _purchaseUpdates;
  Timer? _expiryTimer;

  bool active = false;
  bool loading = false;
  bool purchasing = false;
  bool storeAvailable = false;
  bool backendAvailable = false;
  bool hasTrialOffer = false;
  String? error;
  ProductDetails? product;
  String? recurringPrice;
  String? _accountToken;

  void start() {
    _purchaseUpdates ??= _store.purchaseStream.listen(
      _onPurchases,
      onError: (Object failure) {
        purchasing = false;
        error = 'The store could not complete the purchase. Please try again.';
        notifyListeners();
      },
    );
  }

  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final token = await UserPref.getUserToken();
      if (token == null || token.isEmpty) {
        active = false;
        backendAvailable = false;
        _accountToken = null;
        error = 'Sign in to manage your subscription.';
        return;
      }
      if (_accountToken != token) {
        active = false;
        _accountToken = token;
      }
      final response = await _http.get<Map<String, dynamic>>(
        '${ServerSettings.baseURL}customer/subscription/status',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final data = response.data;
      backendAvailable = true;
      _setEntitlement(data);
      if (!active) await _loadProduct();
    } catch (_) {
      active = false;
      _expiryTimer?.cancel();
      backendAvailable = false;
      error = 'Subscription status is unavailable. Please try again.';
      await _loadProduct();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadProduct() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      storeAvailable = await _store.isAvailable();
      if (!storeAvailable) return;
      final response =
          await _store.queryProductDetails({monthlySubscriptionId});
      if (response.error != null) throw StateError(response.error!.message);
      final products = response.productDetails
          .where((item) => item.id == monthlySubscriptionId)
          .toList();
      product = null;
      recurringPrice = null;
      hasTrialOffer = false;
      if (products.isEmpty) return;

      if (Platform.isAndroid) {
        for (final candidate
            in products.whereType<GooglePlayProductDetails>()) {
          final index = candidate.subscriptionIndex;
          if (index == null) continue;
          final offer =
              candidate.productDetails.subscriptionOfferDetails![index];
          final phases = offer.pricingPhases;
          final monthly = phases.where((phase) =>
              phase.billingPeriod == 'P1M' && phase.priceAmountMicros > 0);
          if (monthly.isEmpty) continue;
          final trial = phases.any((phase) =>
              phase.priceAmountMicros == 0 &&
              (phase.billingPeriod == 'P7D' || phase.billingPeriod == 'P1W'));
          if (product == null || (trial && !hasTrialOffer)) {
            product = candidate;
            recurringPrice = monthly.last.formattedPrice;
            hasTrialOffer = trial;
          }
        }
      } else {
        product = products.first;
        recurringPrice = product!.price;
        final details = product;
        if (details is AppStoreProduct2Details) {
          final subscription = details.sk2Product.subscription;
          final period = subscription?.subscriptionPeriod;
          if (period?.unit != SK2SubscriptionPeriodUnit.month ||
              period?.value != 1) {
            product = null;
            recurringPrice = null;
            return;
          }
          hasTrialOffer =
              subscription?.promotionalOffers.any(
                    (offer) =>
                        offer.type == SK2SubscriptionOfferType.introductory &&
                        offer.paymentMode ==
                            SK2SubscriptionOfferPaymentMode.freeTrial &&
                        ((offer.period.unit == SK2SubscriptionPeriodUnit.week &&
                                offer.period.value == 1) ||
                            (offer.period.unit ==
                                    SK2SubscriptionPeriodUnit.day &&
                                offer.period.value == 7)),
                  ) ??
                  false;
        }
      }
    } catch (_) {
      storeAvailable = false;
      product = null;
      recurringPrice = null;
    }
  }

  Future<void> subscribe() async {
    if (purchasing || product == null || !storeAvailable) return;
    purchasing = true;
    error = null;
    notifyListeners();
    try {
      final started = await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product!),
      );
      if (!started) {
        purchasing = false;
        error = 'The store could not start the purchase.';
      }
    } catch (_) {
      purchasing = false;
      error = 'The store could not start the purchase.';
    }
    notifyListeners();
  }

  Future<void> restore() async {
    error = null;
    purchasing = true;
    notifyListeners();
    try {
      await _store.restorePurchases();
      await refresh();
    } catch (_) {
      error = 'Could not restore purchases. Please try again.';
    } finally {
      purchasing = false;
      notifyListeners();
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> updates) async {
    for (final purchase in updates) {
      if (purchase.productID != monthlySubscriptionId) continue;
      if (purchase.status == PurchaseStatus.pending) {
        purchasing = true;
        notifyListeners();
        continue;
      }
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        try {
          final token = await UserPref.getUserToken();
          if (token == null || token.isEmpty) {
            throw StateError('Sign in required');
          }
          final response = await _http.post<Map<String, dynamic>>(
            '${ServerSettings.baseURL}customer/subscription/verify',
            data: {
              'store': Platform.isIOS ? 'apple' : 'google',
              'product_id': purchase.productID,
              'purchase_id': purchase.purchaseID,
              'verification_data':
                  purchase.verificationData.serverVerificationData,
            },
            options: Options(headers: {'Authorization': 'Bearer $token'}),
          );
          if (!hasActiveEntitlement(response.data, DateTime.now())) {
            throw StateError('No active entitlement');
          }
          _setEntitlement(response.data);
          error = null;
          if (purchase.pendingCompletePurchase) {
            await _store.completePurchase(purchase);
          }
        } catch (_) {
          active = false;
          _expiryTimer?.cancel();
          error =
              'Purchase verification is unavailable. Restore purchases after reconnecting.';
        }
      } else if (purchase.status == PurchaseStatus.error) {
        error = purchase.error?.message ?? 'The purchase failed.';
      }
      purchasing = false;
      notifyListeners();
    }
  }

  void _setEntitlement(Map<String, dynamic>? data) {
    _expiryTimer?.cancel();
    active = hasActiveEntitlement(data, DateTime.now());
    if (!active) return;
    final expiresAt = DateTime.parse(data!['expires_at'] as String);
    _expiryTimer = Timer(expiresAt.difference(DateTime.now()), refresh);
  }
}
