import 'package:hive/hive.dart';

part 'item.g.dart';

@HiveType(typeId: 0)
class BarcodeItem extends HiveObject {
  @HiveField(0)
  String barcode;

  @HiveField(1)
  String name;

  @HiveField(2)
  double price;

  @HiveField(3)
  DateTime dateAdded;

  @HiveField(4)
  String? description;

  @HiveField(5)
  String? imagePath;

  @HiveField(6, defaultValue: 0)
  int quantity;

  @HiveField(7)
  String? category;

  BarcodeItem({
    required this.barcode,
    required this.name,
    required this.price,
    required this.dateAdded,
    this.description,
    this.imagePath,
    this.quantity = 0,
    this.category,
  });
}
