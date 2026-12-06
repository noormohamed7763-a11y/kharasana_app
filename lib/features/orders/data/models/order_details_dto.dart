import '../../../../core/utils/api_enums.dart';

class OrderPaymentDto {
  final int id;
  final int orderId;
  final DateTime paymentDate;
  final double amount;
  final PaymentMethod paymentMethod;
  final String paymentMethodDisplay;
  final String? referenceNo;
  final String? notes;
  final String? receiptImageUrl;
  final String? verificationStatus;
  final String? verificationNotes;
  final DateTime? verifiedAt;

  OrderPaymentDto({
    required this.id,
    required this.orderId,
    required this.paymentDate,
    required this.amount,
    required this.paymentMethod,
    required this.paymentMethodDisplay,
    this.referenceNo,
    this.notes,
    this.receiptImageUrl,
    this.verificationStatus,
    this.verificationNotes,
    this.verifiedAt,
  });

  factory OrderPaymentDto.fromJson(Map<String, dynamic> json) {
    return OrderPaymentDto(
      id: json['id'] as int,
      orderId: json['orderId'] as int,
      paymentDate: DateTime.parse(json['paymentDate'] as String),
      amount: (json['amount'] as num).toDouble(),
      paymentMethod: PaymentMethod.fromApiValue(json['paymentMethod']),
      paymentMethodDisplay: json['paymentMethodDisplay'] as String? ?? '',
      referenceNo: json['referenceNo'] as String?,
      notes: json['notes'] as String?,
      receiptImageUrl: json['receiptImageUrl'] as String?,
      verificationStatus:
          _normalizeVerificationStatus(json['verificationStatus']),
      verificationNotes: json['verificationNotes'] as String?,
      verifiedAt: json['verifiedAt'] != null
          ? DateTime.tryParse(json['verifiedAt'] as String)
          : null,
    );
  }

  /// يُطبّع حالة التحقق سواء وردت كرقم من الباكند (0..3) أو نص
  static String? _normalizeVerificationStatus(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) {
      return switch (raw) {
        0 => 'NotApplicable',
        1 => 'PendingVerification',
        2 => 'Verified',
        3 => 'Rejected',
        _ => raw.toString(),
      };
    }
    final str = raw.toString().trim();
    return switch (str) {
      '0' => 'NotApplicable',
      '1' => 'PendingVerification',
      '2' => 'Verified',
      '3' => 'Rejected',
      _ => str,
    };
  }

  bool get isRejected =>
      verificationStatus?.toLowerCase() == 'rejected' ||
      verificationStatus == '3';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'paymentDate': paymentDate.toIso8601String(),
      'amount': amount,
      'paymentMethod': paymentMethod.toApiValue(),
      'paymentMethodDisplay': paymentMethodDisplay,
      'referenceNo': referenceNo,
      'notes': notes,
      if (receiptImageUrl != null) 'receiptImageUrl': receiptImageUrl,
      'verificationStatus': verificationStatus,
      'verificationNotes': verificationNotes,
      'verifiedAt': verifiedAt?.toIso8601String(),
    };
  }
}

class OrderDetailsDto {
  final int orderId;
  final String orderNumber;
  final int clientId;
  final String clientName;
  final String? clientPhone;
  final int clientOrdersCount;
  final int factoryId;
  final String factoryName;
  final String? factoryPhone;
  final int concreteTypeId;
  final String concreteTypeName;
  final int concreteStrength;
  final bool isCustomConcreteType;
  final String? customConcreteDescription;
  final int quoteVersion;
  final DateTime? quotedAt;
  final DateTime? quoteExpiresAt;
  final String? quoteTerms;
  final DateTime? quoteViewedAt;
  final DateTime? clientApprovedAt;
  final String? rejectionCategory;
  final String? rejectionReason;
  final int? suggestedConcreteTypeId;
  final String? projectName;
  final String? projectOwnerName;
  final String? siteArea;
  final String? siteDescription;
  final String? landmarks;
  final String? supervisorName;
  final String? supervisorPhone;
  final CementType cementType;
  final AggregateSize aggregateSize;
  final Admixture admixture;
  final SlabType slabType;
  final double quantity;
  final double? actualDeliveredQuantity;
  final String? deliveryNotes;
  final bool isCreditSale;
  final DateTime? creditDueDate;
  final bool needPump;
  final int? floorNumber;
  final double? unitPrice;
  final bool isManuallyPriced;
  final double? totalPrice;
  final double? totalDiscountAmount;
  final double? netAmount;
  final DateTime? pouringDate;
  final TransportMethod transportMethod;
  final int? driverId;
  final String? driverName;
  final String? driverPhone;
  final String? truckPlate;
  final OrderStatus status;
  final String? notes;
  final double? latitude;
  final double? longitude;
  final List<OrderPaymentDto> payments;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deliveredAt;
  final DateTime? closedAt;
  final bool isStale;

  OrderDetailsDto({
    required this.orderId,
    required this.orderNumber,
    required this.clientId,
    required this.clientName,
    required this.clientPhone,
    this.clientOrdersCount = 0,
    required this.factoryId,
    required this.factoryName,
    this.factoryPhone,
    required this.concreteTypeId,
    required this.concreteTypeName,
    this.concreteStrength = 0,
    this.isCustomConcreteType = false,
    this.customConcreteDescription,
    this.quoteVersion = 0,
    this.quotedAt,
    this.quoteExpiresAt,
    this.quoteTerms,
    this.quoteViewedAt,
    this.clientApprovedAt,
    this.rejectionCategory,
    this.rejectionReason,
    this.suggestedConcreteTypeId,
    this.projectName,
    this.projectOwnerName,
    this.siteArea,
    this.siteDescription,
    this.landmarks,
    this.supervisorName,
    this.supervisorPhone,
    this.cementType = CementType.ordinary,
    this.aggregateSize = AggregateSize.size20mm,
    this.admixture = Admixture.plasticizer,
    required this.slabType,
    required this.quantity,
    this.actualDeliveredQuantity,
    this.deliveryNotes,
    this.isCreditSale = false,
    this.creditDueDate,
    required this.needPump,
    this.floorNumber,
    this.unitPrice,
    this.totalPrice,
    this.totalDiscountAmount,
    this.netAmount,
    this.pouringDate,
    required this.transportMethod,
    this.driverId,
    this.driverName,
    this.driverPhone,
    this.truckPlate,
    required this.status,
    this.notes,
    this.latitude,
    this.longitude,
    this.payments = const [],
    this.isManuallyPriced = false,
    this.createdAt,
    this.updatedAt,
    this.deliveredAt,
    this.closedAt,
    this.isStale = false,
  });

  bool get isPriced => unitPrice != null;
  bool get hasDriverAssigned => driverId != null;

  /// يُستبعد من إجمالي المدفوعات أي دفعة تم رفضها رسمياً (Rejected / 3)
  double get paidAmount => payments
      .where((p) => !p.isRejected)
      .fold(0.0, (sum, p) => sum + p.amount);

  double get remainingAmount {
    final net = netAmount ?? totalPrice ?? 0.0;
    final rem = net - paidAmount;
    return rem > 0 ? rem : 0.0;
  }

  OrderDetailsDto copyWith({
    bool? isStale,
  }) {
    return OrderDetailsDto(
      orderId: orderId,
      orderNumber: orderNumber,
      clientId: clientId,
      clientName: clientName,
      clientPhone: clientPhone,
      clientOrdersCount: clientOrdersCount,
      factoryId: factoryId,
      factoryName: factoryName,
      factoryPhone: factoryPhone,
      concreteTypeId: concreteTypeId,
      concreteTypeName: concreteTypeName,
      concreteStrength: concreteStrength,
      isCustomConcreteType: isCustomConcreteType,
      customConcreteDescription: customConcreteDescription,
      quoteVersion: quoteVersion,
      quotedAt: quotedAt,
      quoteExpiresAt: quoteExpiresAt,
      quoteTerms: quoteTerms,
      quoteViewedAt: quoteViewedAt,
      clientApprovedAt: clientApprovedAt,
      rejectionCategory: rejectionCategory,
      rejectionReason: rejectionReason,
      suggestedConcreteTypeId: suggestedConcreteTypeId,
      projectName: projectName,
      projectOwnerName: projectOwnerName,
      siteArea: siteArea,
      siteDescription: siteDescription,
      landmarks: landmarks,
      supervisorName: supervisorName,
      supervisorPhone: supervisorPhone,
      cementType: cementType,
      aggregateSize: aggregateSize,
      admixture: admixture,
      slabType: slabType,
      quantity: quantity,
      actualDeliveredQuantity: actualDeliveredQuantity,
      deliveryNotes: deliveryNotes,
      isCreditSale: isCreditSale,
      creditDueDate: creditDueDate,
      needPump: needPump,
      floorNumber: floorNumber,
      unitPrice: unitPrice,
      totalPrice: totalPrice,
      totalDiscountAmount: totalDiscountAmount,
      netAmount: netAmount,
      pouringDate: pouringDate,
      transportMethod: transportMethod,
      driverId: driverId,
      driverName: driverName,
      driverPhone: driverPhone,
      truckPlate: truckPlate,
      status: status,
      notes: notes,
      latitude: latitude,
      longitude: longitude,
      payments: payments,
      isManuallyPriced: isManuallyPriced,
      createdAt: createdAt,
      updatedAt: updatedAt,
      deliveredAt: deliveredAt,
      closedAt: closedAt,
      isStale: isStale ?? this.isStale,
    );
  }

  factory OrderDetailsDto.fromJson(Map<String, dynamic> json) {
    var rawPayments = json['payments'] as List<dynamic>? ?? [];
    List<OrderPaymentDto> paymentsList = rawPayments
        .map((p) => OrderPaymentDto.fromJson(p as Map<String, dynamic>))
        .toList();

    return OrderDetailsDto(
      orderId: json['orderId'] as int,
      orderNumber: json['orderNumber'] as String,
      clientId: json['clientId'] as int,
      clientName: json['clientName'] as String,
      clientPhone: json['clientPhone'] as String?,
      clientOrdersCount: json['clientOrdersCount'] as int? ?? 0,
      factoryId: json['factoryId'] as int,
      factoryName: json['factoryName'] as String,
      factoryPhone: json['factoryPhone'] as String?,
      concreteTypeId: json['concreteTypeId'] as int? ?? 0,
      concreteTypeName: json['concreteTypeName'] as String? ?? '',
      concreteStrength: json['concreteStrength'] as int? ?? 0,
      isCustomConcreteType: json['isCustomConcreteType'] as bool? ?? false,
      customConcreteDescription: json['customConcreteDescription'] as String?,
      quoteVersion: json['quoteVersion'] as int? ?? 0,
      quotedAt: json['quotedAt'] != null
          ? DateTime.tryParse(json['quotedAt'] as String)
          : null,
      quoteExpiresAt: json['quoteExpiresAt'] != null
          ? DateTime.tryParse(json['quoteExpiresAt'] as String)
          : null,
      quoteTerms: json['quoteTerms'] as String?,
      quoteViewedAt: json['quoteViewedAt'] != null
          ? DateTime.tryParse(json['quoteViewedAt'] as String)
          : null,
      clientApprovedAt: json['clientApprovedAt'] != null
          ? DateTime.tryParse(json['clientApprovedAt'] as String)
          : null,
      rejectionCategory: json['rejectionCategory']?.toString(),
      rejectionReason: json['rejectionReason'] as String?,
      suggestedConcreteTypeId: json['suggestedConcreteTypeId'] as int?,
      projectName: json['projectName'] as String?,
      projectOwnerName: json['projectOwnerName'] as String?,
      siteArea: json['siteArea'] as String?,
      siteDescription: json['siteDescription'] as String?,
      landmarks: json['landmarks'] as String?,
      supervisorName: json['supervisorName'] as String?,
      supervisorPhone: json['supervisorPhone'] as String?,
      cementType: CementType.fromApiValue(json['cementType']),
      aggregateSize: AggregateSize.fromApiValue(json['aggregateSize']),
      admixture: Admixture.fromApiValue(json['admixture']),
      slabType: SlabType.fromApiValue(json['slabType']),
      quantity: (json['quantity'] as num).toDouble(),
      actualDeliveredQuantity:
          (json['actualDeliveredQuantity'] as num?)?.toDouble(),
      deliveryNotes: json['deliveryNotes'] as String?,
      isCreditSale: json['isCreditSale'] as bool? ?? false,
      creditDueDate: json['creditDueDate'] != null
          ? DateTime.tryParse(json['creditDueDate'] as String)
          : null,
      needPump: json['needPump'] as bool,
      floorNumber: json['floorNumber'] as int?,
      unitPrice: (json['unitPrice'] as num?)?.toDouble(),
      isManuallyPriced: json['isManuallyPriced'] as bool? ?? false,
      totalPrice: (json['totalPrice'] as num?)?.toDouble(),
      totalDiscountAmount: (json['totalDiscountAmount'] as num?)?.toDouble(),
      netAmount: (json['netAmount'] as num?)?.toDouble(),
      pouringDate: json['pouringDate'] != null
          ? DateTime.tryParse(json['pouringDate'] as String)
          : null,
      transportMethod: TransportMethod.fromApiValue(json['transportMethod']),
      driverId: json['driverId'] as int?,
      driverName: json['driverName'] as String?,
      driverPhone: json['driverPhone'] as String?,
      truckPlate: json['truckPlate'] as String?,
      status: OrderStatus.fromApiValue(json['status']),
      notes: json['notes'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      payments: paymentsList,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
      deliveredAt: json['deliveredAt'] != null
          ? DateTime.tryParse(json['deliveredAt'] as String)
          : null,
      closedAt: json['closedAt'] != null
          ? DateTime.tryParse(json['closedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'orderNumber': orderNumber,
      'clientId': clientId,
      'clientName': clientName,
      'clientPhone': clientPhone,
      'clientOrdersCount': clientOrdersCount,
      'factoryId': factoryId,
      'factoryName': factoryName,
      if (factoryPhone != null) 'factoryPhone': factoryPhone,
      'concreteTypeId': concreteTypeId,
      'concreteTypeName': concreteTypeName,
      'concreteStrength': concreteStrength,
      'isCustomConcreteType': isCustomConcreteType,
      if (customConcreteDescription != null)
        'customConcreteDescription': customConcreteDescription,
      'quoteVersion': quoteVersion,
      if (quotedAt != null) 'quotedAt': quotedAt!.toIso8601String(),
      if (quoteExpiresAt != null)
        'quoteExpiresAt': quoteExpiresAt!.toIso8601String(),
      if (quoteTerms != null) 'quoteTerms': quoteTerms,
      if (quoteViewedAt != null)
        'quoteViewedAt': quoteViewedAt!.toIso8601String(),
      if (clientApprovedAt != null)
        'clientApprovedAt': clientApprovedAt!.toIso8601String(),
      if (rejectionCategory != null) 'rejectionCategory': rejectionCategory,
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      if (suggestedConcreteTypeId != null)
        'suggestedConcreteTypeId': suggestedConcreteTypeId,
      'projectName': projectName,
      'projectOwnerName': projectOwnerName,
      'siteArea': siteArea,
      'siteDescription': siteDescription,
      'landmarks': landmarks,
      if (supervisorName != null) 'supervisorName': supervisorName,
      if (supervisorPhone != null) 'supervisorPhone': supervisorPhone,
      'cementType': cementType.toApiValue(),
      'aggregateSize': aggregateSize.toApiValue(),
      'admixture': admixture.toApiValue(),
      'slabType': slabType.toApiValue(),
      'quantity': quantity,
      if (actualDeliveredQuantity != null)
        'actualDeliveredQuantity': actualDeliveredQuantity,
      if (deliveryNotes != null) 'deliveryNotes': deliveryNotes,
      'isCreditSale': isCreditSale,
      if (creditDueDate != null)
        'creditDueDate': creditDueDate!.toIso8601String(),
      'needPump': needPump,
      'floorNumber': floorNumber,
      'unitPrice': unitPrice,
      'isManuallyPriced': isManuallyPriced,
      'totalPrice': totalPrice,
      'totalDiscountAmount': totalDiscountAmount,
      'netAmount': netAmount,
      'pouringDate': pouringDate?.toIso8601String(),
      'transportMethod': transportMethod.toApiValue(),
      'driverId': driverId,
      'driverName': driverName,
      'driverPhone': driverPhone,
      'truckPlate': truckPlate,
      'status': status.toApiValue(),
      'notes': notes,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'payments': payments.map((p) => p.toJson()).toList(),
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      if (deliveredAt != null) 'deliveredAt': deliveredAt!.toIso8601String(),
      if (closedAt != null) 'closedAt': closedAt!.toIso8601String(),
    };
  }
}
