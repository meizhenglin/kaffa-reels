import 'package:flutter_test/flutter_test.dart';
import 'package:qahwa_tv/core/widgets/share_button.dart';
import 'package:qahwa_tv/features/recommend/models/video_info.dart';

void main() {
  VideoInfo buildVideo() => const VideoInfo(
        id: 321,
        videoId: 123,
        videoUrl: 'https://example.com/video.m3u8',
        serialNum: 3,
        title: '测试短剧',
        content: '这是一段简介',
      );

  test('buildShareUrl 生成可定位剧集的深链', () {
    final uri = Uri.parse(ShareContent.buildShareUrl(buildVideo()));

    expect(uri.scheme, 'https');
    expect(uri.host, 'h5.qahwatv.com');
    expect(uri.path, '/');
    expect(uri.queryParameters['videoId'], '123');
    expect(uri.queryParameters['episodesId'], '321');
    expect(uri.queryParameters['initialIndex'], '2');
  });

  test('fromVideo 使用深链并携带简介与内容 ID', () {
    final content = ShareContent.fromVideo(buildVideo());

    expect(content.url, contains('h5.qahwatv.com/?'));
    expect(content.url, contains('videoId=123'));
    expect(content.text, contains('测试短剧'));
    expect(content.text, contains('这是一段简介'));
    expect(content.contentId, '123');
  });
}
