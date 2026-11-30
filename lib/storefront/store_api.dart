import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;
Json object(Object? value) => value is Map ? Json.from(value) : {};
List<Json> records(Object? value) =>
    value is List ? value.whereType<Map>().map(Json.from).toList() : [];
String field(Json value, String key) => value[key]?.toString() ?? '';
int integer(Object? value) => int.tryParse('$value') ?? 0;

class StoreException implements Exception {
  const StoreException(this.message);
  final String message;
  @override
  String toString() => message;
}

class StoreApi extends GetxService {
  StoreApi({http.Client? client, Uri? base})
      : _client = client ?? http.Client(),
        base = base ?? Uri.parse(_configuredBase);

  static String get _configuredBase {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) return configured;
    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : 'localhost';
    return 'http://$host:3000/';
  }

  static const _storage = FlutterSecureStorage();
  static const _storageTimeout = Duration(seconds: 3);
  static const _tokenKey = 'bhabsa_customer_jwt';
  static const _userKey = 'bhabsa_customer_id';
  static const _pushTokenKey = 'bhabsa_customer_push_token';
  final http.Client _client;
  final Uri base;
  final account = Rxn<Json>();
  final cart = Rxn<Json>();
  final ready = false.obs;
  String? _token;
  int _accountGeneration = 0;
  int _cartRevision = 0;
  Future<void>? _cartLoad;
  int? _cartLoadGeneration;
  final _productLoads = <int, Future<Json>>{};

  int get userId => integer(account.value?['id']);
  int get cartCount => records(cart.value?['items'])
      .fold(0, (count, item) => count + integer(item['quantity']));

  @override
  void onInit() {
    super.onInit();
    unawaited(_restore());
  }

  Future<void> _restore() async {
    final generation = _accountGeneration;
    try {
      final [token, user] = await Future.wait([
        _storage.read(key: _tokenKey).timeout(_storageTimeout),
        _storage.read(key: _userKey).timeout(_storageTimeout),
      ]);
      if (generation != _accountGeneration || isClosed) return;
      if (token != null && user != null) {
        _token = token;
        await profile(id: integer(user));
        if (generation == _accountGeneration && !isClosed) {
          unawaited(_restorePushToken(generation));
          unawaited(_loadCartForSession());
        }
      }
    } catch (_) {
      if (generation == _accountGeneration && !isClosed) {
        _token = null;
        account.value = null;
        cart.value = null;
      }
    } finally {
      if (!isClosed) ready.value = true;
    }
  }

  Future<void> _restorePushToken(int generation) async {
    try {
      final token =
          await _storage.read(key: _pushTokenKey).timeout(_storageTimeout);
      if (generation == _accountGeneration && !isClosed) {
        _registeredPushToken ??= token;
      }
    } catch (_) {
      // The session can continue when push storage is unavailable.
    }
  }

  Future<void> _loadCartForSession() async {
    try {
      await loadCart();
    } on StoreException {
      // The cart screen can retry independently.
    }
  }

  String image(Object? value) {
    final path = value?.toString().trim() ?? '';
    return path.isEmpty ? '' : base.resolve(path).toString();
  }

  String previewImage(Object? value) {
    final url = image(value);
    if (!kIsWeb || url.isEmpty) return url;
    final uri = Uri.parse(url);
    if ((uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.origin != base.origin ||
        !RegExp(r'^/uploads/(categories_images|product_images|sliders)/')
            .hasMatch(uri.path)) {
      return url;
    }
    return uri.replace(queryParameters: {
      ...uri.queryParameters,
      'preview': '1',
    }).toString();
  }

  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Json? body,
    Map<String, String>? query,
    bool authenticated = false,
  }) async {
    final token = _token;
    if (authenticated && token == null) {
      throw const StoreException('Sign in to continue.');
    }
    final uri = base.resolve(path).replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    if (authenticated) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _send(request, token: authenticated ? token : null);
  }

  Future<dynamic> _send(http.BaseRequest request, {String? token}) async {
    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 401 && token != null && _token == token) {
        await signOut();
        throw const StoreException('Your session expired. Sign in again.');
      }
      Json envelope;
      try {
        envelope = object(jsonDecode(utf8.decode(response.bodyBytes)));
      } on FormatException {
        throw const StoreException(
            'The store returned an unreadable response.');
      }
      if (response.statusCode >= 400 || envelope['status'] != true) {
        final message = envelope['message'];
        throw StoreException(message is List
            ? message.join('\n')
            : message?.toString() ?? 'Request failed.');
      }
      return envelope['data'];
    } on TimeoutException {
      throw const StoreException(
          'The store took too long to respond. Try again.');
    } on http.ClientException {
      throw const StoreException('Could not connect to the store. Try again.');
    }
  }

  Future<void> submitReturnEvidence(
    String returnId,
    List<({Uint8List bytes, String name})> files,
  ) async {
    final token = _token;
    if (token == null) throw const StoreException('Sign in to continue.');
    final request = http.MultipartRequest(
        'POST', base.resolve('/returns/$returnId/evidence/submit'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files.addAll(files.map((file) => http.MultipartFile.fromBytes(
          'files', file.bytes,
          filename: file.name)));
    await _send(request, token: token);
  }

  Future<Uint8List> downloadReturnEvidence(
      String returnId, String evidenceId) async {
    final token = _token;
    if (token == null) throw const StoreException('Sign in to continue.');
    final response = await _client
        .get(base.resolve('/returns/$returnId/evidence/$evidenceId'), headers: {
      'Authorization': 'Bearer $token'
    }).timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw const StoreException('Could not open evidence.');
    }
    return response.bodyBytes;
  }

  Future<void> submitPhotoReview({
    required String itemId,
    required int rating,
    required String description,
    required List<({Uint8List bytes, String name})> photos,
  }) async {
    final token = _token;
    if (token == null) throw const StoreException('Sign in to continue.');
    final request =
        http.MultipartRequest('POST', base.resolve('/ratings/review/photos'))
          ..headers['Authorization'] = 'Bearer $token'
          ..fields.addAll({
            'orderItemId': itemId,
            'rating': '$rating',
            'description': description,
          })
          ..files.addAll(photos.map((photo) => http.MultipartFile.fromBytes(
              'photos', photo.bytes,
              filename: photo.name)));
    await _send(request, token: token);
  }

  Future<void> uploadProfileImage(Uint8List bytes, String fileName) async {
    final token = _token;
    if (token == null) throw const StoreException('Sign in to continue.');
    final request = http.MultipartRequest(
        'POST', base.resolve('/users/profile-image'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files
          .add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final updated = object(await _send(request, token: token));
    if (_token == token) account.value = updated;
  }

  Future<void> signIn(String identifier, String password) async {
    final data = object(await request('/users/login', method: 'POST', body: {
      identifier.contains('@') ? 'email' : 'phone': identifier,
      'password': password,
    }));
    await _storeSession(data);
  }

  Future<void> signInWithGoogle(String idToken,
      {String? phone, String? referral}) async {
    final data =
        object(await request('/users/google-login', method: 'POST', body: {
      'idToken': idToken,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (referral != null && referral.isNotEmpty) 'referredBy': referral,
    }));
    await _storeSession(data);
  }

  Future<void> _storeSession(Json data) async {
    final user = object(data['user']);
    final token = field(data, 'accessToken');
    if (field(user, 'role') != 'CUSTOMER' || token.isEmpty) {
      throw const StoreException('Use a customer account to sign in.');
    }
    _accountGeneration++;
    _token = token;
    account.value = user;
    cart.value = null;
    try {
      await _storage
          .write(key: _tokenKey, value: token)
          .timeout(_storageTimeout);
      await _storage
          .write(key: _userKey, value: field(user, 'id'))
          .timeout(_storageTimeout);
    } catch (_) {
      // Secure storage is optional for the current session.
    }
    try {
      await loadCart();
    } on StoreException {
      // Cart loading does not determine whether credentials were accepted.
    }
  }

  String? _registeredPushToken;

  Future<void> registerPushToken(String token) async {
    await request('/customer/push-device',
        method: 'PUT', authenticated: true, body: {'token': token});
    _registeredPushToken = token;
    try {
      await _storage
          .write(key: _pushTokenKey, value: token)
          .timeout(_storageTimeout);
    } catch (_) {
      // The token is still available for this session.
    }
  }

  Future<void> unregisterPushToken() async {
    final token = _registeredPushToken;
    _registeredPushToken = null;
    if (token == null || _token == null) return;
    // Use the current credentials without triggering the expired-session path.
    final removal =
        http.Request('DELETE', base.resolve('/customer/push-device'))
          ..headers['Authorization'] = 'Bearer $_token'
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode({'token': token});
    try {
      await _client.send(removal).timeout(const Duration(seconds: 3));
    } catch (_) {
      // Closing the local session still applies when the network is unavailable.
    }
  }

  Future<void> signOut() async {
    await unregisterPushToken();
    _accountGeneration++;
    _token = null;
    account.value = null;
    cart.value = null;
    try {
      await _storage.delete(key: _tokenKey).timeout(_storageTimeout);
      await _storage.delete(key: _userKey).timeout(_storageTimeout);
      await _storage.delete(key: _pushTokenKey).timeout(_storageTimeout);
    } catch (_) {
      // The in-memory session stays signed out.
    }
  }

  Future<void> profile({int? id}) async {
    final generation = _accountGeneration;
    final result = object(await request('/users/getUserById',
        method: 'POST', authenticated: true, body: {'id': id ?? userId}));
    if (generation == _accountGeneration && !isClosed) account.value = result;
  }

  Future<void> loadCart() {
    final generation = _accountGeneration;
    final current = _cartLoad;
    if (current != null && _cartLoadGeneration == generation) return current;
    final revision = _cartRevision;
    late final Future<void> pending;
    pending = request('/carts/mine', authenticated: true).then((result) {
      if (generation == _accountGeneration &&
          revision == _cartRevision &&
          !isClosed) {
        cart.value = result == null ? null : object(result);
      }
    }).whenComplete(() {
      if (identical(_cartLoad, pending)) _cartLoad = null;
    });
    _cartLoadGeneration = generation;
    return _cartLoad = pending;
  }

  Future<void> setQuantity(int productId, int? variantId, int quantity) =>
      _updateCart('/carts/mine/items', 'PUT', {
        'productId': productId,
        if (variantId != null) 'variantId': variantId,
        'quantity': quantity,
      });

  Future<void> moveWishlistItem(int wishlistId, int? variantId) =>
      _updateCart('/carts/mine/items/from-wishlist', 'POST', {
        'wishlistId': wishlistId,
        if (variantId != null) 'variantId': variantId,
      });

  Future<void> _updateCart(String path, String method, Json body) async {
    final generation = _accountGeneration;
    final result =
        await request(path, method: method, authenticated: true, body: body);
    if (generation == _accountGeneration && !isClosed) {
      _cartRevision++;
      _cartLoad = null;
      cart.value = result == null ? null : object(result);
    }
  }

  Future<Json> product(int id) => _productLoads.putIfAbsent(
        id,
        () => request(
          '/products/GetProductById',
          method: 'POST',
          body: {'id': id},
        ).then(object).whenComplete(() {
          _productLoads.remove(id);
        }),
      );

  @override
  void onClose() {
    _client.close();
    super.onClose();
  }
}
