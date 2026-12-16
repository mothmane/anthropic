#!/usr/bin/env bash
# Génère le squelette de départ d'un binôme : il compile, ne contient aucune
# fonctionnalité ni aucun test. Tout le reste se construit pendant la journée.
#
# Usage : scripts/creer-depot-etudiant.sh <dossier-cible>
# Puis  : créer le dépôt vide sur GitHub et y pousser (voir la fin du script).
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "Usage : $0 <dossier-cible>" >&2
  exit 1
fi

SRC="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$1"

if [ -e "$DEST" ]; then
  echo "Erreur : $DEST existe déjà" >&2
  exit 1
fi

mkdir -p "$DEST"
cd "$SRC"

# Squelette : build, point d'entrée, configuration, conventions d'équipe
for f in \
  pom.xml \
  .gitignore \
  api.http \
  src/main/java/com/formation/catalogue/CatalogueApplication.java \
  src/main/resources/application.yml \
  .github/pull_request_template.md \
  docs/01-besoin-metier.md
do
  mkdir -p "$DEST/$(dirname "$f")"
  cp "$f" "$DEST/$f"
done

mkdir -p "$DEST/src/test/java/com/formation/catalogue"

cat > "$DEST/README.md" <<'README'
# Catalogue produits

Service de catalogue de l'enseigne. Voir le besoin dans [docs/01-besoin-metier.md](docs/01-besoin-metier.md).

```bash
mvn test              # lancer les tests
mvn spring-boot:run   # démarrer en local sur http://localhost:8080
```
README

cd "$DEST"
git init -q -b main
git add -A
git commit -q -m "chore: squelette du projet catalogue"

echo "Squelette créé dans $DEST"
echo
echo "Étapes suivantes :"
echo "  1. Créer un dépôt VIDE sur GitHub (ex : mon-org/catalogue-b1)"
echo "  2. cd $DEST && git remote add origin git@github.com:mon-org/catalogue-b1.git && git push -u origin main"
echo "  3. Ajouter mon-org/catalogue-b1 à github_repositories dans infra/bootstrap/terraform.tfvars"
