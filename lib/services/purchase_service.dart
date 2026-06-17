import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// IDs dos produtos cadastrados no Google Play Console.
class ProductIds {
  static const String noAds = 'no_ads';
  static const String premiumThemes = 'premium_themes';

  static const Set<String> all = {noAds, premiumThemes};
}

/// Resultado de uma tentativa de compra.
enum PurchaseResult { success, canceled, pending, error, unavailable }

/// Serviço isolado para lógica de compras (in_app_purchase).
///
/// Produtos não-consumíveis, sem assinatura. Persiste flags localmente.
class PurchaseService extends ChangeNotifier {
  PurchaseService._();
  static final PurchaseService instance = PurchaseService._();

  static const _kNoAds = 'purchase_no_ads';
  static const _kPremiumThemes = 'purchase_premium_themes';

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  bool _available = false;
  bool _processing = false;
  List<ProductDetails> _products = [];

  bool _hasNoAds = false;
  bool _hasPremiumThemes = false;

  bool get isAvailable => _available;
  bool get isProcessing => _processing;
  List<ProductDetails> get products => _products;

  bool get hasNoAds => _hasNoAds;
  bool get hasPremiumThemes => _hasPremiumThemes;

  /// Callback opcional acionado quando "no_ads" é desbloqueado.
  void Function()? onNoAdsUnlocked;

  ProductDetails? productById(String id) {
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _hasNoAds = prefs.getBool(_kNoAds) ?? false;
    _hasPremiumThemes = prefs.getBool(_kPremiumThemes) ?? false;

    // Na web (modo preview) não há loja de compras.
    if (kIsWeb) {
      _available = false;
      notifyListeners();
      return;
    }

    _available = await _iap.isAvailable();
    if (!_available) {
      notifyListeners();
      return;
    }

    _subscription = _iap.purchaseStream.listen(
      _onPurchaseUpdated,
      onError: (Object e) => debugPrint('Purchase stream error: $e'),
    );

    await _loadProducts();
    notifyListeners();
  }

  Future<void> _loadProducts() async {
    final response = await _iap.queryProductDetails(ProductIds.all);
    _products = response.productDetails;
    if (response.error != null) {
      debugPrint('queryProductDetails error: ${response.error}');
    }
  }

  /// Inicia a compra de um produto não-consumível.
  Future<PurchaseResult> buy(String productId) async {
    if (!_available) return PurchaseResult.unavailable;
    final product = productById(productId);
    if (product == null) return PurchaseResult.unavailable;

    _setProcessing(true);
    try {
      final param = PurchaseParam(productDetails: product);
      final started = await _iap.buyNonConsumable(purchaseParam: param);
      if (!started) {
        _setProcessing(false);
        return PurchaseResult.error;
      }
      // Resultado final chega via purchaseStream.
      return PurchaseResult.pending;
    } catch (e) {
      debugPrint('buy error: $e');
      _setProcessing(false);
      return PurchaseResult.error;
    }
  }

  /// Restaura compras anteriores (exigência do Google Play).
  Future<void> restorePurchases() async {
    if (!_available) return;
    _setProcessing(true);
    await _iap.restorePurchases();
    // Stream emite os itens restaurados; encerramos o loading após pequeno delay.
    Future.delayed(const Duration(seconds: 3), () => _setProcessing(false));
  }

  Future<void> _onPurchaseUpdated(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _setProcessing(true);
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _deliverProduct(purchase.productID);
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          _setProcessing(false);
          break;
        case PurchaseStatus.error:
          debugPrint('Purchase error: ${purchase.error}');
          _setProcessing(false);
          break;
        case PurchaseStatus.canceled:
          _setProcessing(false);
          break;
      }
    }
  }

  Future<void> _deliverProduct(String productId) async {
    final prefs = await SharedPreferences.getInstance();
    if (productId == ProductIds.noAds) {
      _hasNoAds = true;
      await prefs.setBool(_kNoAds, true);
      onNoAdsUnlocked?.call();
    } else if (productId == ProductIds.premiumThemes) {
      _hasPremiumThemes = true;
      await prefs.setBool(_kPremiumThemes, true);
    }
    notifyListeners();
  }

  void _setProcessing(bool value) {
    if (_processing == value) return;
    _processing = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
