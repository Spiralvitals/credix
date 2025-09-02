import 'package:cloud_firestore/cloud_firestore.dart';

class LoanModel {
  final String id;
  final String userId;
  final double amount;
  final String purpose;
  final String loanType;
  final DateTime applicationDate;
  final DateTime? approvalDate;
  final double interestRate;
  final double emiAmount;
  final String kycStatus;
  final int paidInstallments;
  final double remainingAmount;

  LoanModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.purpose,
    required this.loanType,
    required this.applicationDate,
    this.approvalDate,
    required this.interestRate,
    required this.emiAmount,
    required this.kycStatus,
    required this.paidInstallments,
    required this.remainingAmount,
  });

  factory LoanModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Helper function to handle Firestore timestamps
    DateTime? getDateTime(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return null;
    }

    return LoanModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      purpose: data['purpose'] ?? 'Not specified',
      loanType: data['loanType'] ?? 'Personal',
      applicationDate: getDateTime(data['applicationDate']) ?? DateTime.now(),
      approvalDate: getDateTime(data['approvalDate']),
      interestRate: (data['interestRate'] ?? 0).toDouble(),
      emiAmount: (data['emiAmount'] ?? 0).toDouble(),
      kycStatus: data['kycStatus'] ?? 'pending',
      paidInstallments: data['paidInstallments'] ?? 0,
      remainingAmount: (data['remainingAmount'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'amount': amount,
      'purpose': purpose,
      'loanType': loanType,
      'applicationDate': applicationDate,
      'approvalDate': approvalDate,
      'interestRate': interestRate,
      'emiAmount': emiAmount,
      'kycStatus': kycStatus,
      'paidInstallments': paidInstallments,
      'remainingAmount': remainingAmount,
    };
  }

  LoanModel copyWith({
    String? id,
    String? userId,
    double? amount,
    String? purpose,
    String? loanType,
    DateTime? applicationDate,
    DateTime? approvalDate,
    double? interestRate,
    double? emiAmount,
    String? kycStatus,
    int? paidInstallments,
    double? remainingAmount,
  }) {
    return LoanModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      purpose: purpose ?? this.purpose,
      loanType: loanType ?? this.loanType,
      applicationDate: applicationDate ?? this.applicationDate,
      approvalDate: approvalDate ?? this.approvalDate,
      interestRate: interestRate ?? this.interestRate,
      emiAmount: emiAmount ?? this.emiAmount,
      kycStatus: kycStatus ?? this.kycStatus,
      paidInstallments: paidInstallments ?? this.paidInstallments,
      remainingAmount: remainingAmount ?? this.remainingAmount,
    );
  }
} 