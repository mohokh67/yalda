# Origin of this source

`astronomy.c`, `include/astronomy.h` and `LICENSE` are copies from
[cosinekitty/astronomy](https://github.com/cosinekitty/astronomy) (MIT license).
`astronomy.c` has one change, see below. The other files are unmodified.

- Release: `v2.1.19`
- Commit: `61dc07020aaa6885d2c7f688a4d82beaf6edb9ef`
- Files in that repo: `source/c/astronomy.c`, `source/c/astronomy.h`, `LICENSE`

SHA-256 of the files in the release:

```
388920479d819713963ffd0f8ab0677944f66c6c94239ceddddd3b0d5d064432  astronomy.c
83a31011957c2b87e22f0828820f370f1a495aa4d51357bb57d714cde839dc00  include/astronomy.h
690dd98cb13ba4db77c6327deea852a816892bb9debbad5943405c66972f8023  LICENSE
```

## The one change

`EARTH_ATMOSPHERE_KM` is `70.918`, not `88.0`. A comment above the line marks it.

The constant sets the size of the shadow of the Earth for Lunar Eclipses, and
nothing else uses it. NASA makes the radius of the Earth 1% larger (the rule of
Danjon): 6378.137 km x 1.01 = 6441.918 km. The library adds this constant to a
radius of 6371 km. With 88 km, 6 of the 228 Lunar Eclipses from 2001 to 2100 are
more than 2 minutes different from NASA. With 70.918 km, all are within 25
seconds. The project owner approved this change in issue #2.

SHA-256 of `astronomy.c` with the change:

```
2364f7eea1c60239264ae6f6cbda2b085cbb722f91227be2cf83310fccaa6a45  astronomy.c
```

## Update

Make no other edits to these files. To update, copy the same three files from a
newer release tag, apply the change again, correct this page, and run
`scripts/ci.sh`. `LunarEclipseTests` fails if the change is missing.

The About screen of the app shows this `LICENSE` file, and says that Yalda
changed one value. Correct that text if the number of changes is different.
