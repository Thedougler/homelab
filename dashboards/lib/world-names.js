// Country names for Business Charts' bundled `world` GeoJSON (the panel option `map: json`), shared by the Command
// Center's threat globe and the showcase's attack globe: countryName(code) is the GeoJSON feature's name for an ISO
// 3166 alpha-2 code, displayName(code) the English name a reader sees.
// The world GeoJSON's names where they differ from Intl's English region names.
const WORLD_NAME = {
  BA: 'Bosnia and Herzegovina',
  BS: 'The Bahamas',
  CD: 'Democratic Republic of the Congo',
  CG: 'Republic of the Congo',
  CI: 'Ivory Coast',
  CN: 'China',
  CZ: 'Czech Republic',
  GW: 'Guinea Bissau',
  HK: 'China',
  MK: 'Macedonia',
  MM: 'Myanmar',
  RS: 'Republic of Serbia',
  SZ: 'Swaziland',
  TF: 'French Southern and Antarctic Lands',
  TL: 'East Timor',
  TR: 'Turkey',
  TT: 'Trinidad and Tobago',
  TZ: 'United Republic of Tanzania',
  US: 'United States of America',
};
const regions = new Intl.DisplayNames(['en'], { type: 'region' });
const countryName = (code) => {
  if (!code) {
    return null;
  }
  if (WORLD_NAME[code]) {
    return WORLD_NAME[code];
  }
  try {
    return regions.of(code);
  } catch (e) {
    return code;
  }
};
const displayName = (code) => {
  try {
    return code ? regions.of(code) : 'Unknown';
  } catch (e) {
    return code;
  }
};

