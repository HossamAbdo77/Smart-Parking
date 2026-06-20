class VehicleModel {
  const VehicleModel({
    required this.id,
    required this.plate,
    this.model,
    this.color,
    this.desc,
  });

  final String id;
  final String plate;
  final String? model;
  final String? color;
  final String? desc;

  factory VehicleModel.fromMap(Map<String, dynamic> map) {
    return VehicleModel(
      id:
          (map['id'] as String?) ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      plate: (map['plate'] as String?) ?? '',
      model: map['model'] as String?,
      color: map['color'] as String?,
      desc: map['desc'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'plate': plate,
      'model': model,
      'color': color,
      'desc': desc,
    }..removeWhere((String key, dynamic value) => value == null);
  }
}
