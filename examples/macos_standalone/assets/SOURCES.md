# Lower Manhattan assets

The City of New York Office of Technology and Innovation publishes [Building Footprints](https://data.cityofnewyork.us/City-Government/Building-Footprints/5zhs-2jue/about_data) through NYC Open Data. See the [Technical Standards Manual](https://opendata.cityofnewyork.us/wp-content/uploads/NYC_OpenData_TechnicalStandardsManual.pdf) for its public reuse policy.

`manhattan.json` is a derived subset. Each row gives the building identification number, construction year (zero when missing), local X and Z, width, depth, roof height and yaw. Lengths are decimetres and angles are in ten-thousandths of a radian. The origin is near One World Trade Center. The local axes are rotated to frame the Hudson. Longest-wall rectangles simplify the outer footprint and omit courtyards. The geometry is illustrative and unsuitable for surveying.

From the example directory, run `dart tool/build_manhattan.dart` to refresh from the live dataset. Pass a saved JSON response as the first argument to process it offline. Changes to the source can change the scene and benchmark.

[Klöppenheim 06 (Pure Sky)](https://polyhaven.com/a/kloppenheim_06_puresky) by Greg Zaal and Jarod Guest, [CC0](https://polyhaven.com/license). The [original 2K Radiance file](https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/2k/kloppenheim_06_puresky_2k.hdr) is included unchanged. The sky is an environment map, separate from the New York building data. The demo loads both assets locally.

## Downtown geometry

The [harbor generator](../tool/harbor.dart) adds an original ferry, marina, sailboats, seawalls and landscaping. The marina and seawalls follow a simplified shoreline.

The [NYC 3-D Building Model](https://data.cityofnewyork.us/d/tnru-abg2) provides the building surfaces, via [GeoRocket's enhanced CityGML](https://github.com/georocket/new-york-city-model-enhanced). The survey dates from 2014. This visualization uses the mesh geometry and building identifiers. Nine approximate towers based on the separate footprint dataset fill newer construction sites. The streets and landscaping are illustrative.

To regenerate `downtown/`, download [DA12, version 20v5](https://github.com/georocket/new-york-city-model-enhanced/releases/download/20v5/DA12_3D_Buildings_Merged.gml.zip) and run `dart tool/build_city_tiles.dart /path/to/DA12_3D_Buildings_Merged.gml.zip` from the example directory. This uses `unzip` and the checked-in `manhattan.json`. The archive SHA-256 is `fc6297e68241da4e46d7ee3a455ef01d31b89db38e59a152053189f28c3f1ba2`.

## Streets and trees

`streets.json.gz` contains a local subset of [NYC Street Centerline (CSCL)](https://data.cityofnewyork.us/d/inkn-q76z) from the City of New York Office of Technology and Innovation and [2015 Street Tree Census](https://data.cityofnewyork.us/d/uvpi-gqnh) from NYC Parks and its volunteers. The 882 centerline records supply paths and road attributes. The 2,029 tree records supply positions and trunk diameters. The builder filters trunk locations using canopy measurements and approximates tree shape. It generates crossings, parking, vehicles, lighting, the memorial plaza and landscaping for this illustration. The motion paths are scripted.

The CityGML conversion also writes `downtown/trees.bin.gz`. Each little-endian float32 record stores local X, local Z, crown radius and the canopy color seed from the same tree placement used by the mesh tiles. The converter prioritizes census locations with nearby canopy returns, then adds estimated crown centers.

To refresh the snapshot, run `dart tool/build_streets.dart`. For offline conversion, pass a directory containing the corresponding API responses as `streets.json` and `trees.json`. Road and tree positions are in local decimetres. To regenerate tiles with the bundled snapshot, run only the CityGML conversion above. Rebuild the tiles after changing the motion vectors or the direction of sunlight in the ground bake. Changes in the public data can affect the result.

## LiDAR and vegetation

The [2017 NYC topobathymetric survey, NOAA Digital Coast 9306](https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/laz/geoid18/9306/index.html) supplies the ground and above-ground returns. The [NYC 2017 land cover raster](https://data.cityofnewyork.us/d/he6d-2qns) combines LiDAR, aerial imagery and map data. Class 1 is canopy and class 2 includes grass and shrubs. Both inputs predate some of the buildings in this demo.

The bundled `elevation.bin.gz`, `cover.bin.gz` and `crowns.bin.gz` are sufficient to rebuild the city tiles. To refresh them, run the following from the example directory before rebuilding the CityGML tiles. Use the 14 tile numbers listed in [build_lidar.dart](../tool/build_lidar.dart). Download `20170504_<number>.copc.laz` from NOAA and decompress with LASzip to `las/<number>.las` (LAS 1.4 point format 6, EPSG:6347, NAVD88 metres). Scene's LAS reader consumes uncompressed point records. Use GDAL to crop the NYC raster in EPSG:2263 with its original pixel alignment. The full city raster is very large, so use the archive directly or provide adequate scratch space.

```sh
gdal_translate -srcwin 127620 140152 18000 18000 -of ENVI -ot Byte \
  /vsizip/path/to/Land_Cover.zip/Land_Cover/NYC_2017_LiDAR_LandCover.img cover.bin
dart tool/build_lidar.dart las cover.bin
```

The converter processed 122,033,679 returns. It averaged 11,688,242 ground-class returns in the crop, interpolated unsampled grid cells and quantized the elevations to centimetres. The rendered heights taper at the quay and outer boundary. For canopy height it compares unclassified returns inside the tree mask with nearby ground. The one-metre crown raster stores heights in 20 cm increments. The half-metre land cover raster also guides lawn placement. Grass beneath overhanging trees is inferred from nearby lawns. The 8,111 rendered trees include 1,388 supported census locations. The rest are estimates from canopy peaks, not individual surveyed trunks. The model is for visualization only.

## Downtown photography

The following photographs from Wikimedia Commons were cropped, perspective corrected, resampled, and mipmapped into the layers of `facades.rgba.gz`. The renderer repeats and tints these materials. They do not identify the occupants or exact facades of the buildings shown. The adaptations retain the indicated licenses. Include these credits and license links with copies. The rendered downtown.jpg, park.jpg and example flight video are offered under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

| Input | Photograph | Photographer | License |
| --- | --- | --- | --- |
| wtc.jpg | [One World Trade Center Facade](https://commons.wikimedia.org/wiki/File:One_World_Trade_Center_Facade.jpg) | Epiphinot | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| stone.jpg | [Whitehall Building Windows](https://commons.wikimedia.org/wiki/File:Whitehall_Building_Windows_%28136379473%29.jpeg) | Pierre Selim Huard | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |
| brick.jpg | [Brick Apartment Building Facade, Vertical, in the Washington Square Park Area, Manhattan, New York City (MV-NYC-0800)](https://commons.wikimedia.org/wiki/File:Brick_Apartment_Building_Facade%2C_Vertical%2C_in_the_Washington_Square_Park_Area%2C_Manhattan%2C_New_York_City_%28MV-NYC-0800%29.jpg) | Mavencostseg | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| apts.jpg | [444 Central Park West east facade closeup](https://commons.wikimedia.org/wiki/File:444_Central_Park_West_east_facade_closeup.jpg) | Beyond My Ken | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| glass.jpg | [1065 Avenue of the Americas New York City](https://commons.wikimedia.org/wiki/File:1065_Avenue_of_the_Americas_New_York_City.jpg) | Choinowski | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |

To rebuild, save the original JPEGs under the input names above and run `dart tool/build_facades.dart /path/to/photos`. The originals are unnecessary at runtime.

## Dash

`dash.glb` links to the example model in the [Scene repository](https://github.com/bdero/flutter_scene/tree/master/examples/assets_src), which uses the MIT license.

`puppy.glb` is generated by [build_puppy.dart](../tool/build_puppy.dart) from the shapes in this repository. It uses no outside model.

## GeoRocket permission notice

From [new-york-city-model-enhanced](https://github.com/georocket/new-york-city-model-enhanced#terms-of-use)

The data set is provided free of charge. It can be used for informational purpose subject to the following conditions:

A link to this repository, a link to the original source data sets from the City of New York, and this permission notice shall be included in all copies or substantial portions of the data set.

Files are provided "as is", without warranty of any kind, express or implied, including but not limited to the warranties of merchantability, fitness for a particular purpose and noninfringement. In no event shall the authors or copyright holders be liable for any claim, damages or other liability, whether in an action of contract, tort or otherwise, arising from, out of or in connection with the data set or the use or other dealings in the data set.

The data set is based on the the
[NYC 3D Building Model](https://www1.nyc.gov/site/doitt/initiatives/3d-building.page)
and the
[PLUTO data file](https://www1.nyc.gov/site/planning/data-maps/open-data/dwn-pluto-mappluto.page).
Terms of use and conditions from NYC.gov (http://www1.nyc.gov/home/terms-of-use.page) apply.
As provider of the original data sets, the City of New York remains owner of the data.
