# Goal

widget to reuse in flutter android apps to check if there is a new release in github and update the app.

- For all requirements refactor code examples to be more robust and handle errors properly, change method names to be more descriptive, change var names to be more descriptive, add comments to explain the code, add unit tests for each method

# Requirements

## step 1: check if there is a new release in github

- Check if there is a new release in github, is possible to find apk per ABI (armeabi-v7a, arm64-v8a, x86, x86_64) return the list of all APKs

```dart
Future<Map<String, dynamic>?> getLatestGithubRelease({
    required String owner,
    required String repo,
    required String apkKey,
    String? token,
  }) async {
    try {
      final url = 'https://api.github.com/repos/$owner/$repo/releases/latest';
      final headers = <String, String>{
        'Accept': 'application/vnd.github.v3+json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      final response = await _dio.get(url, options: Options(headers: headers));
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final tagName = data['tag_name'] as String;
        final body = data['body'] as String;
        final version = tagName.startsWith('v')
            ? tagName.substring(1)
            : tagName;
        final assets = data['assets'] as List<dynamic>;
        String? apkUrl;
        for (final asset in assets) {
          final String name = asset['name'];
          if (apkKey.isEmpty) {
            if (name.endsWith('.apk')) {
              apkUrl = asset['browser_download_url'];
              break;
            }
          } else {
            if (name.endsWith('.apk') && name.contains(apkKey)) {
              apkUrl = asset['browser_download_url'];
              break;
            }
          }
        }
        if (apkUrl != null) {
          return {'version': version, 'apk_url': apkUrl, 'releaseNote': body};
        }
      }
    } catch (e) {
      debugPrint('Error fetching release info from GitHub: $e');
    }
    return null;
  }
}
```

## step 2: check if there is a new release

- method to check if there a new release

```dart
 bool _isNewerVersion(String serverVersion, String currentVersion) {
    List<int> serverVersions = serverVersion.split('.').map(int.parse).toList();
    List<int> currentVersions = currentVersion
        .split('.')
        .map(int.parse)
        .toList();
    for (
      int versionIndex = 0;
      versionIndex < serverVersions.length;
      versionIndex++
    ) {
      if (versionIndex >= currentVersions.length) return true;
      if (serverVersions[versionIndex] > currentVersions[versionIndex]) {
        return true;
      }
      if (serverVersions[versionIndex] < currentVersions[versionIndex]) {
        return false;
      }
    }
    return false;
  }
```

## step 3: download APK

- method to download APK, allow to update per ABI to reduce bandwith usage

```dart
 Future<String?> downloadAPK(String url, Function(int, int) onProgress) async {
    try {
      final directory = await getExternalStorageDirectory();
      if (directory == null) return null;
      final uri = Uri.parse(url);
      final filename = uri.pathSegments.last;
      final filePath = '${directory.path}/$filename';
      debugPrint('Downloading APK to: $filePath');
      await _dio.download(url, filePath, onReceiveProgress: onProgress);
      return filePath;
    } catch (e) {
      debugPrint('Error downloading APK: $e');
      return null;
    }
  }
```

## step 4: install APK

- method to install APK 
``` dart
Future<void> installAPK(String filePath) async {
    try {
      await platform.invokeMethod('installApk', {'filePath': filePath});
    } on PlatformException catch (e) {
      debugPrint('Error triggering installation: ${e.message}');
    } catch (e) {
      debugPrint('Error triggering installation: $e');
    }
  }
```

## step 5: android implementation

- in android create a channel method to install APK
```dart
private fun installApk(filePath: String) {
        val file = File(filePath)
        val intent = Intent(Intent.ACTION_VIEW)
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            val apkUri = FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                file
            )
            intent.setDataAndType(apkUri, "application/vnd.android.package-archive")
            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION
        } else {
            intent.setDataAndType(Uri.fromFile(file), "application/vnd.android.package-archive")
            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        
        startActivity(intent)
    }
```

## step 6: android permissions

- for android is necesary to create file res/xml/provider_paths.xml


```
 <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="${applicationId}.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/provider_paths" />
        </provider>
```

- for android add to AndroidManifest.xml
```
 <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="${applicationId}.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/provider_paths" />
```

## Step 6 implement example app 

- in example directory implement a demo app to test the widget
- the demo app should have a button to check for updates
- the demo app should have a button to download the APK
- the demo app should have a button to install the APK


## Step 7 download APK per ABI 

- when checkforupdate verify if exists APK per ABI (app-arm64-v8a-release.apk, app-armeabi-v7a-release.apk, etc) if not exists use app-release.apk instead