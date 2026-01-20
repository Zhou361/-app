import 'package:hive/hive.dart';
import '../domain/video_model.dart';

class VideoAdapter extends TypeAdapter<Video> {
  @override
  final int typeId = 0;

  @override
  Video read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Video(
      vodId: fields[0] as dynamic,
      vodName: fields[1] as String,
      vodPic: fields[2] as String,
      vodRemarks: fields[3] as String?,
      vodArea: fields[4] as String?,
      vodYear: fields[5] as String?,
      vodContent: fields[6] as String?,
      vodPlayUrl: fields[7] as String?,
      typeId: fields[8] as dynamic,
      typeName: fields[9] as String?,
      vodTime: fields[10] as String?,
      vodHits: fields[11] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, Video obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.vodId)
      ..writeByte(1)
      ..write(obj.vodName)
      ..writeByte(2)
      ..write(obj.vodPic)
      ..writeByte(3)
      ..write(obj.vodRemarks)
      ..writeByte(4)
      ..write(obj.vodArea)
      ..writeByte(5)
      ..write(obj.vodYear)
      ..writeByte(6)
      ..write(obj.vodContent)
      ..writeByte(7)
      ..write(obj.vodPlayUrl)
      ..writeByte(8)
      ..write(obj.typeId)
      ..writeByte(9)
      ..write(obj.typeName)
      ..writeByte(10)
      ..write(obj.vodTime)
      ..writeByte(11)
      ..write(obj.vodHits);
  }
}
