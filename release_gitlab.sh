#!/bin/zsh
# Publica una versión de NX Build en el GitLab de drarek (git.mrdrarek.es/drarek/nxbuild) desde este Mac:
#   ./release_gitlab.sh v1.7.3
# Compila con make_app.sh, sube NXBuild.zip y NXBuild.zip.sha256 al registro de paquetes genérico del proyecto y crea
# la release con su tag (que tiene que apuntar al commit actual) y las notas de esa versión en CHANGELOG.md.
# Necesita glab con sesión en git.mrdrarek.es (glab auth login --hostname git.mrdrarek.es).
# Cuando haya un runner macOS en el GitLab, .gitlab-ci.yml hace lo mismo al subir el tag.
#   GITHUB=1 ./release_gitlab.sh v1.7.3   además publica la misma versión en GitHub (drarekx/nxbuild), para las apps
#                                         que aún buscan ahí (hasta la 1.7.2).
set -euo pipefail
HERE="${0:A:h}"
cd "$HERE"

export GITLAB_HOST=git.mrdrarek.es
HOST="https://git.mrdrarek.es"
PROJECT="drarek/nxbuild"
PID="drarek%2Fnxbuild"
PKG="nxbuild"

TAG="${1:?Uso: ./release_gitlab.sh vX.Y.Z}"
[[ "$TAG" == v<->.<->.<-> ]] || { echo "El tag tiene que ser vX.Y.Z: $TAG" >&2; exit 1; }
VERSION="${TAG#v}"

[[ -z "$(git status --porcelain)" ]] || { echo "Hay cambios sin commit." >&2; exit 1; }
git rev-parse -q --verify "refs/tags/$TAG" >/dev/null || git tag "$TAG"
[[ "$(git rev-parse "$TAG^{commit}")" == "$(git rev-parse HEAD)" ]] || { echo "$TAG no apunta al commit actual." >&2; exit 1; }
if glab api "projects/$PID/releases/$TAG" >/dev/null 2>&1; then echo "La release $TAG ya existe en GitLab." >&2; exit 1; fi

# Las notas: la sección «## vX.Y.Z …» de CHANGELOG.md, sin su título.
NOTES="$(mktemp)"
trap 'rm -f "$NOTES"' EXIT
awk -v v="## $TAG " 'index($0, v) == 1 { on = 1; next } on && /^## / { exit } on' CHANGELOG.md > "$NOTES"
[[ -s "$NOTES" ]] || { echo "CHANGELOG.md no tiene sección «## $TAG (…)»." >&2; exit 1; }

OUT=build ZIP=1 VERSION="$VERSION" BUILD="$(git rev-list --count HEAD)" ./make_app.sh

git push -q gitlab main "$TAG"

for f in NXBuild.zip NXBuild.zip.sha256; do
    echo "Subiendo $f…"
    glab api -X PUT "projects/$PID/packages/generic/$PKG/$VERSION/$f" --input "build/$f" >/dev/null
done

# Enlaces con el dominio público (la API de este GitLab devuelve su dirección interna) y ruta directa, para
# /-/releases/<tag>/downloads/NXBuild.zip y /-/releases/permalink/latest/downloads/NXBuild.zip.
LINKS="[$(for f in NXBuild.zip NXBuild.zip.sha256; do
    printf '{"name":"%s","url":"%s/api/v4/projects/%s/packages/generic/%s/%s/%s","direct_asset_path":"/%s","link_type":"package"},' \
        "$f" "$HOST" "$PID" "$PKG" "$VERSION" "$f" "$f"
done | sed 's/,$//')]"
glab release create "$TAG" --repo "$PROJECT" --name "NX Build $TAG" --notes-file "$NOTES" --assets-links "$LINKS"

# Lo que verán la app y el instalador: la última versión por la API y el zip del registro de paquetes, sin sesión.
curl -fsSL "$HOST/api/v4/projects/$PID/releases/permalink/latest" | grep -q "\"tag_name\":\"$TAG\"" && echo "Última versión: $TAG"
curl -fsSL "$HOST/api/v4/projects/$PID/packages/generic/$PKG/$VERSION/NXBuild.zip" | shasum -a 256 | grep -q "$(cat build/NXBuild.zip.sha256)" \
    && echo "Descarga pública: OK"
echo "Publicada: $HOST/$PROJECT/-/releases/$TAG"

if [[ -n "${GITHUB:-}" ]]; then
    git push -q origin main "$TAG"
    { echo "**NX Build se ha movido a $HOST/$PROJECT.** Esta versión, y las siguientes, se actualizan desde allí."; echo; cat "$NOTES"; } > "$NOTES.gh"
    gh release create "$TAG" build/NXBuild.zip build/NXBuild.zip.sha256 --repo drarekx/nxbuild \
        --title "NX Build $TAG" --notes-file "$NOTES.gh"
    rm -f "$NOTES.gh"
fi
