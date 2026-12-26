# Writes the current upstream versions, addresses and hashes to nix/sources.json.
file=nix/sources.json
if [[ ! -f $file ]]; then
  echo "Run this from the project directory." >&2
  exit 1
fi

sources=$(<"$file")

update() {
  local name=$1 version=$2 url=$3 hash
  if [[ ! $version =~ ^[0-9]+(\.[0-9]+)+$ ]]; then
    echo "$name: no valid version found" >&2
    exit 1
  fi
  if [[ $(jq -r --arg name "$name" '.[$name].url' <<<"$sources") == "$url" ]]; then
    echo "$name: $version is current"
    return
  fi
  hash=$(nix --extra-experimental-features nix-command store prefetch-file --json "$url" | jq -er .hash)
  sources=$(jq --arg name "$name" --arg version "$version" --arg url "$url" --arg hash "$hash" \
    '.[$name] = { version: $version, url: $url, hash: $hash }' <<<"$sources")
  echo "$name: updated to $version"
}

release=$(curl -sSfL https://cdn.uyap.gov.tr/framework/public/latest.json | jq -ec .releases.ubuntu)
url=$(jq -er .downloadUrl <<<"$release")
if [[ $url != https://cdn.uyap.gov.tr/*.deb ]]; then
  echo "adalet-eimza: unexpected address $url" >&2
  exit 1
fi
update adalet-eimza "$(jq -er .latestVersion <<<"$release")" "$url"

# The support page lists every version, each under its upload month.
latest=$(curl -sSfL https://akiskart.bilgem.tubitak.gov.tr/destek/ |
  grep -oE 'https://akiskart\.bilgem\.tubitak\.gov\.tr/[^" ]*/Akia_linux_[0-9_]+[0-9][._]deb_?\.zip' |
  sed -E 's#.*/Akia_linux_([0-9_]+)[._]deb_?\.zip$#\1 &#' |
  sort -uV | tail -n 1) || true
version=${latest%% *}
update libakisp11 "${version//_/.}" "${latest#* }"

printf '%s\n' "$sources" >"$file"
