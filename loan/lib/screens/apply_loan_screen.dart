import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;

class ApplyLoanScreen extends StatefulWidget {
  const ApplyLoanScreen({Key? key}) : super(key: key);

  @override
  State<ApplyLoanScreen> createState() => _ApplyLoanScreenState();
}

class _ApplyLoanScreenState extends State<ApplyLoanScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  bool _isLoading = false;
  String _errorMessage = '';
  
  // Form fields
  final _loanTypeController = TextEditingController(text: 'Personal');
  final _amountController = TextEditingController();
  final _purposeController = TextEditingController();
  final _durationController = TextEditingController(text: '12');
  
  // Available loan types
  final List<String> _loanTypes = [
    'Personal',
    'Education',
    'Home',
    'Vehicle',
    'Business',
    'Medical',
    'Other'
  ];
  
  @override
  void dispose() {
    _loanTypeController.dispose();
    _amountController.dispose();
    _purposeController.dispose();
    _durationController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Apply for Loan'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorMessage.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Text(
                          _errorMessage,
                          style: TextStyle(color: Colors.red.shade900),
                        ),
                      ),
                    
                    // Loan Type Dropdown
                    DropdownButtonFormField<String>(
                      value: _loanTypeController.text,
                      decoration: _inputDecoration('Loan Type'),
                      items: _loanTypes.map((String type) {
                        return DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          _loanTypeController.text = newValue;
                        }
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please select a loan type';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Amount Field
                    TextFormField(
                      controller: _amountController,
                      decoration: _inputDecoration('Amount (\$)'),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter loan amount';
                        }
                        final amount = double.tryParse(value);
                        if (amount == null || amount <= 0) {
                          return 'Please enter a valid amount';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Purpose Field
                    TextFormField(
                      controller: _purposeController,
                      decoration: _inputDecoration('Purpose of Loan'),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter the purpose of the loan';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Duration Field
                    TextFormField(
                      controller: _durationController,
                      decoration: _inputDecoration('Duration (months)'),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter loan duration';
                        }
                        final duration = int.tryParse(value);
                        if (duration == null || duration <= 0) {
                          return 'Please enter a valid duration';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // Submit Button
                    ElevatedButton(
                      onPressed: _submitLoanApplication,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Submit Application',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                    
                    // Disclaimer
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Important Information:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '• Your loan application will be reviewed within 1-2 business days.\n'
                            '• Interest rates vary based on loan type and duration.\n'
                            '• You may be asked to provide additional documents for verification.\n'
                            '• KYC verification is required for all loans above \$500.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
  
  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      filled: true,
      fillColor: Colors.grey.shade50,
    );
  }
  
  void _submitLoanApplication() async {
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    
    final user = _auth.currentUser;
    if (user == null) {
      setState(() {
        _errorMessage = 'You must be logged in to apply for a loan';
      });
      return;
    }
    
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });
      
      // Calculate sample values (in a real app, these would be calculated based on policies)
      final amount = double.parse(_amountController.text);
      final durationMonths = int.parse(_durationController.text);
      final interestRate = _calculateInterestRate(_loanTypeController.text, amount, durationMonths);
      final emiAmount = _calculateEMI(amount, interestRate, durationMonths);
      
      // Create the loan document
      final loanData = {
        'userId': user.uid,
        'amount': amount,
        'purpose': _purposeController.text,
        'loanType': _loanTypeController.text,
        'applicationDate': FieldValue.serverTimestamp(),
        'approvalDate': null, // To be updated when approved
        'interestRate': interestRate,
        'emiAmount': emiAmount,
        'kycStatus': 'pending', // To be updated during verification
        'paidInstallments': 0,
        'remainingAmount': amount,
        'status': 'pending',
        'durationMonths': durationMonths,
      };
      
      // Save to Firestore
      await _firestore
          .collection('loans')
          .doc(user.uid)
          .collection('loans')
          .add(loanData);
      
      // Show success and navigate back
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Loan application submitted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error submitting loan application: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  
  double _calculateInterestRate(String loanType, double amount, int duration) {
    // Sample interest rate calculation (would be more complex in a real app)
    switch (loanType) {
      case 'Personal':
        return 12.5;
      case 'Education':
        return 9.5;
      case 'Home':
        return 8.0;
      case 'Vehicle':
        return 10.0;
      case 'Business':
        return 14.0;
      case 'Medical':
        return 8.5;
      default:
        return 13.0;
    }
  }
  
  double _calculateEMI(double principal, double interestRate, int tenureMonths) {
    // EMI calculation formula
    double monthlyInterestRate = interestRate / (12 * 100);
    double emi = principal * 
        monthlyInterestRate * 
        (math.pow(1 + monthlyInterestRate, tenureMonths)) / 
        (math.pow(1 + monthlyInterestRate, tenureMonths) - 1);
    
    return double.parse(emi.toStringAsFixed(2));
  }
} 