import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LoanModel {
  final String id;
  final double amount;
  final double emiAmount;
  final int tenureMonths;
  final double interestRate;
  final String status; // 'pending', 'approved', 'rejected', 'closed'
  final DateTime applicationDate;
  final DateTime? approvalDate;
  final DateTime dueDate;
  final List<DateTime> paymentDates;
  final String userId;
  final String loanType; // 'personal', 'business', etc.
  final String purpose;
  final int totalInstallments;
  final int paidInstallments;
  final double amountPaid;
  final double remainingAmount;
  final DateTime startDate;
  final DateTime? endDate;
  final List<RepaymentModel> repayments;
  final String userName;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final DateTime? disbursedAt;
  final DateTime? closedAt;
  final String rejectionReason;
  final String approvedBy;
  final String rejectedBy;

  LoanModel({
    required this.id,
    required this.amount,
    required this.emiAmount,
    required this.tenureMonths,
    required this.interestRate,
    required this.status,
    required this.applicationDate,
    this.approvalDate,
    required this.dueDate,
    required this.paymentDates,
    required this.userId,
    required this.loanType,
    required this.purpose,
    required this.totalInstallments,
    required this.paidInstallments,
    required this.amountPaid,
    required this.remainingAmount,
    required this.startDate,
    this.endDate,
    required this.repayments,
    this.userName = 'User',
    this.createdAt,
    this.updatedAt,
    this.approvedAt,
    this.rejectedAt,
    this.disbursedAt,
    this.closedAt,
    this.rejectionReason = '',
    this.approvedBy = '',
    this.rejectedBy = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'emiAmount': emiAmount,
      'tenureMonths': tenureMonths,
      'interestRate': interestRate,
      'status': status,
      'applicationDate': applicationDate.millisecondsSinceEpoch,
      'approvalDate': approvalDate?.millisecondsSinceEpoch,
      'dueDate': dueDate.millisecondsSinceEpoch,
      'paymentDates':
          paymentDates.map((date) => date.millisecondsSinceEpoch).toList(),
      'userId': userId,
      'loanType': loanType,
      'purpose': purpose,
      'totalInstallments': totalInstallments,
      'paidInstallments': paidInstallments,
      'amountPaid': amountPaid,
      'remainingAmount': remainingAmount,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'repayments': repayments.map((e) => e.toMap()).toList(),
      'userName': userName,
      'createdAt': createdAt?.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
      'approvedAt': approvedAt?.millisecondsSinceEpoch,
      'rejectedAt': rejectedAt?.millisecondsSinceEpoch,
      'disbursedAt': disbursedAt?.millisecondsSinceEpoch,
      'closedAt': closedAt?.millisecondsSinceEpoch,
      'rejectionReason': rejectionReason,
      'approvedBy': approvedBy,
      'rejectedBy': rejectedBy,
    };
  }

  factory LoanModel.fromMap(Map<String, dynamic> map) {
    try {
      // Helper function to convert numeric values to double
      double getDoubleValue(dynamic value) {
        if (value == null) return 0.0;
        if (value is double) return value;
        if (value is int) return value.toDouble();
        if (value is String) return double.tryParse(value) ?? 0.0;
        return 0.0;
      }

      // Helper function to convert any value to string
      String getStringValue(dynamic value) {
        if (value == null) return '';
        return value.toString();
      }

      // Handle different date formats - could be Timestamp, milliseconds, or ISO string
      DateTime getDateTime(dynamic value) {
        if (value == null) return DateTime.now();
        if (value is Timestamp) return value.toDate();
        if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
        if (value is String) {
          try {
            return DateTime.parse(value);
          } catch (e) {
            // If string parsing fails, try converting to int first
            final milliseconds = int.tryParse(value);
            if (milliseconds != null) {
              return DateTime.fromMillisecondsSinceEpoch(milliseconds);
            }
          }
        }
        return DateTime.now();
      }

      return LoanModel(
        id: map['id']?.toString() ?? '',
        userId: map['userId']?.toString() ?? '',
        amount: getDoubleValue(map['amount']),
        emiAmount: getDoubleValue(map['emiAmount']),
        tenureMonths: map['tenureMonths'] is int ? map['tenureMonths'] : int.tryParse(map['tenureMonths']?.toString() ?? '0') ?? 0,
        interestRate: getDoubleValue(map['interestRate']),
        status: getStringValue(map['status']),
        applicationDate: getDateTime(map['applicationDate']),
        approvalDate: map['approvalDate'] != null ? getDateTime(map['approvalDate']) : null,
        dueDate: getDateTime(map['dueDate'] ?? DateTime.now().millisecondsSinceEpoch),
        paymentDates: map['paymentDates'] != null 
          ? List<DateTime>.from(
              (map['paymentDates'] as List).map((date) => getDateTime(date))
            )
          : [],
        loanType: getStringValue(map['loanType']),
        purpose: getStringValue(map['purpose']),
        totalInstallments: map['totalInstallments']?.toInt() ?? 0,
        paidInstallments: map['paidInstallments']?.toInt() ?? 0,
        amountPaid: getDoubleValue(map['amountPaid']),
        remainingAmount: getDoubleValue(map['remainingAmount']),
        startDate: getDateTime(map['startDate'] ?? DateTime.now().toIso8601String()),
        endDate: map['endDate'] != null ? getDateTime(map['endDate']) : null,
        repayments: map['repayments'] != null
            ? List<RepaymentModel>.from(
                (map['repayments'] as List).map(
                  (repayment) => RepaymentModel.fromMap(repayment is Map<String, dynamic> ? repayment : Map<String, dynamic>.from(repayment)),
                ),
              )
            : [],
        userName: getStringValue(map['userName']) ?? 'User',
        createdAt: getDateTime(map['createdAt']),
        updatedAt: getDateTime(map['updatedAt']),
        approvedAt: map['approvedAt'] != null ? getDateTime(map['approvedAt']) : null,
        rejectedAt: map['rejectedAt'] != null ? getDateTime(map['rejectedAt']) : null,
        disbursedAt: map['disbursedAt'] != null ? getDateTime(map['disbursedAt']) : null,
        closedAt: map['closedAt'] != null ? getDateTime(map['closedAt']) : null,
        rejectionReason: getStringValue(map['rejectionReason']),
        approvedBy: getStringValue(map['approvedBy']),
        rejectedBy: getStringValue(map['rejectedBy']),
      );
    } catch (e) {
      print('Error parsing loan model: $e');
      rethrow;
    }
  }

  factory LoanModel.fromJson(Map<String, dynamic> json) {
    return LoanModel(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      emiAmount: (json['emiAmount'] as num).toDouble(),
      tenureMonths: json['tenureMonths'] as int,
      interestRate: (json['interestRate'] as num).toDouble(),
      status: json['status'] as String,
      applicationDate: DateTime.parse(json['applicationDate'] as String),
      approvalDate: json['approvalDate'] != null
          ? DateTime.parse(json['approvalDate'] as String)
          : null,
      dueDate: DateTime.parse(json['dueDate'] as String),
      paymentDates: (json['paymentDates'] as List<dynamic>?)
              ?.map((e) => DateTime.parse(e as String))
              .toList() ??
          [],
      userId: json['userId'] as String,
      loanType: json['loanType'] as String,
      purpose: json['purpose'] as String,
      totalInstallments: json['totalInstallments'] as int,
      paidInstallments: json['paidInstallments'] as int,
      amountPaid: (json['amountPaid'] as num).toDouble(),
      remainingAmount: (json['remainingAmount'] as num).toDouble(),
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: json['endDate'] != null
          ? DateTime.parse(json['endDate'] as String)
          : null,
      repayments: (json['repayments'] as List<dynamic>?)
              ?.map((e) => RepaymentModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      userName: json['userName'] as String? ?? 'User',
    );
  }

  // Helper to get formatted due date
  String get formattedDueDate => DateFormat('MMM dd, yyyy').format(dueDate);

  // Helper to get days left until due date
  int get daysLeft => dueDate.difference(DateTime.now()).inDays;

  // Helper to get payment status
  bool get isOverdue =>
      dueDate.isBefore(DateTime.now()) && status == 'approved';

  // Helper to check if loan is active
  bool get isActive => status == 'approved';

  // Helper to get progress percentage
  double get progressPercentage => paidInstallments / totalInstallments;
  
  // Helper to calculate interest amount
  double get interestAmount => amount * (interestRate / 100) * tenureMonths / 12;
  
  // Helper to get formatted start date
  String get formattedStartDate => DateFormat('MMM dd, yyyy').format(startDate);
  
  // Helper to get formatted end date
  String get formattedEndDate => endDate != null 
      ? DateFormat('MMM dd, yyyy').format(endDate!) 
      : 'Not available';
}

class PaymentModel {
  final String id;
  final String loanId;
  final double amount;
  final String status; // pending, paid
  final DateTime paymentDate;
  final String transactionId;
  final String paymentMethod;

  PaymentModel({
    required this.id,
    required this.loanId,
    required this.amount,
    required this.status,
    required this.paymentDate,
    this.transactionId = '',
    this.paymentMethod = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'loanId': loanId,
      'amount': amount,
      'status': status,
      'paymentDate': paymentDate.millisecondsSinceEpoch,
      'transactionId': transactionId,
      'paymentMethod': paymentMethod,
    };
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      id: map['id'] ?? '',
      loanId: map['loanId'] ?? '',
      amount: map['amount']?.toDouble() ?? 0.0,
      status: map['status'] ?? 'pending',
      paymentDate: DateTime.fromMillisecondsSinceEpoch(
          map['paymentDate'] ?? DateTime.now().millisecondsSinceEpoch),
      transactionId: map['transactionId'] ?? '',
      paymentMethod: map['paymentMethod'] ?? '',
    );
  }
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
      'date': date.toIso8601String(),
      'status': status,
    };
  }

  factory RepaymentModel.fromMap(Map<String, dynamic> map) {
    return RepaymentModel(
      id: map['id'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      status: map['status'] as String,
    );
  }

  factory RepaymentModel.fromJson(Map<String, dynamic> json) {
    return RepaymentModel(
      id: json['id'] as String,
      amount: (json['amount'] as num).toDouble(),
      date: DateTime.parse(json['date'] as String),
      status: json['status'] as String,
    );
  }
}
