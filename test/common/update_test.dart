import 'dart:ffi';

import 'package:fl_clash/common/update.dart';
import 'package:test/test.dart';

void main() {
  const base = 'https://github.com/logicOuO/FlClash/releases';

  Map<String, dynamic> release(List<String> names) => {
    'tag_name': 'v0.8.100',
    'assets': [
      for (final name in names)
        {
          'name': 'FlClash-0.8.100-$name',
          'browser_download_url':
              '$base/download/v0.8.100/FlClash-0.8.100-$name',
        },
    ],
  };

  test('selects the Windows installer for the current architecture', () {
    final data = release([
      'windows-arm64-setup.exe',
      'windows-amd64.zip',
      'windows-amd64-setup.exe',
    ]);

    expect(
      releaseDownloadUri(data, Abi.windowsX64).toString(),
      '$base/download/v0.8.100/FlClash-0.8.100-windows-amd64-setup.exe',
    );
    expect(
      releaseDownloadUri(data, Abi.windowsArm64).toString(),
      '$base/download/v0.8.100/FlClash-0.8.100-windows-arm64-setup.exe',
    );
  });

  test('selects the matching mobile or desktop package', () {
    for (final entry in {
      Abi.androidArm64: 'android-arm64-v8a.apk',
      Abi.androidArm: 'android-armeabi-v7a.apk',
      Abi.androidX64: 'android-x86_64.apk',
      Abi.macosArm64: 'macos-arm64.dmg',
      Abi.macosX64: 'macos-amd64.dmg',
      Abi.linuxX64: 'linux-amd64.AppImage',
      Abi.linuxArm64: 'linux-arm64.AppImage',
    }.entries) {
      expect(
        releaseDownloadUri(release([entry.value]), entry.key).toString(),
        '$base/download/v0.8.100/FlClash-0.8.100-${entry.value}',
      );
    }
  });

  test('opens the release page when no matching installer exists', () {
    expect(
      releaseDownloadUri(
        release(['windows-amd64-setup.exe']),
        Abi.windowsArm64,
      ).toString(),
      '$base/tag/v0.8.100',
    );
    expect(
      releaseDownloadUri({'tag_name': 'v0.8.100'}, Abi.windowsX64).toString(),
      '$base/tag/v0.8.100',
    );
  });

  test('does not download an installer from another repository', () {
    final data = release(['windows-amd64-setup.exe']);
    (data['assets'] as List).single['browser_download_url'] =
        'https://github.com/chen08209/FlClash/releases/download/v0.8.100/setup.exe';

    expect(
      releaseDownloadUri(data, Abi.windowsX64).toString(),
      '$base/tag/v0.8.100',
    );
  });
}
