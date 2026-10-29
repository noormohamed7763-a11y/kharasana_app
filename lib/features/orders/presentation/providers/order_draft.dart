import '../../../../core/utils/api_enums.dart';

/// حالة النموذج غير القابلة للتغيير
class OrderDraft {
  final int? factoryId;
  final String? factoryName;
  final int? concreteTypeId;
  final String? concreteTypeName;
  final double? concreteUnitPrice;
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

  const OrderDraft({
    this.factoryId,
    this.factoryName,
    this.concreteTypeId,
    this.concreteTypeName,
    this.concreteUnitPrice,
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
  });

  double? get estimatedTotal =>
      (quantity != null && concreteUnitPrice != null)
          ? quantity! * concreteUnitPrice!
          : null;

  OrderDraft copyWith({
    int? factoryId,
    String? factoryName,
    int? concreteTypeId,
    String? concreteTypeName,
    double? concreteUnitPrice,
    bool clearConcreteType = false,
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
  }) {
    return OrderDraft(
      factoryId: factoryId ?? this.factoryId,
      factoryName: factoryName ?? this.factoryName,
      concreteTypeId:
          clearConcreteType ? null : (concreteTypeId ?? this.concreteTypeId),
      concreteTypeName:
          clearConcreteType ? null : (concreteTypeName ?? this.concreteTypeName),
      concreteUnitPrice:
          clearConcreteType ? null : (concreteUnitPrice ?? this.concreteUnitPrice),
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
    );
  }

  bool get isFactoryAndTypeValid => factoryId != null && concreteTypeId != null;
  bool get isSiteAndTechnicalValid =>
      quantity != null && quantity! > 0 && (!needPump || floorNumber != null);
  bool get isReadyToSubmit => isFactoryAndTypeValid && isSiteAndTechnicalValid;
}