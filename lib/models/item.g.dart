// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class BarcodeItemAdapter extends TypeAdapter<BarcodeItem> {
  @override
  final int typeId = 0;

  @override
  BarcodeItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BarcodeItem(
      barcode: fields[0] as String,
      name: fields[1] as String,
      price: fields[2] as double,
      dateAdded: fields[3] as DateTime,
      description: fields[4] as String?,
      imagePath: fields[5] as String?,
      quantity: fields[6] == null ? 0 : fields[6] as int,
      category: fields[7] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, BarcodeItem obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.barcode)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.price)
      ..writeByte(3)
      ..write(obj.dateAdded)
      ..writeByte(4)
      ..write(obj.description)
      ..writeByte(5)
      ..write(obj.imagePath)
      ..writeByte(6)
      ..write(obj.quantity)
      ..writeByte(7)
      ..write(obj.category);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BarcodeItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
