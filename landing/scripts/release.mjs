import { readFile, writeFile } from 'node:fs/promises';
import { execFileSync } from 'node:child_process';

const config = new URL('../channels.json', import.meta.url);
export const repository = 'SoaringLabs/RallyCall';
export const releases = 'https://github.com/' + repository + '/releases';

export function verifiedVersion(release, current) {
  const tag = release.tag_name;
  if (release.draft !== false || release.prerelease !== false || !/^v\d+\.\d+\.\d+$/.test(tag)) {
    throw Error('Expected a published stable release');
  }
  const version = tag.slice(1);
  const zip = 'RallyCall-' + version + '.zip';
  const url = releases + '/download/' + tag + '/' + zip;
  if (!release.assets.some(a => a.name === zip && a.state === 'uploaded' &&
      a.size > 0 && a.browser_download_url === url)) throw Error('Missing published ZIP ' + zip);
  const previous = current.split('.').map(Number);
  for (const [i, part] of version.split('.').map(Number).entries()) {
    if (part < previous[i]) throw Error('Refusing a version downgrade');
    if (part > previous[i]) break;
  }
  return version;
}

if (import.meta.main) {
  const channels = JSON.parse(await readFile(config, 'utf8'));
  const release = JSON.parse(execFileSync('gh', ['api', 'repos/' + repository + '/releases/latest']));
  const version = verifiedVersion(release, channels.github);
  if (version !== channels.github) {
    channels.github = version;
    await writeFile(config, JSON.stringify(channels, null, 2) + '\n');
  }
  console.log(version);
}
