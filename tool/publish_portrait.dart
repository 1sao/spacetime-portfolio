// Publishes the owner's photo: uploads it to the Vercel Blob store that the
// site reads it from. The site shows it within about an hour, without a new
// deployment.
//
// Usage: dart run tool/publish_portrait.dart <photo.webp>
//
// The Vercel CLI finds the store through the project that `vercel link`
// linked this folder to.
//
// For local runs, copy the file to `web/portrait/photo.webp`, which Git
// ignores.

import 'package:spacetime_portfolio/content/site_content.dart';

import 'src/upload_to_blob_store.dart';

Future<void> main(List<String> arguments) async {
  final [photoFile] = arguments;
  await uploadToBlobStore([(file: photoFile, path: portraitPhotoPath)]);
}
