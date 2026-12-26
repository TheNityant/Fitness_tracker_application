'use strict';

// Dependency-free packaging for an already compiled Flutter release.
const fs = require('node:fs');
const path = require('node:path');

function validateApi(value) {
  if (value === '') return; // Explicit offline preview.
  let url;
  try { url = new URL(value); } catch { throw new Error('API_BASE_URL must be an HTTPS URL ending in /api.'); }
  if (url.protocol !== 'https:' || url.username || url.password || url.search ||
      url.hash || url.pathname !== '/api' || value !== url.origin + '/api') {
    throw new Error('API_BASE_URL must be an HTTPS origin followed by /api, without credentials, query or trailing slash.');
  }
}

function packageWeb(buildDir, sourceConfig) {
  for (const file of ['index.html', 'flutter_bootstrap.js', 'main.dart.js', 'voice.js', 'assembly-voice.js', 'profile.js']) {
    if (!fs.statSync(path.join(buildDir, file)).isFile()) {
      throw new Error(`Missing release file: ${file}`);
    }
  }
  const config = {
    ...JSON.parse(fs.readFileSync(sourceConfig, 'utf8')),
    framework: null,
    buildCommand: '',
    installCommand: '',
    outputDirectory: '.',
  };
  fs.writeFileSync(path.join(buildDir, 'vercel.json'), JSON.stringify(config, null, 2) + '\n');
}

if (require.main === module) {
  try {
    const root = path.resolve(__dirname, '..');
    if (process.argv[2] === 'validate-api') {
      if (process.argv[3] === undefined) throw new Error('Pass an API URL or an explicit empty string.');
      validateApi(process.argv[3]);
      console.log(process.argv[3] ? 'Connected release URL validated.' : 'Offline preview selected.');
    } else if (process.argv[2] === 'package') {
      packageWeb(path.join(root, 'build/web'), path.join(root, 'vercel.json'));
      console.log('Static Vercel configuration added to build/web. No deployment performed.');
    } else {
      throw new Error('Usage: node tool/prepare-web-release.cjs validate-api URL | package');
    }
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}

module.exports = {validateApi, packageWeb};
