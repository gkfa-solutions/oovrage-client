#!/bin/bash
# skills/correspondant/SKILL.md et README.md : présents, frontmatter, consignes clés,
# et aucun nom réel dans le dépôt (empreintes partagées avec le dépôt oovrage).
. "$(dirname "$0")/lib.sh"
S="$RACINE/skills/correspondant/SKILL.md"

if [ -f "$S" ]; then ok "skill présent"; else ko "skill présent" "$S absent"; fi
egal "frontmatter : name" "name: correspondant" "$(sed -n '2,6p' "$S" 2>/dev/null | grep '^name:')"
if sed -n '2,6p' "$S" 2>/dev/null | grep -q '^description: .'; then ok "description"; else ko "description" "absente"; fi
for mot in ".oovrage-client.json" "accueil" "l'argument \`projet\`" "/mcp" "Write" "projet_absent" "projet_refuse" "plugin:oovrage-client:oovrage-client" "c'est fait" \
  "Tutoie la personne" "Phrases courtes, mots simples" \
  "Vérifier le dossier" "Glob" "Dossier général" "Projet en cours" "<projet>-oovrage" "oovrage/<projet>" \
  "relance Claude Code" "n'écris rien dans le dossier courant" \
  "Juge le dossier" ".claude/settings.local.json" ".DS_Store" "n'en parle pas et continue" \
  "La conduite et les règles du projet viennent d'\`accueil\`" \
  "La question posée en lançant le Correspondant" "reposer après la" "réponds-y d'abord" "Voir ce qui m'attend" "quand elle demande ce qui l'attend" \
  "show_widget" "reprendre" "À faire pour toi" "Depuis ta dernière visite" "Le projet" "sendPrompt" \
  "livraisons_recentes" "lien_plateforme" "cahiers_a_jouer" "cahiers_facultatifs" "Facultatifs, si tu le souhaites" \
  "urgents" "\`motif\`" "Montre-moi les propositions à valider." "Par quoi veux-tu commencer ?" \
  "mes_organisations" "\"organisation\"" "Ne demande jamais l'organisation deux fois" \
  "mes_projets" "Ne demande jamais le nom court" \
  "Envoyer un fichier" "preparer_envoi" "\`TAC-n\`" \
  "spec_en_brouillon" "\`brouillon\`" "question_close" "\`statut: \"rendue\"\`" \
  "demander_reprise" "version_a_reprendre" "pas_en_validation" "un commentaire seul ne lance pas de nouvelle version" \
  "Chaque élément par son code puis son titre (« BLO-3 · … »)" "jamais un identifiant comme \`PROPOSITION_VAG-1\`" "chacune par son code puis son" \
  "curl -sS -o /dev/null -w '%{http_code}' -F 'fichier=@<chemin absolu>' '<adresse>'" "curl.exe -sS -o NUL -w '%{http_code}' -F 'fichier=@<chemin absolu>' '<adresse>'" "https://app.oovrage.fr/api/envois/<jeton>" "\`201\`" "jusqu'à 1 Go" "Au-delà d'1 Go" "N'utilise le shell que pour la commande d'envoi (point 7)"; do
  if grep -qF -- "$mot" "$S" 2>/dev/null; then ok "skill mentionne $mot"; else ko "skill mentionne $mot"; fi
done
# Tutoiement : plus aucune phrase au « vous » dans le skill.
for vieux in "Vouvoie" "Montrez-moi" "Tapez" "Cliquez"; do
  if grep -qF -- "$vieux" "$S" 2>/dev/null; then ko "tutoiement : plus de $vieux"; else ok "tutoiement : plus de $vieux"; fi
done
if grep -qwi -- "vous" "$S" 2>/dev/null; then ko "tutoiement : plus de vous" "$(grep -nwi -- vous "$S")"; else ok "tutoiement : plus de vous"; fi
for vieux in "plugin:oovrage-client:correspondant" "N'utilise jamais le shell" "cahiers_chez_le_testeur" "salon" "intègre à la version suivante"; do
  if grep -qF -- "$vieux" "$S" "$RACINE/README.md" "$RACINE/SPEC.md" 2>/dev/null; then ko "plus de $vieux"; else ok "plus de $vieux"; fi
done
# Code avant le titre : plus aucun élément nommé par son titre seul.
if grep -qF "jamais d'identifiant nu" "$S" 2>/dev/null \
   || tr '\n' ' ' < "$S" | grep -qE 'chacune par son +titre'; then
  ko "code avant le titre" "un élément encore nommé par son titre seul"
else ok "code avant le titre"; fi
if grep -qF "le reste de la" "$S" 2>/dev/null; then ko "choix hors accueil" "« le reste de la conversation est en texte » contredit les boutons"; else ok "choix hors accueil"; fi
for mot in "passent toujours par des boutons" "sans recopier la" "ToolSearch" "seulement en terminal" "Clique pour confirmer"; do
  if grep -qF -- "$mot" "$S" 2>/dev/null; then ok "choix en boutons : $mot"; else ko "choix en boutons : $mot"; fi
done
if grep -qF "https://app.oovrage.fr" "$S" 2>/dev/null; then ok "adresse par défaut"; else ko "adresse par défaut"; fi

# La version écrite dans le skill est celle du plugin : la session la passe à chaque appel (`version_client`).
V="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$RACINE/.claude-plugin/plugin.json")"
egal "version du skill = plugin.json" "Version du plugin : $V" "$(grep '^Version du plugin : ' "$S" 2>/dev/null)"
for mot in "l'argument \`version_client\`" "\`mes_organisations\` et \`mes_projets\`" "avec le seul argument \`version_client\`" \
  "Plugin à mettre à jour" "plugin_a_mettre_a_jour" "claude plugin update oovrage-client@oovrage-client" \
  "clique sur « Run »" "tape \`!\` suivi de cette" "/reload-plugins" "Tape \`/plugin\`" \
  "Ne lance jamais la commande toi-même" "Demande la nouvelle archive au builder du projet"; do
  if grep -qF -- "$mot" "$S" 2>/dev/null; then ok "mise à jour : $mot"; else ko "mise à jour : $mot"; fi
done

R="$RACINE/README.md"
ORG="$(git -C "$RACINE" remote get-url origin 2>/dev/null | sed -n 's#.*github\.com[:/]\([^/]*\)/.*#\1#p')"
for mot in "/plugin marketplace add $ORG/oovrage-client" "/plugin install oovrage-client@oovrage-client" "/oovrage-client:correspondant" "/mcp" "Valider la spec sans répondre" "refuse d'y travailler" "À reprendre" \
  "## Mettre à jour" "claude plugin update oovrage-client@oovrage-client" "/reload-plugins" "Marketplace auto-update"; do
  if grep -qF -- "$mot" "$R" 2>/dev/null; then ok "README mentionne $mot"; else ko "README mentionne $mot"; fi
done

# Anonymat : la liste d'empreintes du dépôt oovrage, appliquée à ce dépôt-ci. Seule
# exception : le compte GitHub du dépôt (`<compte>/…`), sans lequel le client ne peut pas
# installer le plugin ; il est lu dans le remote, jamais écrit ici.
A="$RACINE/../oovrage/plugins/oovrage/plugin/scripts/tests/test_anonymat.py"
if [ -f "$A" ] && command -v python3 > /dev/null; then
  trouves="$(python3 - "$A" "$RACINE" "$ORG" <<'PY'
import importlib.util, sys
from pathlib import Path
spec = importlib.util.spec_from_file_location("anonymat", sys.argv[1])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
racine = Path(sys.argv[2])
org = sys.argv[3]
for f in sorted(racine.rglob("*")):
    if not f.is_file() or m.IGNORES.intersection(f.parts) or ".superpowers" in f.parts:
        continue
    try:
        lignes = f.read_text(encoding="utf-8").splitlines()
    except (UnicodeDecodeError, OSError):
        continue
    for n, ligne in enumerate(lignes, 1):
        if org:
            ligne = ligne.replace(org + "/", "")
        if any(m.empreinte(c) in m.INTERDITS for c in m.candidats(ligne)):
            print(f"{f.relative_to(racine)}:{n}")
PY
)"
  egal "aucun nom réel" "" "$trouves"
else
  printf 'test-skill.sh : liste d'"'"'empreintes du dépôt oovrage introuvable, anonymat non vérifié\n' >&2
fi

fin
