import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'collection_entry.dart';
import 'collection_store.dart';
import 'wardrobe.dart';

class Vault extends LocalStorage {
  static const storage = FlutterSecureStorage();
  @override
  Future<void> initialize() async {}
  @override
  Future<String?> accessToken() => storage.read(key: 'scent.session');
  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;
  @override
  Future<void> persistSession(String persistSessionString) =>
      storage.write(key: 'scent.session', value: persistSessionString);
  @override
  Future<void> removePersistedSession() => storage.delete(key: 'scent.session');
}

enum Payment { idle, pending, unavailable, canceled, error, linked, complete }

class Cloud extends ChangeNotifier {
  Cloud(this.local);
  final LocalCollection local;
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const site = String.fromEnvironment('SCENT_SITE');
  static const productId = String.fromEnvironment(
    'SCENT_PRODUCT',
    defaultValue: 'scent_cue_pro',
  );
  static const pricing = bool.fromEnvironment('SCENT_OFFERS');
  static bool get hasSite {
    final address = Uri.tryParse(site);
    return address != null &&
        address.scheme == 'https' &&
        address.host.isNotEmpty;
  }

  static bool get selling =>
      const bool.fromEnvironment('SCENT_SALES') && hasSite;
  SupabaseClient? _api;
  SupabaseClient get api => _api!;
  bool get enabled => _api != null;
  User? get user => _api?.auth.currentUser;
  bool get account => user != null && !user!.isAnonymous;
  bool get syncing => account && local.profile == user?.id;
  String get platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
  bool get native =>
      !kIsWeb &&
      [
        TargetPlatform.iOS,
        TargetPlatform.android,
      ].contains(defaultTargetPlatform);
  bool _active = false;
  String? _owner;
  int validUntil = 0;
  bool get pro =>
      _active &&
      _owner != null &&
      _owner == user?.id &&
      DateTime.now().millisecondsSinceEpoch < validUntil;
  ProductDetails? product;
  Payment payment = Payment.idle;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  String? _link;
  bool working = false;
  int revision = 0;
  bool pending = false;
  int conflicts = 0;
  StreamSubscription<RemoteMessage>? _opened;
  StreamSubscription<String>? _renew;
  StreamSubscription<AuthState>? _auth;
  final reset = ValueNotifier<int>(0);
  final eventId = ValueNotifier<String?>(null);
  Future<void> initializePush() async {
    if (!native ||
        !enabled ||
        !pricing ||
        !const bool.fromEnvironment('SCENT_PUSH')) {
      return;
    }
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: String.fromEnvironment('SCENT_FIREBASE_KEY'),
          appId: String.fromEnvironment('SCENT_FIREBASE_APP'),
          messagingSenderId: String.fromEnvironment('SCENT_FIREBASE_SENDER'),
          projectId: String.fromEnvironment('SCENT_FIREBASE_PROJECT'),
        ),
      );
    }
    void open(RemoteMessage? message) {
      if (message?.data['type'] == 'priceAlert') {
        eventId.value = message?.data['eventId'];
      }
    }

    final messaging = FirebaseMessaging.instance;
    if (_opened == null) {
      _opened = FirebaseMessaging.onMessageOpenedApp.listen(open);
      open(await messaging.getInitialMessage());
    }
    _renew ??= messaging.onRegistered.listen((token) async {
      final id = user?.id;
      if (id == null) return;
      try {
        final key = 'device.$id';
        final old = await Vault.storage.read(key: key);
        if (old == null || old == token || user?.id != id) return;
        final language = await Vault.storage.read(key: 'locale.$id') ?? 'en';
        if (user?.id != id) return;
        await api.rpc(
          'set_push_device',
          params: {'p_token': token, 'p_locale': language, 'p_active': true},
        );
        await api.rpc(
          'set_push_device',
          params: {'p_token': old, 'p_locale': language, 'p_active': false},
        );
        await Vault.storage.write(key: key, value: token);
      } catch (_) {
        /* Retry explicit registration from alerts if offline. */
      }
    });
  }

  Future<void> init() async {
    if (!url.startsWith('https://') || key.isEmpty || !hasSite) return;
    try {
      await Supabase.initialize(
        url: url,
        publishableKey: key,
        authOptions: FlutterAuthClientOptions(
          detectSessionInUri: false,
          localStorage: kIsWeb ? const EmptyLocalStorage() : Vault(),
        ),
      );
      _api = Supabase.instance.client;
      if (account && await local.read('enabled.${user!.id}') == 'yes') {
        local.profile = user!.id;
      }
      _auth = api.auth.onAuthStateChange.listen(
        (state) {
          if (state.event != AuthChangeEvent.signedOut) return;
          _active = false;
          _link = null;
          pending = false;
          eventId.value = null;
          if (local.profile != 'guest') {
            local.profile = 'guest';
            reset.value++;
          }
          notifyListeners();
        },
        onError: (Object _) {
          pending = syncing;
          notifyListeners();
        },
      );
      if (native) {
        final id = user?.id;
        if (id != null) {
          final expiry = await Vault.storage.read(key: 'pro.$id');
          validUntil = int.tryParse(expiry ?? '') ?? 0;
          _active = validUntil > DateTime.now().millisecondsSinceEpoch;
          _owner = id;
        }
        _subscription = InAppPurchase.instance.purchaseStream.listen((
          list,
        ) async {
          for (final purchase in list) {
            await _verify(purchase);
          }
        }, onError: (_) => _mark(Payment.error));
        unawaited(loadStore());
      }
      unawaited(refresh());
      if (native &&
          user != null &&
          await Vault.storage.read(key: 'device.${user!.id}') != null) {
        unawaited(initializePush().catchError((Object _) {}));
      }
    } catch (_) {
      payment = Payment.unavailable;
    }
  }

  Future<void> refresh() async {
    final id = user?.id;
    if (id == null) return;
    try {
      final result = await api.rpc('get_pro', params: {'p_platform': platform});
      if (user?.id == id) await _grant(id, result['active'] == true);
    } catch (_) {
      /* Last verified entitlement expires after 72 hours offline. */
    }
  }

  Future<void> _grant(String id, bool value) async {
    validUntil = value
        ? DateTime.now().add(const Duration(hours: 72)).millisecondsSinceEpoch
        : 0;
    _active = value;
    _owner = id;
    if (native) {
      await Vault.storage.write(
        key: 'pro.$id',
        value: value
            ? DateTime.now()
                  .add(const Duration(hours: 72))
                  .millisecondsSinceEpoch
                  .toString()
            : '0',
      );
    }
    notifyListeners();
  }

  void _mark(Payment state) {
    payment = state;
    notifyListeners();
  }

  Future<void> loadStore() async {
    if (!native || !enabled) return;
    try {
      final iap = InAppPurchase.instance;
      if (!await iap.isAvailable()) return _mark(Payment.unavailable);
      final result = await iap.queryProductDetails({productId});
      product = result.productDetails
          .where((p) => p.id == productId)
          .firstOrNull;
      _mark(product == null ? Payment.unavailable : Payment.idle);
    } catch (_) {
      _mark(Payment.unavailable);
    }
  }

  Future<void> guest() async {
    if (user == null) await api.auth.signInAnonymously();
  }

  Future<void> purchase({required bool restore, required bool link}) async {
    if (!enabled || !native || payment == Payment.pending) return;
    _mark(Payment.pending);
    try {
      await guest();
      _link = account && link ? user!.id : null;
      if (restore) {
        await InAppPurchase.instance.restorePurchases();
        if (payment == Payment.pending) _mark(Payment.idle);
      } else if (!selling ||
          product == null ||
          !await InAppPurchase.instance.buyNonConsumable(
            purchaseParam: PurchaseParam(productDetails: product!),
          )) {
        _mark(Payment.unavailable);
      }
    } catch (_) {
      _mark(Payment.error);
    }
  }

  Future<void> _verify(PurchaseDetails p) async {
    if (p.productID != productId) return;
    if (p.status == PurchaseStatus.pending) return _mark(Payment.pending);
    if (p.status == PurchaseStatus.canceled) return _mark(Payment.canceled);
    if (p.status == PurchaseStatus.error) return _mark(Payment.error);
    try {
      await guest();
      final id = user!.id;
      if (account && id != _link) return _mark(Payment.linked);
      final result = await api.functions.invoke(
        'store-purchase',
        body: {
          'platform': platform,
          'proof': p.verificationData.serverVerificationData,
          'link': id == _link,
        },
      );
      if (result.data['active'] != true || id != user?.id) {
        return _mark(Payment.error);
      }
      await _grant(id, true);
      if (platform == 'ios' && p.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(p);
      }
      _mark(Payment.complete);
    } on FunctionException catch (e) {
      _mark(
        e.details.toString().contains('purchase_already_linked')
            ? Payment.linked
            : Payment.error,
      );
    } catch (_) {
      _mark(Payment.error);
    }
  }

  Future<List<CollectionEntry>> sync({
    required Future<bool?> Function(int, int, int) confirm,
  }) async {
    if (!account || working) throw StateError('sync');
    working = true;
    final id = user!.id;
    final before = revision;
    try {
      if (local.profile != 'guest' && local.profile != id) {
        throw StateError('account changed');
      }
      final guest = local.profile == 'guest';
      final data = await local.load();
      // Recover edits left behind by a session expiry only for this account.
      final hasCache = guest && await local.read('enabled.$id') == 'yes';
      final cached = hasCache
          ? restore((await local.read(id))!)
          : <CollectionEntry>[];
      final personal = data.where((e) => !e.example).toList();
      final base = await local.read('base.$id');
      final remote = await api.rpc('get_collection');
      final theirs = validateEntries(remote['entries']);
      final previous = base == null || (!syncing && !hasCache)
          ? <CollectionEntry>[]
          : validateEntries(jsonDecode(base)['entries']);
      final recovered = hasCache ? reconcile(previous, cached, theirs) : null;
      final merge = recovered == null
          ? reconcile(previous, personal, theirs)
          : reconcile([], personal, recovered.entries);
      final totalConflicts = merge.conflicts + (recovered?.conflicts ?? 0);
      if (!syncing || merge.conflicts > 0) {
        final choice = await confirm(
          personal.length + cached.length,
          theirs.length,
          totalConflicts,
        );
        if (choice != true) {
          pending = syncing;
          return data;
        }
      }
      if (user?.id != id || before != revision) throw StateError('stale');
      final result = await api.rpc(
        'sync_collection',
        params: {
          'p_version': remote['version'],
          'p_entries': merge.entries.map((e) => e.toJson()).toList(),
        },
      );
      if (result['applied'] != true || user?.id != id || before != revision) {
        throw StateError('conflict');
      }
      final rows = validateEntries(result['entries']);
      final encoded = backup(rows);
      await local.acceptSync(id, encoded);
      conflicts = totalConflicts;
      pending = false;
      return rows;
    } finally {
      working = false;
      notifyListeners();
    }
  }

  Future<void> detachGuestDevice() async {
    if (!native || user == null || account) return;
    final id = user!.id;
    final token = await Vault.storage.read(key: 'device.$id');
    if (token == null) return;
    await api.rpc(
      'set_push_device',
      params: {'p_token': token, 'p_locale': 'en', 'p_active': false},
    );
    await Vault.storage.delete(key: 'device.$id');
    await Vault.storage.delete(key: 'locale.$id');
  }

  Future<void> disconnect({bool delete = false}) async {
    final id = user!.id;
    if (working) throw StateError('busy');
    if (delete) {
      final response = await api.functions.invoke(
        'delete-account',
        body: {'confirmation': 'delete'},
      );
      if (response.data['deleted'] != true) throw StateError('delete');
    } else if (syncing &&
        (pending || await local.read(id) != await local.read('base.$id'))) {
      throw StateError('pending sync');
    }
    if (native) {
      final token = await Vault.storage.read(key: 'device.$id');
      if (token != null) {
        if (!delete) {
          await api.rpc(
            'set_push_device',
            params: {'p_token': token, 'p_locale': 'en', 'p_active': false},
          );
        }
        await Vault.storage.delete(key: 'device.$id');
      }
    }
    await local.clear(id);
    await api.auth.signOut(scope: SignOutScope.local);
    if (native) await Vault.storage.delete(key: 'pro.$id');
    local.profile = 'guest';
    _link = null;
    _active = false;
    pending = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _auth?.cancel();
    reset.dispose();
    _renew?.cancel();
    _opened?.cancel();
    eventId.dispose();
    _subscription?.cancel();
    super.dispose();
  }
}
