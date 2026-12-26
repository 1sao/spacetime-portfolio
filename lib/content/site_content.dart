import 'content.dart';

const List<Section> sections = [
  Section(id: SectionId.about, title: 'About me', descriptor: 'Who I am'),
  Section(id: SectionId.work, title: 'Portfolio', descriptor: 'Best works'),
  Section(
    id: SectionId.personal,
    title: 'Experiments',
    descriptor: 'Side projects',
  ),
  Section(
    id: SectionId.contact,
    title: 'CV & Contacts',
    descriptor: 'GitHub, socials',
  ),
  Section(id: SectionId.credits, title: 'Credits'),
];

final contactEmail = Uri(scheme: 'mailto', path: 'ihorpakharenko@gmail.com');

/// The paths of the owner's photo and of the sky behind it, on the site and in
/// the Vercel Blob store that they come from.
const portraitPhotoPath = 'portrait/photo.webp';
const portraitSkyPath = 'portrait/sky.webp';

const List<Credit> credits = [
  Credit(
    workName: 'Black Hole',
    usage: 'Black hole shader',
    author: 'nethe550',
    licenseName: 'MIT',
    licenseFile: 'black-hole.txt',
  ),
  Credit(
    workName: 'Planet Shader',
    usage: 'Gas giant shader',
    author: 'mrange',
    licenseName: 'CC0',
    licenseFile: 'planet-shader.txt',
  ),
  Credit(
    workName: 'Kepler 256o',
    usage: 'Rocky planet shader',
    author: 'otaviogood',
    licenseName: 'CC0',
    licenseFile: 'kepler-256o.txt',
  ),
  Credit(
    workName: 'Hash without Sine',
    usage: 'Planet texture and sky hash function',
    author: 'Dave Hoskins',
    licenseName: 'MIT',
    licenseFile: 'hash-without-sine.txt',
  ),
  Credit(
    workName: 'webgl-noise',
    usage: 'Black hole disk noise function',
    author: 'Ian McEwan (Ashima Arts)',
    licenseName: 'MIT',
    licenseFile: 'webgl-noise.txt',
  ),
  Credit(
    workName: 'Pixel Planet Generator',
    usage: 'Site icon generator',
    author: 'Deep-Fold',
    licenseName: 'MIT',
    licenseFile: 'pixel-planet-generator.txt',
  ),
  Credit(
    workName: 'pixelarticons',
    usage: 'Link icons',
    author: 'Gerrit Halfmann',
    licenseName: 'MIT',
    licenseFile: 'pixelarticons.txt',
  ),
  Credit(
    workName: 'Valles Marineris',
    usage: 'Truck tablet wallpaper',
    author: 'NASA/JPL/USGS',
    licenseName: 'NASA media usage guidelines',
    licenseFile: 'valles-marineris.txt',
  ),
  Credit(
    workName: 'Saira',
    usage: 'Headings and labels font',
    author: 'The Saira Project Authors (Omnibus-Type)',
    licenseName: 'SIL Open Font License 1.1',
    licenseFile: 'saira.txt',
  ),
  Credit(
    workName: 'Atkinson Hyperlegible Next',
    usage: 'Body text font',
    author: 'The Atkinson Hyperlegible Next Project Authors',
    licenseName: 'SIL Open Font License 1.1',
    licenseFile: 'atkinson-hyperlegible-next.txt',
  ),
];
