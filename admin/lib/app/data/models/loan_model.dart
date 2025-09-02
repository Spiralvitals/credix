import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Helper method to parse various datetime formats
DateTime _parseDateTime(dynamic value) {
  if (value == null) return DateTime.now();
  
  if (value is DateTime) return value;
  
  if (value is Timestamp) {
    return value.toDate();
  }
  
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  
  if (value is String) {
    try {
      return DateTime.parse(value);
    } catch (_) {
      return DateTime.now();
    }
  }
  
  return DateTime.now();
}

class RepaymentModel {
  final String id;
  final double amount;
  final DateTime date;
  final String status;

  RepaymentModel({
    required this.id,
    required this.amount,
    required this.date,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'date': date.millisecondsSinceEpoch,
      'status': status,
    };
  }

  factory RepaymentModel.fromMap(Map<String, dynamic> map) {
    return RepaymentModel(
      id: map['id'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      date: _parseDateTime(map['date']),
      status: map['status'] ?? 'pending',
    );
  }
}

class LoanModel {
  final String id;
  final String userId;
  final String userName;
  final double amount;
  final double emiAmount;
  final int tenureMonths;
  final double interestRate;
  final String status;
  final DateTime applicationDate;
  final DateTime? approvalDate;
  final DateTime dueDate;
  final List<DateTime> paymentDates;
  final String loanType;
  final String purpose;
  final int totalInstallments;
  final int paidInstallments;
  final double amountPaid;
  final double remainingAmount;
  final DateTime startDate;
  final DateTime? endDate;
  final List<RepaymentModel> repayments;
  final int duration;
  final DateTime createdAt;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final String? rejectionReason;
  final double interestAmount;
  final double progressPercentage;

  String get formattedDueDate {
    final formatter = DateFormat('MMM dd, yyyy');
    return formatter.format(dueDate);
  }

  bool get isOverdue {
    return dueDate.isBefore(DateTime.now());
  }

  LoanModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.amount,
    required this.emiAmount,
    required this.tenureMonths,
    required this.interestRate,
    required this.status,
    required this.applicationDate,
    this.approvalDate,
    required this.dueDate,
    List<DateTime>? paymentDates,
    required this.loanType,
    required this.purpose,
    required this.totalInstallments,
    required this.paidInstallments,
    required this.amountPaid,
    required this.remainingAmount,
    required this.startDate,
    this.endDate,
    List<RepaymentModel>? repayments,
    required this.duration,
    required this.createdAt,
    this.approvedAt,
    this.rejectedAt,
    this.rejectionReason,
  }) : 
    this.paymentDates = paymentDates ?? [],
    this.repayments = repayments ?? [],
    this.interestAmount = amount * interestRate / 100 * tenureMonths / 12,
    this.progressPercentage = totalInstallments > 0 
      ? paidInstallments / totalInstallments 
      : 0.0;

  factory LoanModel.fromJson(Map<String, dynamic> json) {
    // Helper function to handle various date formats
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is String) return DateTime.parse(value);
      if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
      if (value is DateTime) return value;
      return null;
    }

    return LoanModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      userName: json['userName'] as String? ?? 'Unknown User',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      emiAmount: (json['emiAmount'] as num?)?.toDouble() ?? 0.0,
      tenureMonths: json['tenureMonths'] as int? ?? 12,
      interestRate: (json['interestRate'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'pending',
      applicationDate: parseDate(json['applicationDate']) ?? DateTime.now(),
      approvalDate: parseDate(json['approvalDate']),
      dueDate: parseDate(json['dueDate']) ?? DateTime.now(),
      paymentDates: (json['paymentDates'] as List?)
          ?.map((e) => parseDate(e) ?? DateTime.now())
          .toList() ?? [],
      loanType: json['loanType'] as String? ?? 'personal',
      purpose: json['purpose'] as String? ?? 'Not specified',
      totalInstallments: json['totalInstallments'] as int? ?? 0,
      paidInstallments: json['paidInstallments'] as int? ?? 0,
      amountPaid: (json['amountPaid'] as num?)?.toDouble() ?? 0.0,
      remainingAmount: (json['remainingAmount'] as num?)?.toDouble() ?? 0.0,
      startDate: parseDate(json['startDate']) ?? DateTime.now(),
      endDate: parseDate(json['endDate']),
      repayments: (json['repayments'] as List?)
          ?.map((e) => RepaymentModel.fromMap(e as Map<String, dynamic>))
          .toList() ?? [],
      duration: json['duration'] as int? ?? 12,
      createdAt: parseDate(json['createdAt']) ?? DateTime.now(),
      approvedAt: parseDate(json['approvedAt']),
      rejectedAt: parseDate(json['rejectedAt']),
      rejectionReason: json['rejectionReason'] as String?,
    );
  }

  // Alias for fromJson to support fromMap calls
  factory LoanModel.fromMap(Map<String, dynamic> map) {
    try {
      // Helper function to convert various timestamp formats to DateTime
      DateTime? getDateTime(dynamic value) {
        if (value == null) return null;
        if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
        if (value is String) {
          try {
            return DateTime.parse(value);
          } catch (e) {
            try {
              return DateTime.fromMillisecondsSinceEpoch(int.parse(value));
            } catch (e) {
              print('Error parsing date string: $value');
              return null;
            }
          }
        }
        if (value is Timestamp) return value.toDate();
        if (value is DateTime) return value;
        return null;
      }

      final now = DateTime.now();
      final approvalDate = getDateTime(map['approvalDate']);
      final dueDate = getDateTime(map['dueDate']) ?? now.add(const Duration(days: 30));
      final startDate = getDateTime(map['startDate']) ?? now;
      final endDate = getDateTime(map['endDate']);
      
      return LoanModel(
        id: map['id'] ?? '',
        userId: map['userId'] ?? '',
        userName: map['userName'] ?? '',
        amount: (map['amount'] ?? 0).toDouble(),
        emiAmount: (map['emiAmount'] ?? 0).toDouble(),
        tenureMonths: map['tenureMonths'] ?? 0,
        interestRate: (map['interestRate'] ?? 0).toDouble(),
        status: map['status'] ?? 'pending',
        applicationDate: getDateTime(map['applicationDate']) ?? now,
        approvalDate: approvalDate,
        dueDate: dueDate,
        paymentDates: List<DateTime>.from(
          (map['paymentDates'] ?? []).map((x) => getDateTime(x) ?? now)
        ),
        loanType: map['loanType'] ?? '',
        purpose: map['purpose'] ?? '',
        totalInstallments: map['totalInstallments'] ?? 0,
        paidInstallments: map['paidInstallments'] ?? 0,
        amountPaid: (map['amountPaid'] ?? 0).toDouble(),
        remainingAmount: (map['remainingAmount'] ?? 0).toDouble(),
        startDate: startDate,
        endDate: endDate,
        repayments: (map['repayments'] as List<dynamic>?)
            ?.map((x) => RepaymentModel.fromMap(x as Map<String, dynamic>))
            .toList() ?? [],
        duration: map['duration'] ?? 12,
        createdAt: getDateTime(map['createdAt']) ?? now,
      );
    } catch (e) {
      print('Error parsing loan model: $e');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'amount': amount,
      'emiAmount': emiAmount,
      'tenureMonths': tenureMonths,
      'interestRate': interestRate,
      'status': status,
      'applicationDate': applicationDate.toIso8601String(),
      'approvalDate': approvedAt?.toIso8601String(),
      'dueDate': dueDate.toIso8601String(),
      'paymentDates': paymentDates.map((date) => date.toIso8601String()).toList(),
      'loanType': loanType,
      'purpose': purpose,
      'totalInstallments': totalInstallments,
      'paidInstallments': paidInstallments,
      'amountPaid': amountPaid,
      'remainingAmount': remainingAmount,
      'startDate': createdAt.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'repayments': repayments.map((repayment) => repayment.toMap()).toList(),
      'duration': duration,
      'createdAt': createdAt.toIso8601String(),
      'approvedAt': approvedAt?.toIso8601String(),
      'rejectedAt': rejectedAt?.toIso8601String(),
      'rejectionReason': rejectionReason,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'amount': amount,
      'emiAmount': emiAmount,
      'tenureMonths': tenureMonths,
      'interestRate': interestRate,
      'status': status,
      'applicationDate': applicationDate.millisecondsSinceEpoch,
      'approvalDate': approvalDate?.millisecondsSinceEpoch,
      'dueDate': dueDate.millisecondsSinceEpoch,
      'paymentDates': paymentDates.map((x) => x.millisecondsSinceEpoch).toList(),
      'loanType': loanType,
      'purpose': purpose,
      'totalInstallments': totalInstallments,
      'paidInstallments': paidInstallments,
      'amountPaid': amountPaid,
      'remainingAmount': remainingAmount,
      'startDate': startDate.millisecondsSinceEpoch,
      'endDate': endDate?.millisecondsSinceEpoch,
      'repayments': repayments.map((x) => x.toMap()).toList(),
      'duration': duration,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }
}