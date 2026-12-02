import 'package:equatable/equatable.dart';

/// 游戏类型枚举
enum GameType {
  /// APP 原生游戏（需要下载）
  app('app', 'APP'),
  /// H5 网页游戏（直接打开）
  h5('h5', 'H5');

  final String value;
  final String label;

  const GameType(this.value, this.label);

  static GameType fromValue(String value) {
    return GameType.values.firstWhere(
      (e) => e.value == value.toLowerCase(),
      orElse: () => GameType.h5,
    );
  }
}

/// 游戏数据模型
class GameItem extends Equatable {
  final String id;
  final String name;
  final String? description;
  final String? coverImage;
  final String? iconImage;
  final GameType gameType;
  final String? downloadUrl;
  final String? gameUrl;
  final String? packageName;
  final int? sortOrder;
  final int? playCount;
  final String? extra;

  const GameItem({
    required this.id,
    required this.name,
    this.description,
    this.coverImage,
    this.iconImage,
    required this.gameType,
    this.downloadUrl,
    this.gameUrl,
    this.packageName,
    this.sortOrder,
    this.playCount,
    this.extra,
  });

  /// 判断是否需要下载
  bool get isAppGame => gameType == GameType.app;

  /// 判断是否为 H5 游戏
  bool get isH5Game => gameType == GameType.h5;

  /// 格式化播放次数
  String get formattedPlayCount {
    if (playCount == null) return '';
    final count = playCount!;
    if (count >= 10000) {
      return '${(count / 10000).toStringAsFixed(1)}万';
    }
    return count.toString();
  }

  /// 是否可点击
  bool get isClickable {
    if (isAppGame) {
      return downloadUrl != null && downloadUrl!.isNotEmpty;
    }
    if (isH5Game) {
      return gameUrl != null && gameUrl!.isNotEmpty;
    }
    return false;
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        coverImage,
        iconImage,
        gameType,
        downloadUrl,
        gameUrl,
        packageName,
        sortOrder,
        playCount,
        extra,
      ];

  factory GameItem.fromJson(Map<String, dynamic> json) {
    final gameTypeValue = json['gameType']?.toString() ?? 'h5';
    
    return GameItem(
      id: json['id']?.toString() ?? json['gameId']?.toString() ?? '',
      name: json['name']?.toString() ?? json['gameName']?.toString() ?? '',
      description: json['description']?.toString(),
      coverImage: json['coverImage']?.toString() ?? json['coverImageUrl']?.toString(),
      iconImage: json['iconImage']?.toString() ?? json['iconUrl']?.toString(),
      gameType: GameType.fromValue(gameTypeValue),
      downloadUrl: json['downloadUrl']?.toString() ?? json['apkUrl']?.toString(),
      gameUrl: json['gameUrl']?.toString() ?? json['h5Url']?.toString() ?? json['url']?.toString(),
      packageName: json['packageName']?.toString(),
      sortOrder: _toInt(json['sortOrder'] ?? json['sort'] ?? json['order']),
      playCount: _toInt(json['playCount'] ?? json['playNum'] ?? json['views']),
      extra: json['extra']?.toString(),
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
      'id': id,
      'name': name,
      if (description != null) 'description': description,
      if (coverImage != null) 'coverImage': coverImage,
      if (iconImage != null) 'iconImage': iconImage,
      'gameType': gameType.value,
      if (downloadUrl != null) 'downloadUrl': downloadUrl,
      if (gameUrl != null) 'gameUrl': gameUrl,
      if (packageName != null) 'packageName': packageName,
      if (sortOrder != null) 'sortOrder': sortOrder,
      if (playCount != null) 'playCount': playCount,
      if (extra != null) 'extra': extra,
    };
  }
}
