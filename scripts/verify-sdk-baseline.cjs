const fs = require('node:fs');

function verifySdkBaseline(profile, unsigned = false) {
  const products = profile?.app?.products;
  if (!Array.isArray(products) || products.length === 0) {
    throw new Error('The build profile must declare at least one API 26 product.');
  }
  const fields = ['compileSdkVersion', 'compatibleSdkVersion', 'targetSdkVersion'];
  for (const product of products) {
    for (const field of fields) {
      if (product?.[field] !== '26.0.0') {
        throw new Error(`${field} must be explicitly set to 26.0.0 for every product; lower SDKs are not supported.`);
      }
    }
  }
  if (unsigned) {
    const configs = profile.app.signingConfigs;
    if (products.filter(p => p.name === 'release').length !== 1 ||
        !Array.isArray(configs) || configs.length !== 0 ||
        products.some(p => Object.hasOwn(p, 'signingConfig'))) {
      throw new Error('An unsigned build needs a release product, empty signingConfigs and no signingConfig references.');
    }
  }
  return products.length;
}

module.exports = { verifySdkBaseline };

if (require.main === module) {
  try {
    const JSON5 = require('json5');
    const productCount = verifySdkBaseline(JSON5.parse(fs.readFileSync(process.argv[2], 'utf8')),
      process.argv.includes('--unsigned'));
    console.log(`Verified API 26-only SDK baseline for ${productCount} product(s).`);
  } catch (error) {
    // Parser exceptions can quote a local signing profile.
    console.error(error instanceof SyntaxError ? 'Invalid build profile.' : error.message);
    process.exitCode = 1;
  }
}
