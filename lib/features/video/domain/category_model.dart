
class CategoryModel {
  final String typeId;
  final String typeName;
  final String typePid; 
  List<CategoryModel> subGenres; 

  CategoryModel({
    required this.typeId,
    required this.typeName,
    required this.typePid,
    this.subGenres = const [],
  });


  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      typeId: json['type_id'].toString(),
      typeName: json['type_name'] as String,
      typePid: json['type_pid'].toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type_id': typeId,
      'type_name': typeName,
      'type_pid': typePid,
    };
  }

  factory CategoryModel.all() => CategoryModel(
        typeId: '',
        typeName: '全部',
        typePid: '0',
      );
}
