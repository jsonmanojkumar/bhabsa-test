import '../../../storefront/store_api.dart';

typedef ProductFact = ({String label, String value});
typedef ProductSection = ({String title, List<ProductFact> facts});

/// Converts the customer API payload to sections without category-specific UI.
class ProductInformation {
  ProductInformation(this.data);

  final Json data;

  static const _customerDetails = {
    'netQuantity': 'Net quantity',
    'unitOfMeasure': 'Unit of measure',
    'countryOfOrigin': 'Country of origin',
    'shelfLife': 'Shelf life',
    'storageInstructions': 'Storage instructions',
    'certifications': 'Certifications',
    'ingredients': 'Ingredients',
    'benefits': 'Benefits',
    'howToUse': 'How to use',
    'warnings': 'Warnings',
    'gender': 'Suitable for',
    'ageGroup': 'Age group',
    'skinType': 'Skin type',
  };

  static List<Json> _activeRows(Object? input) {
    final rows = input is Map ? [object(input)] : records(input);
    return rows.where((row) => row['status'] != false).toList()
      ..sort((a, b) => integer(b['id']).compareTo(integer(a['id'])));
  }

  static String _label(String key) {
    final words = key
        .replaceAllMapped(
            RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]} ${m[2]}')
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .trim();
    return words.isEmpty
        ? ''
        : '${words[0].toUpperCase()}${words.substring(1)}';
  }

  static String _format(Object? input) {
    if (input == null) return '';
    if (input is bool) return input ? 'Yes' : 'No';
    if (input is Iterable) {
      return input.map(_format).where((value) => value.isNotEmpty).join(', ');
    }
    if (input is Map) {
      final label = _format(input['label']);
      if (label.isNotEmpty) return label;
      return input.entries
          .map((field) => (_label(field.key.toString()), _format(field.value)))
          .where((field) => field.$2.isNotEmpty)
          .map((field) => '${field.$1}: ${field.$2}')
          .join(', ');
    }
    final value = input.toString().trim();
    return value.toLowerCase() == 'null' ? '' : value;
  }

  static String _withUnit(Object? value, Object? unit) {
    final text = _format(value);
    final suffix = _format(unit);
    if (text.isEmpty || suffix.isEmpty || text.endsWith(suffix)) return text;
    return suffix == '%' ? '$text%' : '$text $suffix';
  }

  String get description {
    final full = _format(data['fullDescription']);
    return full.isEmpty ? _format(data['shortDescription']) : full;
  }

  String get overview {
    final short = _format(data['shortDescription']);
    return short == description ? '' : short;
  }

  int get maxOrderQuantity =>
      integer(_activeRows(data['inventory']).firstOrNull?['maxOrderQuantity']);

  String get deliverySummary {
    final shipping = _activeRows(data['shipping']).firstOrNull;
    if (shipping == null) return '';
    final days = integer(shipping['estimatedDeliveryDays']);
    if (days > 0) {
      return 'Estimated delivery in $days ${days == 1 ? 'day' : 'days'}';
    }
    return shipping['freeShipping'] == true ? 'Free delivery' : '';
  }

  List<ProductSection> sections({Json? variant}) {
    final groups = <String, List<ProductFact>>{};
    final shown = <(String, String)>{};

    void add(String title, String label, Object? value, {Object? unit}) {
      final text = _withUnit(value, unit);
      final normalized =
          label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      final key = (
        normalized == 'usageinstructions' ? 'howtouse' : normalized,
        text.toLowerCase(),
      );
      if (label.isEmpty || text.isEmpty || !shown.add(key)) return;
      (groups[title] ??= []).add((label: label, value: text));
    }

    void section(String title, Map<String, Object?> fields) {
      for (final entry in fields.entries) {
        add(title, entry.key, entry.value);
      }
    }

    final definitions = records(data['attributeDetails']);
    final metadata = {
      for (final entry in definitions) entry['code']?.toString(): entry,
    };
    final attributes = object(data['attributes']);
    final values = data['attributes'] is Map
        ? attributes
        : object(data['categoryAttributes']);
    if (definitions.isNotEmpty) {
      for (final field in definitions) {
        final code = _format(field['code']);
        final label = _format(field['label']);
        final group = _format(field['group']);
        add(
          group.isEmpty ? 'Specifications' : group,
          label.isEmpty ? _label(code) : label,
          field['value'] ?? values[code],
          unit: field['unit'],
        );
      }
    } else {
      for (final entry in values.entries) {
        add('Specifications', _label(entry.key), entry.value);
      }
    }

    if (variant != null) {
      section('Selected option', {
        'Option': variant['variantName'],
        'Size': variant['size'],
        'Color': variant['color'],
        'Variant weight': variant['weight'],
      });
      for (final entry in object(variant['attributes']).entries) {
        final definition = metadata[entry.key];
        final label = _format(definition?['label']);
        add('Selected option', label.isEmpty ? _label(entry.key) : label,
            entry.value,
            unit: definition?['unit']);
      }
    }

    for (final row in [
      ..._activeRows(data['commonDetails']),
      ..._activeRows(data['details']),
    ]) {
      for (final field in _customerDetails.entries) {
        add('Product information', field.value, row[field.key]);
      }
    }
    section('Product information', {
      'Manufacturer': data['manufacturer'],
      'Condition': _label(_format(data['condition']).toLowerCase()),
    });

    final pricing = _activeRows(data['pricing']).firstOrNull;
    if (maxOrderQuantity > 0) {
      add('Purchase information', 'Maximum per order', maxOrderQuantity);
    }

    final shipping = _activeRows(data['shipping']).firstOrNull;
    if (shipping != null) {
      final currency = _format(pricing?['currency']);
      final charge = _format(shipping['shippingCharge']);
      section('Delivery & shipping', {
        'Shipping charge': shipping['freeShipping'] == true
            ? 'Free'
            : charge.isEmpty
                ? null
                : currency == 'INR'
                    ? '₹$charge'
                    : '$charge $currency',
        'Cash on delivery': shipping['codAvailable'],
      });
    }
    return [
      for (final entry in groups.entries)
        (title: entry.key, facts: entry.value),
    ];
  }

  List<ProductFact> get returnFacts {
    final policy = _activeRows(data['returnPolicy']).firstOrNull;
    if (policy == null) return [];
    final returnable = policy['returnable'];
    final days = integer(policy['returnDays']);
    final values = <String, Object?>{
      'Returnable': returnable,
      'Return window': returnable == true && days > 0
          ? '$days ${days == 1 ? 'day' : 'days'}'
          : null,
      'Refund type': returnable == true
          ? _label(_format(policy['refundType']).toLowerCase())
          : null,
      'Replacement available': policy['replacementAvailable'],
      'Exchange available': policy['exchangeAvailable'],
      'Reason': returnable == false ? policy['nonReturnableReason'] : null,
      'Policy': policy['policyDescription'],
      'Conditions': policy['conditions'],
    };
    return [
      for (final field in values.entries)
        if (_format(field.value) case final value when value.isNotEmpty)
          (label: field.key, value: value),
    ];
  }
}
