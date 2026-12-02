import 'package:equatable/equatable.dart';

/// 游戏详情数据模型
/// 对应后端接口 /api/game/detail/{id}
class GameDetail extends Equatable {
  final int? id;
  final int? categoryId;
  final int? gameType;
  final String? gameTypeDesc;
  final String name;
  final String? nameI18n;
  final String? description;
  final String? descriptionI18n;
  final String? icon;
  final String? banner;
  final String? h5Url;
  final String? downloadUrl;
  final String? packageName;
  final int? sort;
  final int? status;

  const GameDetail({
    this.id,
    this.categoryId,
    this.gameType,
    this.gameTypeDesc,
    required this.name,
    this.nameI18n,
    this.description,
    this.descriptionI18n,
    this.icon,
    this.banner,
    this.h5Url,
    this.downloadUrl,
    this.packageName,
    this.sort,
    this.status,
  });

  String? get coverImage => icon;
  String? get iconImage => icon;

  bool get isAppGame => gameType == 2;
  bool get isH5Game => gameType == 1;

  bool get isClickable {
    if (isH5Game) {
      return h5Url != null && h5Url!.isNotEmpty;
    }
    if (isAppGame) {
      return downloadUrl != null && downloadUrl!.isNotEmpty;
    }
    return false;
  }

  @override
  List<Object?> get props => [
        id,
        categoryId,
        gameType,
        gameTypeDesc,
        name,
        nameI18n,
        description,
        descriptionI18n,
        icon,
        banner,
        h5Url,
        downloadUrl,
        packageName,
        sort,
        status,
      ];

  factory GameDetail.fromJson(Map<String, dynamic> json) {
    final gameType = _toInt(json['gameType']);
    final categoryName =
        json['categoryName']?.toString() ?? json['gameTypeDesc']?.toString();

    return GameDetail(
      id: _toInt(json['id']),
      categoryId: _toInt(json['categoryId']),
      gameType: gameType,
      gameTypeDesc: categoryName,
      name: json['name']?.toString() ?? '',
      nameI18n: json['nameI18n']?.toString(),
      description: json['description']?.toString(),
      descriptionI18n: json['descriptionI18n']?.toString(),
      icon: json['icon']?.toString(),
      banner: json['banner']?.toString(),
      h5Url: json['h5Url']?.toString(),
      downloadUrl: json['downloadUrl']?.toString(),
      packageName: json['packageName']?.toString(),
      sort: _toInt(json['sort'] ?? json['sortOrder']),
      status: _toInt(json['status']),
    );
  }

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (categoryId != null) 'categoryId': categoryId,
      if (gameType != null) 'gameType': gameType,
      if (gameTypeDesc != null) 'gameTypeDesc': gameTypeDesc,
      'name': name,
      if (nameI18n != null) 'nameI18n': nameI18n,
      if (description != null) 'description': description,
      if (descriptionI18n != null) 'descriptionI18n': descriptionI18n,
      if (icon != null) 'icon': icon,
      if (banner != null) 'banner': banner,
      if (h5Url != null) 'h5Url': h5Url,
      if (downloadUrl != null) 'downloadUrl': downloadUrl,
      if (packageName != null) 'packageName': packageName,
      if (sort != null) 'sort': sort,
      if (status != null) 'status': status,
    };
  }
}
