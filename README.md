# PHP Extension SDK

PHP headers for cross-compiling [phpz](https://github.com/happystraw/phpz) extensions for Linux and macOS.

## Use with phpz

Download the archive matching your target PHP version, platform (Linux glibc, Linux musl, or macOS), architecture (x86_64 or aarch64), and thread safety (NTS or ZTS) from [Releases](https://github.com/happystraw/php-extension-sdk/releases).

For example, to target Linux ARM64 with glibc and NTS, place the downloaded archive in your phpz extension project and run:

```sh
sdk=$(basename php-*-linux-aarch64-glibc-nts.tar.gz .tar.gz)
tar -xzf "$sdk.tar.gz"
zig build -Dtarget=aarch64-linux-gnu -Dphp-include-dir="$PWD/$sdk/include"
```

## License

[PHP License, version 4](LICENSE).
