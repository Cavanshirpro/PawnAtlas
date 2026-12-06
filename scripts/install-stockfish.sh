#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."

case "$(uname -s):$(uname -m)" in
    Linux:x86_64)
        platform=x86-64
        checksum=9defc0d4e55d49c65a6d042f3e571a39fcea499ade6dbe741b53b8c65e03611f ;;
    Linux:aarch64)
        platform=arm64
        checksum=fe26cfd1d9db4c8af3d21e24d9ff34cacb31c1f940085a7583da11796f2bac01 ;;
    *)
        printf 'Bu betik Linux x86-64 ve ARM64 içindir. Diğer sistemlerde UCI motorunu uygulamadan ekleyin.\n' >&2
        exit 1 ;;
esac

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
asset="stockfish-linux-${platform}-universal"
curl --fail --location --retry 2 --silent --show-error \
    "https://github.com/official-stockfish/Stockfish/releases/download/sf_19/$asset.tar.gz" \
    --output "$tmp/$asset.tar.gz"
(cd "$tmp" && printf '%s  %s.tar.gz\n' "$checksum" "$asset" | sha256sum --check)
tar -xzf "$tmp/$asset.tar.gz" -C "$tmp"
binary=$(find "$tmp" -type f -name "$asset" -print -quit)
if [[ -z "$binary" ]]; then
    printf 'Arşivde Stockfish çalıştırılabilir dosyası bulunamadı.\n' >&2
    exit 1
fi
install -Dm755 "$binary" engines/stockfish
printf 'Stockfish kuruldu. %s/engines/stockfish\n' "$PWD"
