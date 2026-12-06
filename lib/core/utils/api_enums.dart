import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

// ---------------- UserRole ----------------
enum UserRole {
  admin,
  factoryAdmin,
  factoryEmployee,
  driver,
  client;

  static UserRole fromApiString(String value) {
    return switch (value) {
      'Admin' => UserRole.admin,
      'FactoryAdmin' => UserRole.factoryAdmin,
      'FactoryEmployee' => UserRole.factoryEmployee,
      'Driver' => UserRole.driver,
      'Client' => UserRole.client,
      _ => throw ArgumentError('Unknown UserRole: $value'),
    };
  }

  String get arabicLabel => switch (this) {
        UserRole.admin => 'مدير النظام',
        UserRole.factoryAdmin => 'مدير مصنع',
        UserRole.factoryEmployee => 'موظف مصنع',
        UserRole.driver => 'سائق',
        UserRole.client => 'عميل',
      };
}

// ---------------- DriverStatus ----------------
enum DriverStatus {
  available,
  busy,
  offline;

  /// يرسل القيمة المطابقة لـ ASP.NET Core Enum:
  /// Unset = 0, Available = 1, Busy = 2, Offline = 3
  int toApiValue() => switch (this) {
        DriverStatus.available => 1,
        DriverStatus.busy => 2,
        DriverStatus.offline => 3,
      };

  static DriverStatus fromApiValue(dynamic value) {
    if (value is int) {
      return switch (value) {
        1 => DriverStatus.available,
        2 => DriverStatus.busy,
        3 => DriverStatus.offline,
        _ => DriverStatus.offline,
      };
    }
    if (value is String) {
      final asInt = int.tryParse(value);
      if (asInt != null) return fromApiValue(asInt);
      return switch (value.toLowerCase()) {
        'available' => DriverStatus.available,
        'busy' => DriverStatus.busy,
        'offline' => DriverStatus.offline,
        _ => DriverStatus.offline,
      };
    }
    return DriverStatus.offline;
  }

  String get arabicLabel => switch (this) {
        DriverStatus.available => 'متاح',
        DriverStatus.busy => 'مشغول',
        DriverStatus.offline => 'غير متصل',
      };

  Color get color => switch (this) {
        DriverStatus.available => AppColors.success,
        DriverStatus.busy => AppColors.warning,
        DriverStatus.offline => AppColors.neutralBadge,
      };

  /// أيقونة مميّزة لكل حالة، فلا تُحمَل المعلومة على اللون وحده.
  IconData get icon => switch (this) {
        DriverStatus.available => Icons.check_circle_outline_rounded,
        DriverStatus.busy => Icons.local_shipping_rounded,
        DriverStatus.offline => Icons.cloud_off_rounded,
      };
}

// ---------------- TransportMethod ----------------
enum TransportMethod {
  factoryTransport,
  clientOwnTransport;

  static TransportMethod fromApiValue(dynamic value) {
    if (value is int && value >= 0 && value < TransportMethod.values.length) {
      return TransportMethod.values[value];
    }
    if (value is String) {
      final asInt = int.tryParse(value);
      if (asInt != null &&
          asInt >= 0 &&
          asInt < TransportMethod.values.length) {
        return TransportMethod.values[asInt];
      }
      return switch (value.trim().toLowerCase()) {
        'clientowntransport' => TransportMethod.clientOwnTransport,
        _ => TransportMethod.factoryTransport,
      };
    }
    return TransportMethod.factoryTransport;
  }

  int toApiValue() => index;

  String get arabicLabel => switch (this) {
        TransportMethod.factoryTransport => 'نقل عبر المصنع',
        TransportMethod.clientOwnTransport => 'نقل ذاتي (العميل)',
      };

  /// كانت الأيقونة إيموجي داخل النصّ نفسه (‏🚛 و🚗). ذلك خطأ لثلاثة أسباب:
  /// شكل الإيموجي يتغيّر بين أندرويد و‏iOS وبين إصداراتهما فتفقد الهوية
  /// تماسكها؛ وقارئ الشاشة ينطق اسمه الكامل ("شاحنة ثقيلة") قبل النصّ
  /// المفيد؛ ولا يمكن تلوينه ولا قياسه مع سلّم الخط. الأيقونة تخرج من
  /// النصّ إلى طبقة العرض.
  IconData get icon => switch (this) {
        TransportMethod.factoryTransport => Icons.local_shipping_rounded,
        TransportMethod.clientOwnTransport => Icons.directions_car_rounded,
      };
}

// ---------------- SlabType ----------------
enum SlabType {
  foundation,
  columns,
  beams,
  roof,
  other,
  hordiRoof,
  groundTank,
  blinding;

  static SlabType fromApiValue(dynamic value) {
    if (value is int) {
      if (value < 0 || value >= SlabType.values.length) {
        throw ArgumentError.value(value, 'value', 'Unknown SlabType index');
      }
      return SlabType.values[value];
    }

    if (value is String) return fromApiString(value);

    throw ArgumentError('Unknown SlabType: $value');
  }

  static SlabType fromApiString(String value) {
    return switch (value.trim().toLowerCase()) {
      'foundation' => SlabType.foundation,
      'columns' => SlabType.columns,
      'beams' => SlabType.beams,
      'roof' => SlabType.roof,
      'other' => SlabType.other,
      'hordiroof' => SlabType.hordiRoof,
      'groundtank' => SlabType.groundTank,
      'blinding' => SlabType.blinding,
      _ => throw ArgumentError('Unknown SlabType: $value'),
    };
  }

  int toApiValue() => index;

  String get arabicLabel => switch (this) {
        SlabType.foundation => 'قواعد وأساسات',
        SlabType.columns => 'أعمدة ورقاب',
        SlabType.beams => 'ميدات وجسور',
        SlabType.roof => 'سقف عادي / فلات',
        SlabType.other => 'أخرى',
        SlabType.hordiRoof => 'سقف هوردي',
        SlabType.groundTank => 'خزان أرضي (صندقة)',
        SlabType.blinding => 'صبة نظافة / أرضيات',
      };
}

// ---------------- OrderStatus ----------------
enum OrderStatus {
  newOrder,
  pending,
  approved,
  rejected,
  cancelled,
  onTheWay,
  delivered,
  closed,
  scheduled,
  awaitingFactoryQuote,
  awaitingClientApproval,
  clientRejectedQuote,
  quoteExpired;

  static OrderStatus fromApiValue(dynamic value) {
    if (value is int) {
      if (value < 0 || value >= OrderStatus.values.length) {
        throw ArgumentError.value(value, 'value', 'Unknown OrderStatus index');
      }
      return OrderStatus.values[value];
    }

    if (value is String) {
      final asInt = int.tryParse(value);
      if (asInt != null) {
        if (asInt < 0 || asInt >= OrderStatus.values.length) {
          throw ArgumentError.value(
              asInt, 'value', 'Unknown OrderStatus index');
        }
        return OrderStatus.values[asInt];
      }

      return switch (value) {
        'New' => OrderStatus.newOrder,
        'Scheduled' => OrderStatus.scheduled,
        'Pending' => OrderStatus.pending,
        'Approved' => OrderStatus.approved,
        'Rejected' => OrderStatus.rejected,
        'Cancelled' => OrderStatus.cancelled,
        'OnTheWay' => OrderStatus.onTheWay,
        'Delivered' => OrderStatus.delivered,
        'Closed' => OrderStatus.closed,
        'AwaitingFactoryQuote' => OrderStatus.awaitingFactoryQuote,
        'AwaitingClientApproval' => OrderStatus.awaitingClientApproval,
        'ClientRejectedQuote' => OrderStatus.clientRejectedQuote,
        'QuoteExpired' => OrderStatus.quoteExpired,
        _ => throw ArgumentError('Unknown OrderStatus: $value'),
      };
    }

    throw ArgumentError('Unknown OrderStatus: $value');
  }

  String toApiValue() => switch (this) {
        OrderStatus.newOrder => 'New',
        OrderStatus.scheduled => 'Scheduled',
        OrderStatus.pending => 'Pending',
        OrderStatus.approved => 'Approved',
        OrderStatus.rejected => 'Rejected',
        OrderStatus.cancelled => 'Cancelled',
        OrderStatus.onTheWay => 'OnTheWay',
        OrderStatus.delivered => 'Delivered',
        OrderStatus.closed => 'Closed',
        OrderStatus.awaitingFactoryQuote => 'AwaitingFactoryQuote',
        OrderStatus.awaitingClientApproval => 'AwaitingClientApproval',
        OrderStatus.clientRejectedQuote => 'ClientRejectedQuote',
        OrderStatus.quoteExpired => 'QuoteExpired',
      };

  String get arabicLabel => switch (this) {
        OrderStatus.newOrder => 'طلب جديد',
        OrderStatus.scheduled => 'مجدول',
        OrderStatus.pending => 'قيد المراجعة',
        OrderStatus.approved => 'تمت الموافقة',
        OrderStatus.rejected => 'مرفوض',
        OrderStatus.cancelled => 'ملغي',
        OrderStatus.onTheWay => 'في الطريق',
        OrderStatus.delivered => 'تم التسليم',
        OrderStatus.closed => 'مكتمل',
        OrderStatus.awaitingFactoryQuote => 'بانتظار تسعير المصنع',
        OrderStatus.awaitingClientApproval => 'بانتظار موافقتك على السعر',
        OrderStatus.clientRejectedQuote => 'مرفوض من العميل',
        OrderStatus.quoteExpired => 'منتهي صلاحية العرض',
      };

  Color get color => switch (this) {
        OrderStatus.newOrder => AppColors.neutralBadge,
        OrderStatus.scheduled => AppColors.warning,
        OrderStatus.pending => AppColors.warning,
        OrderStatus.approved => AppColors.info,
        OrderStatus.rejected => AppColors.error,
        OrderStatus.cancelled => AppColors.error,
        OrderStatus.onTheWay => AppColors.info,
        OrderStatus.delivered => AppColors.success,
        OrderStatus.closed => AppColors.success,
        OrderStatus.awaitingFactoryQuote => AppColors.warning,
        OrderStatus.awaitingClientApproval => AppColors.info,
        OrderStatus.clientRejectedQuote => AppColors.error,
        OrderStatus.quoteExpired => AppColors.neutralBadge,
      };

  Color get backgroundColor => switch (this) {
        OrderStatus.newOrder => AppColors.neutralBadgeBg,
        OrderStatus.scheduled => AppColors.warningBg,
        OrderStatus.pending => AppColors.warningBg,
        OrderStatus.approved => AppColors.infoBg,
        OrderStatus.rejected => AppColors.errorBg,
        OrderStatus.cancelled => AppColors.errorBg,
        OrderStatus.onTheWay => AppColors.infoBg,
        OrderStatus.delivered => AppColors.successBg,
        OrderStatus.closed => AppColors.successBg,
        OrderStatus.awaitingFactoryQuote => AppColors.warningBg,
        OrderStatus.awaitingClientApproval => AppColors.infoBg,
        OrderStatus.clientRejectedQuote => AppColors.errorBg,
        OrderStatus.quoteExpired => AppColors.neutralBadgeBg,
      };

  /// أيقونة مميّزة لكل حالة.
  IconData get icon => switch (this) {
        OrderStatus.newOrder => Icons.fiber_new_rounded,
        OrderStatus.scheduled => Icons.calendar_month_rounded,
        OrderStatus.pending => Icons.hourglass_top_rounded,
        OrderStatus.approved => Icons.verified_outlined,
        OrderStatus.rejected => Icons.block_rounded,
        OrderStatus.cancelled => Icons.remove_circle_outline_rounded,
        OrderStatus.onTheWay => Icons.local_shipping_rounded,
        OrderStatus.delivered => Icons.check_circle_outline_rounded,
        OrderStatus.closed => Icons.task_alt_rounded,
        OrderStatus.awaitingFactoryQuote => Icons.request_quote_outlined,
        OrderStatus.awaitingClientApproval => Icons.price_check_rounded,
        OrderStatus.clientRejectedQuote => Icons.replay_circle_filled_outlined,
        OrderStatus.quoteExpired => Icons.timer_off_outlined,
      };
}

// ---------------- PaymentMethod ----------------
enum PaymentMethod {
  cash,
  kareemiTransfer,
  bankDeposit,
  mobileMoney,
  check,
  other;

  /// توافقية عكسية مع أي كود سابق يشير لـ bankTransfer
  static const PaymentMethod bankTransfer = PaymentMethod.bankDeposit;

  /// مطابقة قيم الـ ASP.NET Core:
  /// Cash = 1, KareemiTransfer = 2, BankDeposit = 3, MobileMoney = 4, Cheque = 5, Other = 6
  static PaymentMethod fromApiValue(dynamic value) {
    if (value is int) {
      return switch (value) {
        1 => PaymentMethod.cash,
        2 => PaymentMethod.kareemiTransfer,
        3 => PaymentMethod.bankDeposit,
        4 => PaymentMethod.mobileMoney,
        5 => PaymentMethod.check,
        6 => PaymentMethod.other,
        _ => PaymentMethod.cash,
      };
    }
    if (value is String) {
      final asInt = int.tryParse(value);
      if (asInt != null) return fromApiValue(asInt);
      return switch (value.toLowerCase()) {
        'cash' => PaymentMethod.cash,
        'kareemitransfer' => PaymentMethod.kareemiTransfer,
        'bankdeposit' || 'banktransfer' => PaymentMethod.bankDeposit,
        'mobilemoney' => PaymentMethod.mobileMoney,
        'cheque' || 'check' => PaymentMethod.check,
        'other' => PaymentMethod.other,
        _ => PaymentMethod.cash,
      };
    }
    return PaymentMethod.cash;
  }

  int toApiValue() => switch (this) {
        PaymentMethod.cash => 1,
        PaymentMethod.kareemiTransfer => 2,
        PaymentMethod.bankDeposit => 3,
        PaymentMethod.mobileMoney => 4,
        PaymentMethod.check => 5,
        PaymentMethod.other => 6,
      };

  String get arabicLabel => switch (this) {
        PaymentMethod.cash => 'نقدي',
        PaymentMethod.kareemiTransfer => 'كريمي تحويل',
        PaymentMethod.bankDeposit => 'إيداع بنكي',
        PaymentMethod.mobileMoney => 'حوالة موبايل (محافظ إلكترونية)',
        PaymentMethod.check => 'شيك',
        PaymentMethod.other => 'أخرى',
      };
}

// ---------------- CementType ----------------
enum CementType {
  ordinary,
  sulphateResistant;

  static CementType fromApiValue(dynamic value) {
    if (value is int && value >= 0 && value < values.length) {
      return values[value];
    }
    if (value is String) {
      final asInt = int.tryParse(value);
      if (asInt != null && asInt >= 0 && asInt < values.length) {
        return values[asInt];
      }
      return switch (value.toLowerCase()) {
        'sulphateresistant' => sulphateResistant,
        _ => ordinary,
      };
    }
    return ordinary;
  }

  int toApiValue() => index;

  String get arabicLabel => switch (this) {
        ordinary => 'عادي (بورتلاندي عادي - OPC)',
        sulphateResistant => 'مقاوم للملوحة (بورتلاندي مقاوم - SRC)',
      };
}

// ---------------- AggregateSize ----------------
enum AggregateSize {
  size20mm,
  size12mm;

  static AggregateSize fromApiValue(dynamic value) {
    if (value is int && value >= 0 && value < values.length) {
      return values[value];
    }
    if (value is String) {
      final asInt = int.tryParse(value);
      if (asInt != null && asInt >= 0 && asInt < values.length) {
        return values[asInt];
      }
      return switch (value.toLowerCase()) {
        'size12mm' => size12mm,
        _ => size20mm,
      };
    }
    return size20mm;
  }

  int toApiValue() => index;

  String get arabicLabel => switch (this) {
        size20mm => 'حد أقصى 20 ملم',
        size12mm => 'حد أقصى 12 ملم',
      };
}

// ---------------- TripStatus ----------------
enum TripStatus {
  scheduled,
  departed,
  onTheWay,
  atSite,
  unloaded,
  completed,
  cancelled;

  static TripStatus fromApiValue(dynamic value) {
    if (value is int) {
      if (value >= 0 && value < TripStatus.values.length) {
        return TripStatus.values[value];
      }
      return TripStatus.scheduled;
    }
    if (value is String) {
      final asInt = int.tryParse(value);
      if (asInt != null) return fromApiValue(asInt);
      return switch (value.toLowerCase()) {
        'scheduled' => TripStatus.scheduled,
        'departed' => TripStatus.departed,
        'ontheway' => TripStatus.onTheWay,
        'atsite' => TripStatus.atSite,
        'unloaded' => TripStatus.unloaded,
        'completed' => TripStatus.completed,
        'cancelled' => TripStatus.cancelled,
        _ => TripStatus.scheduled,
      };
    }
    return TripStatus.scheduled;
  }

  int toApiValue() => index;

  String get arabicLabel => switch (this) {
        TripStatus.scheduled => 'مجدولة',
        TripStatus.departed => 'مغادرة',
        TripStatus.onTheWay => 'في الطريق',
        TripStatus.atSite => 'في الموقع',
        TripStatus.unloaded => 'تم التفريغ',
        TripStatus.completed => 'مكتملة',
        TripStatus.cancelled => 'ملغية',
      };
}

// ---------------- Admixture ----------------
enum Admixture {
  none,
  plasticizer,
  retarder,
  waterproof,
  winterAccelerator;

  static Admixture fromApiValue(dynamic value) {
    if (value is int && value >= 0 && value < values.length) {
      return values[value];
    }
    if (value is String) {
      final asInt = int.tryParse(value);
      if (asInt != null && asInt >= 0 && asInt < values.length) {
        return values[asInt];
      }
      return switch (value.toLowerCase()) {
        'plasticizer' => plasticizer,
        'retarder' => retarder,
        'waterproof' => waterproof,
        'winteraccelerator' => winterAccelerator,
        _ => none,
      };
    }
    return none;
  }

  int toApiValue() => index;

  String get arabicLabel => switch (this) {
        none => 'بدون إضافات',
        plasticizer => 'لدانة (تسهيل الضخ)',
        retarder => 'مؤخر شك (للمسافات والزحام)',
        waterproof => 'عازل مائي للخزانات',
        winterAccelerator => 'مسرّع شك شتوي (برد صنعاء)',
      };
}
