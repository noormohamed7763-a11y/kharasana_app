import '../../../../core/utils/api_enums.dart';

/// حالة النموذج غير القابلة للتغيير
class OrderDraft {
  final int? factoryId;
  final String? factoryName;
  final int? concreteTypeId;
  final String? concreteTypeName;
  final double? concreteUnitPrice;
  final bool isCustomConcreteType;
  final String? customConcreteName;
  final String? customStrength;
  final String? customConcreteDescription;
  final String? projectName;
  final String? projectOwnerName;
  final String? siteArea;
  final String? siteDescription;
  final String? landmarks;
  final SlabType slabType;
  final CementType cementType;
  final AggregateSize aggregateSize;
  final Admixture admixture;
  final double? quantity;
  final bool needPump;
  final int? floorNumber;
  final DateTime? pouringDate;
  final TransportMethod transportMethod;
  final String? supervisorName;
  final String? supervisorPhone;
  final double? latitude;
  final double? longitude;
  final String? notes;
  final bool isCreditSale;
  final DateTime? creditDueDate;

  const OrderDraft({
    this.factoryId,
    this.factoryName,
    this.concreteTypeId,
    this.concreteTypeName,
    this.concreteUnitPrice,
    this.isCustomConcreteType = false,
    this.customConcreteName,
    this.customStrength,
    this.customConcreteDescription,
    this.projectName,
    this.projectOwnerName,
    this.siteArea,
    this.siteDescription,
    this.landmarks,
    this.slabType = SlabType.foundation,
    this.cementType = CementType.ordinary,
    this.aggregateSize = AggregateSize.size20mm,
    this.admixture = Admixture.plasticizer,
    this.quantity,
    this.needPump = false,
    this.floorNumber,
    this.pouringDate,
    this.transportMethod = TransportMethod.factoryTransport,
    this.supervisorName,
    this.supervisorPhone,
    this.latitude,
    this.longitude,
    this.notes,
    this.isCreditSale = false,
    this.creditDueDate,
  });

  double? get estimatedTotal => (quantity != null && concreteUnitPrice != null)
      ? quantity! * concreteUnitPrice!
      : null;

  OrderDraft copyWith({
    int? factoryId,
    String? factoryName,
    int? concreteTypeId,
    String? concreteTypeName,
    double? concreteUnitPrice,
    bool clearConcreteType = false,
    bool? isCustomConcreteType,
    String? customConcreteName,
    String? customStrength,
    String? customConcreteDescription,
    bool clearCustomConcrete = false,
    String? projectName,
    String? projectOwnerName,
    String? siteArea,
    String? siteDescription,
    String? landmarks,
    SlabType? slabType,
    CementType? cementType,
    AggregateSize? aggregateSize,
    Admixture? admixture,
    double? quantity,
    bool clearQuantity = false,
    bool? needPump,
    int? floorNumber,
    bool clearFloorNumber = false,
    DateTime? pouringDate,
    TransportMethod? transportMethod,
    String? supervisorName,
    String? supervisorPhone,
    double? latitude,
    double? longitude,
    String? notes,
    bool? isCreditSale,
    DateTime? creditDueDate,
    bool clearCreditDueDate = false,
  }) {
    return OrderDraft(
      factoryId: factoryId ?? this.factoryId,
      factoryName: factoryName ?? this.factoryName,
      concreteTypeId:
          clearConcreteType ? null : (concreteTypeId ?? this.concreteTypeId),
      concreteTypeName: clearConcreteType
          ? null
          : (concreteTypeName ?? this.concreteTypeName),
      concreteUnitPrice: clearConcreteType
          ? null
          : (concreteUnitPrice ?? this.concreteUnitPrice),
      isCustomConcreteType: clearCustomConcrete
          ? false
          : (isCustomConcreteType ?? this.isCustomConcreteType),
      customConcreteName: clearCustomConcrete
          ? null
          : (customConcreteName ?? this.customConcreteName),
      customStrength:
          clearCustomConcrete ? null : (customStrength ?? this.customStrength),
      customConcreteDescription: clearCustomConcrete
          ? null
          : (customConcreteDescription ?? this.customConcreteDescription),
      projectName: projectName ?? this.projectName,
      projectOwnerName: projectOwnerName ?? this.projectOwnerName,
      siteArea: siteArea ?? this.siteArea,
      siteDescription: siteDescription ?? this.siteDescription,
      landmarks: landmarks ?? this.landmarks,
      slabType: slabType ?? this.slabType,
      cementType: cementType ?? this.cementType,
      aggregateSize: aggregateSize ?? this.aggregateSize,
      admixture: admixture ?? this.admixture,
      quantity: clearQuantity ? null : (quantity ?? this.quantity),
      needPump: needPump ?? this.needPump,
      floorNumber: clearFloorNumber ? null : (floorNumber ?? this.floorNumber),
      pouringDate: pouringDate ?? this.pouringDate,
      transportMethod: transportMethod ?? this.transportMethod,
      supervisorName: supervisorName ?? this.supervisorName,
      supervisorPhone: supervisorPhone ?? this.supervisorPhone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      notes: notes ?? this.notes,
      isCreditSale: isCreditSale ?? this.isCreditSale,
      creditDueDate:
          clearCreditDueDate ? null : (creditDueDate ?? this.creditDueDate),
    );
  }

  bool get isFactoryAndTypeValid =>
      factoryId != null &&
      (isCustomConcreteType
          ? (customConcreteDescription != null &&
              customConcreteDescription!.trim().isNotEmpty)
          : concreteTypeId != null);
  bool get isSiteAndTechnicalValid =>
      quantity != null && quantity! > 0 && (!needPump || floorNumber != null);
  bool get isReadyToSubmit => isFactoryAndTypeValid && isSiteAndTechnicalValid;

  Map<String, dynamic> toJson() => {
        'factoryId': factoryId,
        'factoryName': factoryName,
        'concreteTypeId': concreteTypeId,
        'concreteTypeName': concreteTypeName,
        'concreteUnitPrice': concreteUnitPrice,
        'isCustomConcreteType': isCustomConcreteType,
        'customConcreteName': customConcreteName,
        'customStrength': customStrength,
        'customConcreteDescription': customConcreteDescription,
        'projectName': projectName,
        'projectOwnerName': projectOwnerName,
        'siteArea': siteArea,
        'siteDescription': siteDescription,
        'landmarks': landmarks,
        'slabType': slabType.index,
        'cementType': cementType.index,
        'aggregateSize': aggregateSize.index,
        'admixture': admixture.index,
        'quantity': quantity,
        'needPump': needPump,
        'floorNumber': floorNumber,
        'pouringDate': pouringDate?.toIso8601String(),
        'transportMethod': transportMethod.index,
        'supervisorName': supervisorName,
        'supervisorPhone': supervisorPhone,
        'latitude': latitude,
        'longitude': longitude,
        'notes': notes,
        'isCreditSale': isCreditSale,
        'creditDueDate': creditDueDate?.toIso8601String(),
      };

  factory OrderDraft.fromJson(Map<String, dynamic> json) => OrderDraft(
        factoryId: json['factoryId'],
        factoryName: json['factoryName'],
        concreteTypeId: json['concreteTypeId'],
        concreteTypeName: json['concreteTypeName'],
        concreteUnitPrice: json['concreteUnitPrice']?.toDouble(),
        isCustomConcreteType: json['isCustomConcreteType'] ?? false,
        customConcreteName: json['customConcreteName'],
        customStrength: json['customStrength'],
        customConcreteDescription: json['customConcreteDescription'],
        projectName: json['projectName'],
        projectOwnerName: json['projectOwnerName'],
        siteArea: json['siteArea'],
        siteDescription: json['siteDescription'],
        landmarks: json['landmarks'],
        slabType: SlabType.values[json['slabType'] ?? 0],
        cementType: CementType.values[json['cementType'] ?? 0],
        aggregateSize: AggregateSize.values[json['aggregateSize'] ?? 0],
        admixture: Admixture.values[json['admixture'] ?? 0],
        quantity: json['quantity']?.toDouble(),
        needPump: json['needPump'] ?? false,
        floorNumber: json['floorNumber'],
        pouringDate: json['pouringDate'] != null
            ? DateTime.parse(json['pouringDate'])
            : null,
        transportMethod: TransportMethod.values[json['transportMethod'] ?? 0],
        supervisorName: json['supervisorName'],
        supervisorPhone: json['supervisorPhone'],
        latitude: json['latitude']?.toDouble(),
        longitude: json['longitude']?.toDouble(),
        notes: json['notes'],
        isCreditSale: json['isCreditSale'] ?? false,
        creditDueDate: json['creditDueDate'] != null
            ? DateTime.tryParse(json['creditDueDate'] as String)
            : null,
      );
}
