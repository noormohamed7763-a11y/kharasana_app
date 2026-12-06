import '../../../../core/utils/api_enums.dart';

class CreateOrderDto {
  final int clientId;
  final int factoryId;
  final int concreteTypeId;
  final bool isCustomConcreteType;
  final String? customConcreteName;
  final int? customStrength;
  final String? customConcreteDescription;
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
  final bool needPump;
  final int? floorNumber;
  final DateTime? pouringDate;
  final TransportMethod transportMethod;
  final String? notes;
  final double? latitude;
  final double? longitude;
  final bool isCreditSale;
  final DateTime? creditDueDate;

  CreateOrderDto({
    required this.clientId,
    required this.factoryId,
    required this.concreteTypeId,
    this.isCustomConcreteType = false,
    this.customConcreteName,
    this.customStrength,
    this.customConcreteDescription,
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
    required this.needPump,
    this.floorNumber,
    this.pouringDate,
    required this.transportMethod,
    this.notes,
    this.latitude,
    this.longitude,
    this.isCreditSale = false,
    this.creditDueDate,
  });

  factory CreateOrderDto.fromJson(Map<String, dynamic> json) {
    return CreateOrderDto(
      clientId: json['clientId'] as int,
      factoryId: json['factoryId'] as int,
      concreteTypeId: json['concreteTypeId'] as int? ?? 0,
      isCustomConcreteType: json['isCustomConcreteType'] as bool? ?? false,
      customConcreteName: json['customConcreteName'] as String?,
      customStrength: json['customStrength'] as int?,
      customConcreteDescription: json['customConcreteDescription'] as String?,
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
      needPump: json['needPump'] as bool,
      floorNumber: json['floorNumber'] as int?,
      pouringDate: json['pouringDate'] != null
          ? DateTime.tryParse(json['pouringDate'] as String)
          : null,
      transportMethod: TransportMethod.fromApiValue(json['transportMethod']),
      notes: json['notes'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isCreditSale: json['isCreditSale'] as bool? ?? false,
      creditDueDate: json['creditDueDate'] != null
          ? DateTime.tryParse(json['creditDueDate'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'clientId': clientId,
      'factoryId': factoryId,
      'concreteTypeId': concreteTypeId,
      'isCustomConcreteType': isCustomConcreteType,
      if (customConcreteName != null) 'customConcreteName': customConcreteName,
      if (customStrength != null) 'customStrength': customStrength,
      if (customConcreteDescription != null)
        'customConcreteDescription': customConcreteDescription,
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
      'needPump': needPump,
      'floorNumber': floorNumber,
      'pouringDate': pouringDate?.toIso8601String(),
      'transportMethod': transportMethod.toApiValue(),
      'notes': notes,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'isCreditSale': isCreditSale,
      if (creditDueDate != null)
        'creditDueDate': creditDueDate!.toIso8601String(),
    };
  }
}

class CreateOrderResponseDto {
  final int orderId;
  CreateOrderResponseDto({required this.orderId});

  factory CreateOrderResponseDto.fromJson(Map<String, dynamic> json) {
    return CreateOrderResponseDto(orderId: json['orderId'] as int);
  }
}
