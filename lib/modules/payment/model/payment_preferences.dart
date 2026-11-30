import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

const paymentLabels = {
  'COD': 'Cash on delivery',
  'RAZORPAY': 'Other online methods',
  'CREDIT_CARD': 'Credit card',
  'DEBIT_CARD': 'Debit card',
  'UPI': 'UPI',
};

const cardPaymentMethods = {'CREDIT_CARD', 'DEBIT_CARD'};
final upiIdPattern =
    RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9._-]*@[a-zA-Z][a-zA-Z0-9.-]*$');

Future<Json> loadPaymentPreferences() async => object(
      await customerApi.request('/customer/preferences', authenticated: true),
    );

Future<Json> savePaymentPreferences(String method, {String? upiId}) async =>
    object(await customerApi.request(
      '/customer/preferences',
      method: 'PATCH',
      authenticated: true,
      body: {'paymentDefault': method, if (upiId != null) 'upiId': upiId},
    ));
