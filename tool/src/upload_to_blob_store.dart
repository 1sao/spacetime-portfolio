import 'run.dart';

/// Uploads each file to its path in the Vercel Blob store that the site reads
/// it from.
Future<void> uploadToBlobStore(
  List<({String file, String path})> uploads,
) async {
  // Refresh the store's ID and the access token in `.env.local`, because the
  // token lasts only 12 hours.
  await run('vercel', ['env', 'pull', '--yes']);
  for (final (:file, :path) in uploads) {
    await run('vercel', [
      'blob',
      'put',
      file,
      '--pathname',
      path,
      '--access',
      'public',
      '--force',
      // Let browsers keep the files for only an hour, so that a new version
      // shows soon. Blob's default is a month.
      '--cache-control-max-age',
      '${const Duration(hours: 1).inSeconds}',
    ]);
  }
}
