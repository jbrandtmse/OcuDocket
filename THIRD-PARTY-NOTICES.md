# Third-party notices

OcuDocket is under the MIT License (see `LICENSE`). This file names the third-party material that needs a credit.

## Packages bundled in the screen

The licenses of the packages bundled in the screen are in `web/dist/3rdpartylicenses.txt` of each release. The installed
application serves the same file at `/ocudocket/3rdpartylicenses.txt`.

## InterSystems Package Manager (IPM)

- License: MIT, in `docker/ipm/LICENSE`
- Use: the pinned release file `docker/ipm/zpm-0.10.10.xml`, which the Docker install loads to install the package. It is in the
  repository, the release tree and the image.

## The supplied dataset

- License: MIT, in `data/supplied/LICENSE`
- Use: OcuDocket fetches the dataset at install from `https://github.com/isc-chlangle/sc-developer-contest-setup` at commit
  `90f15b90705043aab2cd79092db925acc3604a62`. `data/supplied/manifest.json` describes it, and the install checks each file's
  SHA-256 against it before it loads anything. The dataset's files are not part of the repository, the release tree, the image or
  the package; only the manifest and the license are. The bill of materials is written from the fetched file with the three
  changes the manifest lists.

## National Weather Service weather data

- License: public domain, a work of the US government
- Source: <https://api.weather.gov/>
- Use: the recorded sample. `data/weather-sample-forecast.json` is the gridpoint forecast for CTP/109,38 and
  `data/weather-sample-current.json` is station KCXY's latest observation, both as fetched on 2026-12-05 at 18:31:22 UTC.
  `data/weather-sample.json` is their source record, and `data/weather-sample-readings.json` holds the readings taken from them
  (humidity rounded to 2 decimals). They are in the repository, the release tree, the image and the package.
- When a weather source is set, the live feed asks the same service at run time. What it fetches is stored on the instance and
  not shipped. Its requests name the application, never a person.

## caniuse-lite

- License: [CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/)
- Source: <https://github.com/browserslist/caniuse-lite>
- Use: a build-time data package that the screen's build tools read to choose which browsers to support. It is used only to build
  the screen, it is not changed, and it is not part of the repository, the release tree, the image or the package.

## Inter

- License: SIL Open Font License 1.1, in `web/dist/fonts/OFL-Inter.txt` of each release; the installed application serves it at
  `/ocudocket/fonts/OFL-Inter.txt`
- Source: <https://github.com/rsms/inter>
- Use: the screen's text face. The files `Inter-Regular.woff2` and `Inter-SemiBold.woff2` are bundled unchanged and served from the
  instance.

## Montserrat

- License: SIL Open Font License 1.1, in `web/dist/fonts/OFL-Montserrat.txt` of each release; the installed application serves it at
  `/ocudocket/fonts/OFL-Montserrat.txt`
- Source: <https://github.com/JulietaUla/Montserrat>
- Use: the wordmark and the titles. The file `Montserrat-Bold.woff2` is bundled unchanged and served from the instance.

## Lucide

- License: ISC, with some icons derived from Feather under the MIT License; the text is in `web/dist/3rdpartylicenses.txt` of each
  release whenever the screen bundles an icon
- Source: <https://lucide.dev>, version 1.84.0
- Use: eight outline icons (`clock`, `check`, `triangle-alert`, `loader-circle`, `info`, `chevron-right`, `chevron-left` and
  `external-link`), drawn inline in the page. Only these eight reach the bundle.

## Apache Superset 6.1.0

- License: Apache-2.0
- Source: <https://superset.apache.org>
- Use: the Docker install runs the image `apache/superset:6.1.0`, pinned by digest in `superset/Dockerfile`, as a service of the
  compose profile `bi`. It is pulled at install; it is not part of the repository, the release tree or the package.

## sqlalchemy-iris 0.18.1

- License: MIT
- Source: <https://github.com/caretdev/sqlalchemy-iris>
- Use: the IRIS dialect for SQLAlchemy that Superset connects to the instance with. It is installed into the Superset image when
  the image is built (`superset/Dockerfile`), at exactly this version and with no dependencies of its own. It is not part of the
  repository, the release tree or the package.
