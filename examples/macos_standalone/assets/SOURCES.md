# Lower Manhattan assets

The City of New York Office of Technology and Innovation publishes [Building Footprints](https://data.cityofnewyork.us/City-Government/Building-Footprints/5zhs-2jue/about_data) through NYC Open Data. See the [Technical Standards Manual](https://opendata.cityofnewyork.us/wp-content/uploads/NYC_OpenData_TechnicalStandardsManual.pdf) for its public reuse policy.

`manhattan.json` is a derived subset. Each row gives the building identification number, construction year (zero when missing), local X and Z, width, depth, roof height and yaw. Lengths are decimetres and angles are in ten-thousandths of a radian. The origin is near One World Trade Center. The local axes are rotated to frame the Hudson. Longest-wall rectangles simplify the outer footprint and omit courtyards. The geometry is illustrative and unsuitable for surveying.

From the example directory, run `dart tool/build_manhattan.dart` to refresh from the live dataset. Pass a saved JSON response as the first argument to process it offline. Changes to the source can change the scene and benchmark.

[Klöppenheim 06 (Pure Sky)](https://polyhaven.com/a/kloppenheim_06_puresky) by Greg Zaal and Jarod Guest, [CC0](https://polyhaven.com/license). The [original 2K Radiance file](https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/2k/kloppenheim_06_puresky_2k.hdr) is included unchanged. The sky is an environment map, separate from the New York building data. The demo loads both assets locally.
