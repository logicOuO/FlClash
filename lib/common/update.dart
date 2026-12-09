import 'dart:ffi';

import 'package:fl_clash/common/constant.dart';

Uri releaseDownloadUri(Map<String, dynamic> release, Abi abi) {
  final suffix = switch (abi) {
    Abi.windowsX64 => 'windows-amd64-setup.exe',
    Abi.windowsArm64 => 'windows-arm64-setup.exe',
    Abi.macosX64 => 'macos-amd64.dmg',
    Abi.macosArm64 => 'macos-arm64.dmg',
    Abi.linuxX64 => 'linux-amd64.AppImage',
    Abi.linuxArm64 => 'linux-arm64.AppImage',
    Abi.androidArm => 'android-armeabi-v7a.apk',
    Abi.androidArm64 => 'android-arm64-v8a.apk',
    Abi.androidX64 => 'android-x86_64.apk',
    _ => null,
  };
  final tag = release['tag_name'] as String;
  final version = tag.startsWith('v') ? tag.substring(1) : tag;
  final assets = release['assets'];
  if (suffix != null && assets is List) {
    final expectedName = 'FlClash-$version-$suffix';
    for (final asset in assets.whereType<Map>()) {
      if (asset['name'] != expectedName) continue;
      final url = Uri.tryParse(asset['browser_download_url'] as String? ?? '');
      if (url != null &&
          url.scheme == 'https' &&
          url.host == 'github.com' &&
          url.path.startsWith('/$repository/releases/download/')) {
        return url;
      }
    }
  }
  return Uri.https('github.com', '/$repository/releases/tag/$tag');
}
