// Publishes the portrait: uploads the owner's photo and the sky behind it to
// the Vercel Blob store that the site reads them from. The site shows them
// within about an hour, without a new deployment.
//
// Usage: dart run tool/publish_portrait.dart <photo.webp> <sky.webp>
//
// The Vercel CLI finds the store through the project that `vercel link`
// linked this folder to.
//
// For local runs, copy both files to `web/portrait/`, which Git ignores, under
// the names in `lib/content/site_content.dart`.

import 'package:spacetime_portfolio/content/site_content.dart';

import 'src/upload_to_blob_store.dart';

Future<void> main(List<String> arguments) async {
  final [photoFile, skyFile] = arguments;
  await uploadToBlobStore([
    (file: photoFile, path: portraitPhotoPath),
    (file: skyFile, path: portraitSkyPath),
  ]);
}
