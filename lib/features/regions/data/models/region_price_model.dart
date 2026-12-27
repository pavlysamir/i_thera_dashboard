class RegionPriceModel {
  /// Id of the price record itself, used to update and delete it.
  final int id;
  final int regionId;
  final String? regionName;
  final num price;

  RegionPriceModel({
    required this.id,
    required this.regionId,
    this.regionName,
    required this.price,
  });

  factory RegionPriceModel.fromJson(Map<String, dynamic> json) {
    return RegionPriceModel(
      // Without its id a price can't be edited or deleted, so don't default it.
      id: json['id'] as int,
      regionId: json['regionId'] ?? 0,
      regionName: json['regionName'],
      price: json['price'] ?? 0,
    );
  }
}
