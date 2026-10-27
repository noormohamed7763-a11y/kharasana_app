class ClientStatementDto {
  final int clientId;
  final String clientName;
  final String? phone;
  final DateTime statementDate;
  final int totalOrders;
  final double totalQuantity;
  final double totalAmount;
  final double totalPaid;
  final double balance;
  final List<ClientStatementItemDto> ledgerItems;

  ClientStatementDto({
    required this.clientId,
    required this.clientName,
    this.phone,
    required this.statementDate,
    required this.totalOrders,
    required this.totalQuantity,
    required this.totalAmount,
    required this.totalPaid,
    required this.balance,
    required this.ledgerItems,
  });

  factory ClientStatementDto.fromJson(Map<String, dynamic> json) {
    return ClientStatementDto(
      clientId: json['clientId'],
      clientName: json['clientName'],
      phone: json['phone'],
      statementDate: DateTime.parse(json['statementDate']),
      totalOrders: json['totalOrders'],
      totalQuantity: (json['totalQuantity'] as num).toDouble(),
      totalAmount: (json['totalAmount'] as num).toDouble(),
      totalPaid: (json['totalPaid'] as num).toDouble(),
      balance: (json['balance'] as num).toDouble(),
      ledgerItems: (json['ledgerItems'] as List)
          .map((item) => ClientStatementItemDto.fromJson(item))
          .toList(),
    );
  }
}

class ClientStatementItemDto {
  final DateTime date;
  final String description;
  final String? reference;
  final double debit;
  final double credit;
  final double runningBalance;
  final String? orderNumber;
  final int? orderId;

  ClientStatementItemDto({
    required this.date,
    required this.description,
    this.reference,
    required this.debit,
    required this.credit,
    required this.runningBalance,
    this.orderNumber,
    this.orderId,
  });

  factory ClientStatementItemDto.fromJson(Map<String, dynamic> json) {
    return ClientStatementItemDto(
      date: DateTime.parse(json['date']),
      description: json['description'],
      reference: json['reference'],
      debit: (json['debit'] as num).toDouble(),
      credit: (json['credit'] as num).toDouble(),
      runningBalance: (json['runningBalance'] as num).toDouble(),
      orderNumber: json['orderNumber'],
      orderId: json['orderId'],
    );
  }
}
