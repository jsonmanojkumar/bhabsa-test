import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SupportController extends GetxController {
  final RxString searchText = ''.obs;
  final RxInt selectedTabIndex = 1.obs;
  final faqItems = [
    {
      'question': 'How do I return a product?',
      'answer':
          'Return eligibility depends on the product policy. Go to My Orders, select the order, and click Return.',
      'expanded': false,
    },
    {
      'question': 'What are the shipping charges?',
      'answer': 'Delivery charges are shown at checkout.',
      'expanded': false,
    },
    {
      'question': 'How can I track my order?',
      'answer':
          'You can track your order from the My Orders section by clicking on the specific order.',
      'expanded': false,
    },
    {
      'question': 'What payment methods do you accept?',
      'answer': 'Check available payment methods at checkout.',
      'expanded': false,
    },
  ].obs;

  final messages = <Map<String, String>>[].obs;
  final messageController = TextEditingController();

  @override
  void onClose() {
    messageController.dispose();
    super.onClose();
  }

  void updateSearch(String value) {
    searchText.value = value;
  }

  void setSelectedTab(int index) {
    selectedTabIndex.value = index;
  }

  String? _ticketId;
  bool _sending = false;

  @override
  void onInit() {
    super.onInit();
    if (customerApi.userId != 0) _loadConversation();
  }

  Future<void> _loadConversation() async {
    try {
      final rows = records(
          await customerApi.request('/support-tickets', authenticated: true));
      final ticket = rows.firstOrNull;
      if (ticket == null || isClosed) return;
      _ticketId = field(ticket, 'id');
      messages.assignAll(records(ticket['messages']).map((row) => {
            'text': field(row, 'text'),
            'sender': row['fromSupport'] == true ? 'bot' : 'user',
            'time': field(row, 'createdAt'),
          }));
      if (ticket['status'] == 'Resolved') _ticketId = null;
    } catch (error) {
      Get.snackbar('Unable to load support', error.toString());
    }
  }

  Future<void> sendMessage() async {
    final message = messageController.text.trim();
    if (message.isEmpty || _sending) return;
    if (customerApi.userId == 0) {
      Get.toNamed('/login');
      return;
    }
    _sending = true;
    try {
      final id = _ticketId;
      await customerApi.request(
          id == null ? '/support-tickets' : '/support-tickets/$id/replies',
          method: 'POST',
          authenticated: true,
          body: {
            if (id == null)
              'subject': message.substring(
                  0, message.length > 120 ? 120 : message.length),
            'message': message,
          });
      if (!isClosed) messageController.clear();
      await _loadConversation();
    } catch (error) {
      Get.snackbar('Unable to send message', error.toString());
    } finally {
      _sending = false;
    }
  }

  void toggleExpanded(int index) {
    faqItems[index]['expanded'] = !(faqItems[index]['expanded'] as bool);
    faqItems.refresh();
  }
}
