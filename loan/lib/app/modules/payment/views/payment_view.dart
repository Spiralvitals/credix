import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/payment_controller.dart';

class PaymentView extends GetView<PaymentController> {
  const PaymentView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      symbol: '₹',
      locale: 'en_IN',
      decimalDigits: 0,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('payEmi'.tr),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.paymentSuccess.value) {
          return _buildSuccessScreen();
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'paymentSummary'.tr,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildInfoRow('loanId'.tr, '#${controller.loanId}'),
                      _buildInfoRow(
                        'amount'.tr,
                        currencyFormat.format(controller.amount.value),
                      ),
                      _buildInfoRow(
                        'dueDate'.tr,
                        controller.dueDate.isNotEmpty
                            ? controller.dueDate.value
                            : 'notApplicable'.tr,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'paymentMethod'.tr,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              _buildPaymentMethodSelector(),
              const SizedBox(height: 24),
              if (controller.selectedPaymentMethod.isNotEmpty)
                _buildPaymentForm(),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildSuccessScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 80,
          ),
          const SizedBox(height: 16),
          Text(
            'paymentSuccessful'.tr,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${'transactionId'.tr}: ${controller.transactionId}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => controller.returnToLoans(),
            child: Text('returnToLoans'.tr),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodSelector() {
    return Column(
      children: [
        _buildPaymentMethodCard(
          'creditDebitCard'.tr,
          Icons.credit_card,
          'card',
        ),
        _buildPaymentMethodCard(
          'UPI',
          Icons.account_balance,
          'upi',
        ),
        _buildPaymentMethodCard(
          'netBanking'.tr,
          Icons.language,
          'netbanking',
        ),
      ],
    );
  }

  Widget _buildPaymentMethodCard(String title, IconData icon, String method) {
    final isSelected = controller.selectedPaymentMethod.value == method;
    
    return Card(
      elevation: isSelected ? 3 : 1,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected ? Theme.of(Get.context!).primaryColor : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: () => controller.selectPaymentMethod(method),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(icon, color: Colors.grey[700]),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: Theme.of(Get.context!).primaryColor,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentForm() {
    switch (controller.selectedPaymentMethod.value) {
      case 'card':
        return _buildCardForm();
      case 'upi':
        return _buildUpiForm();
      case 'netbanking':
        return _buildNetBankingForm();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildCardForm() {
    return Form(
      key: controller.cardFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: controller.cardNumberController,
            decoration: InputDecoration(
              labelText: 'cardNumber'.tr,
              hintText: '1234 5678 9012 3456',
            ),
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'pleaseEnterCardNumber'.tr;
              }
              if (value.replaceAll(' ', '').length != 16) {
                return 'cardNumberMustBe16Digits'.tr;
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: controller.expiryController,
                  decoration: InputDecoration(
                    labelText: 'expiry'.tr,
                    hintText: '12/25',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'required'.tr;
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  controller: controller.cvvController,
                  decoration: InputDecoration(
                    labelText: 'CVV',
                    hintText: '123',
                  ),
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'required'.tr;
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: controller.nameController,
            decoration: InputDecoration(
              labelText: 'nameOnCard'.tr,
              hintText: 'John Smith',
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'pleaseEnterNameOnCard'.tr;
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => controller.processPayment(),
              child: Text('payNow'.tr),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpiForm() {
    return Form(
      key: controller.upiFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: controller.upiIdController,
            decoration: InputDecoration(
              labelText: 'upiId'.tr,
              hintText: 'name@upi',
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'pleaseEnterUpiId'.tr;
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => controller.processPayment(),
              child: Text('payNow'.tr),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetBankingForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'selectYourBank'.tr,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          decoration: InputDecoration(
            hintText: 'selectBank'.tr,
          ),
          value: controller.selectedBank.value.isEmpty ? null : controller.selectedBank.value,
          items: controller.banks.map((bank) {
            return DropdownMenuItem<String>(
              value: bank,
              child: Text(bank),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              controller.selectedBank.value = value;
            }
          },
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => controller.processPayment(),
            child: Text('payNow'.tr),
          ),
        ),
      ],
    );
  }
} 