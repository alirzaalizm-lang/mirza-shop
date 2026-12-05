/// Smaller persisted records: price history, backups, sales, purchases, logs.

class PriceHistoryEntry {
  final int id;
  final int productId;
  final int oldPrice;
  final int newPrice;

  /// 'sale' or 'purchase'
  final String kind;
  final DateTime changedAt;

  const PriceHistoryEntry({
    required this.id,
    required this.productId,
    required this.oldPrice,
    required this.newPrice,
    required this.kind,
    required this.changedAt,
  });

  factory PriceHistoryEntry.fromRow(Map<String, Object?> r) => PriceHistoryEntry(
        id: r['id'] as int,
        productId: r['product_id'] as int,
        oldPrice: (r['old_price'] as num).toInt(),
        newPrice: (r['new_price'] as num).toInt(),
        kind: (r['kind'] as String?) ?? 'sale',
        changedAt: DateTime.fromMillisecondsSinceEpoch(r['changed_at'] as int),
      );
}

/// Backup table row (spec §3.5): date, file path, app version, product count.
class BackupRecord {
  final int id;
  final DateTime createdAt;
  final String filePath;
  final String appVersion;
  final int productCount;

  /// manual | daily | weekly | exit | pre-update
  final String kind;
  final int sizeBytes;
  final bool encrypted;

  const BackupRecord({
    required this.id,
    required this.createdAt,
    required this.filePath,
    required this.appVersion,
    required this.productCount,
    required this.kind,
    required this.sizeBytes,
    required this.encrypted,
  });

  bool get isAuto => kind != 'manual';

  factory BackupRecord.fromRow(Map<String, Object?> r) => BackupRecord(
        id: r['id'] as int,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
        filePath: r['file_path'] as String,
        appVersion: r['app_version'] as String,
        productCount: r['product_count'] as int,
        kind: (r['kind'] as String?) ?? 'manual',
        sizeBytes: (r['size_bytes'] as int?) ?? 0,
        encrypted: ((r['encrypted'] as int?) ?? 0) == 1,
      );
}

class CartLine {
  final int productId;
  final String name;
  final String? imagePath;
  final String? barcode;
  final double quantity;

  /// Unit sale price (POS) or unit cost (purchase).
  final int unitPrice;
  final int purchasePrice;
  final String unit;
  final double stock;

  const CartLine({
    required this.productId,
    required this.name,
    this.imagePath,
    this.barcode,
    required this.quantity,
    required this.unitPrice,
    this.purchasePrice = 0,
    this.unit = 'piece',
    this.stock = 0,
  });

  int get lineTotal => (unitPrice * quantity).round();

  CartLine copyWith({double? quantity, int? unitPrice}) => CartLine(
        productId: productId,
        name: name,
        imagePath: imagePath,
        barcode: barcode,
        quantity: quantity ?? this.quantity,
        unitPrice: unitPrice ?? this.unitPrice,
        purchasePrice: purchasePrice,
        unit: unit,
        stock: stock,
      );
}

class SaleRecord {
  final int id;
  final DateTime createdAt;
  final int total;
  final double itemCount;
  final int profit;
  const SaleRecord({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.itemCount,
    required this.profit,
  });
  factory SaleRecord.fromRow(Map<String, Object?> r) => SaleRecord(
        id: r['id'] as int,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
        total: (r['total'] as num).toInt(),
        itemCount: (r['item_count'] as num).toDouble(),
        profit: ((r['profit'] as num?) ?? 0).toInt(),
      );
}

class PurchaseRecord {
  final int id;
  final DateTime createdAt;
  final int total;
  final double itemCount;
  final String supplier;
  const PurchaseRecord({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.itemCount,
    required this.supplier,
  });
  factory PurchaseRecord.fromRow(Map<String, Object?> r) => PurchaseRecord(
        id: r['id'] as int,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
        total: (r['total'] as num).toInt(),
        itemCount: (r['item_count'] as num).toDouble(),
        supplier: (r['supplier'] as String?) ?? '',
      );
}

class ChangeLogEntry {
  final int id;
  final int? productId;
  final String productName;
  final String operation;
  final String details;
  final DateTime changedAt;
  const ChangeLogEntry({
    required this.id,
    required this.productId,
    required this.productName,
    required this.operation,
    required this.details,
    required this.changedAt,
  });
  factory ChangeLogEntry.fromRow(Map<String, Object?> r) => ChangeLogEntry(
        id: r['id'] as int,
        productId: r['product_id'] as int?,
        productName: (r['product_name'] as String?) ?? '',
        operation: r['operation'] as String,
        details: (r['details'] as String?) ?? '',
        changedAt: DateTime.fromMillisecondsSinceEpoch(r['changed_at'] as int),
      );
}

class LogEntry {
  final int id;
  final DateTime createdAt;
  final String level;
  final String section;
  final String type;
  final String message;
  const LogEntry({
    required this.id,
    required this.createdAt,
    required this.level,
    required this.section,
    required this.type,
    required this.message,
  });
  factory LogEntry.fromRow(Map<String, Object?> r) => LogEntry(
        id: r['id'] as int,
        createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
        level: r['level'] as String,
        section: r['section'] as String,
        type: r['type'] as String,
        message: r['message'] as String,
      );
}
