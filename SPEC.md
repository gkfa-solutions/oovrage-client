# SPEC — plugin oovrage-client

**Date** : 2026-10-19 — **Statut** : cadrée (piste A vérifiée le 2026-10-19)

## Le besoin

Aujourd'hui, le client parle au Correspondant en ajoutant un connecteur personnalisé dans claude.ai, avec
une adresse par projet (`https://<plateforme>/mcp/<slug>`). Quand un client a plusieurs projets, il a
plusieurs connecteurs aux outils identiques (mêmes noms, descriptions qui ne nomment pas le projet) :
Claude peut se tromper de projet ou n'en appeler aucun, et le client ne sait pas quoi dire pour déclencher
un geste (dépôt d'un ticket, revue, vote…).

Idée retenue : un plugin Claude Code à part, **oovrage-client**, que le client installe une fois. Il
travaille dans un dossier par projet ; un fichier de config dans ce dossier dit de quel projet il s'agit.

## Ce que fait le plugin

- Un skill `/oovrage-client:correspondant` que le client lance dans le dossier de son choix.
  - Dossier **sans** fichier de config : le skill demande le projet (adresse de la plateforme + projet),
    puis écrit le fichier de config. C'est le **seul fichier** que le plugin a le droit de créer.
  - Avant tout, le skill vérifie le dossier (son chemin, et son contenu par `Glob`). Dossier général de
    l'ordinateur (racine, dossier personnel, Bureau, Documents, Téléchargements, dossier du système) ou
    dossier d'un projet en cours (`.git`, `_projet`, `package.json`, `src`, fichiers de travail…). Le
    skill juge, il ne coche pas une liste : ce que le plugin et Claude Code créent eux-mêmes
    (`.oovrage-client.json`, `.claude/settings.local.json`, `.DS_Store`…) ne compte pas, un ou deux
    documents posés par la personne non plus, et un dossier qui va bien passe sans un mot.
    Sinon : il avertit, n'y écrit rien, propose un nouveau dossier (`~/oovrage/<projet>` pour un dossier
    général, `<projet>-oovrage` à côté pour un projet en cours), y écrit le fichier de config
    avec l'accord de la personne, et lui demande de relancer Claude Code dedans. Si le fichier de config
    est déjà dans un tel dossier, le garde-fou empêche d'écrire ailleurs : le skill demande à la personne
    de déplacer le fichier elle-même.
  - Dossier **avec** fichier de config : le skill lit le projet, appelle `accueil`, et la conversation
    démarre sur ce projet. Si la personne a posé une question en lançant le Correspondant, il y répond
    d'abord, en court, puis propose en une ligne de voir ce qui l'attend (bouton « Voir ce qui m'attend ») ;
    sans question, le visuel d'accueil. Si une relance l'arrête avant (nouveau dossier, connexion), il lui
    demande de reposer sa question après. Si le fichier n'a pas de champ `organisation` (fichier d'avant les
    organisations), le skill appelle d'abord `mes_organisations` : une seule, il la prend sans question ;
    plusieurs, il demande une fois ; puis il réécrit le fichier en gardant `plateforme` et `projet`. Il ne la
    redemande jamais.
  - Fichier absent : organisation d'abord (`mes_organisations`, automatique s'il n'y en a qu'une), puis
    `mes_projets` avec l'argument `organisation`.
  - **Conduite servie par `accueil` (2026-11-27)** : la conduite et les règles du projet (annonces, réponses
    aux questions, statuts, priorité, dépôts, suite de chaque message) viennent d'`accueil`. Le skill ne
    porte que ce qui est propre au dossier et à Claude Code : le dossier, `.oovrage-client.json` et le choix
    de l'organisation et du projet, la connexion `/mcp`, le démarrage, le rendu `show_widget` du visuel
    d'accueil et des choix en boutons, la commande d'envoi. Il tutoie la personne.
  - Spec de bloc à valider qui pose des questions (au plus quatre, chacune avec notre recommandation) :
    `accueil` et `questions_en_attente` en donnent le nombre (`propositions_a_valider[].questions`), `lire`
    les rend (`questions`, `questions_note`). Le Correspondant annonce ce nombre, montre chaque question avec notre
    recommandation, propose d'y répondre une par une par `commenter` avec `question` = son numéro (après
    l'accord de la personne, comme tout geste), et dit que valider sans répondre accepte nos
    recommandations. Quand la personne répond comme la recommandation (elle l'accepte, sans rien y ajouter,
    retirer ni conditionner), `commenter` avec `question` et `recommandation: true`. Une réponse qui s'écarte de la recommandation fait réécrire la spec, republiée à
    valider.
  - **Trancher ou commenter (2026-11-19)** : sous chaque question (spec, proposition de vague, décision
    DEC-n), une réponse est retenue, proposée ou défaite. `lire` rend pour chaque question `reponse`
    (`texte`, `par`, `auteur`, `etat` : `retenue` ou `proposee` ; `null` si rien), `reponses_proposees[]`
    et `reponses_defaites[]` ; une DEC-n a une seule question, sans `numero`. `commenter` avec `question`
    et `repondre_question` rendent `etat` : le Correspondant dit « retenue » (la personne a le droit de trancher),
    « proposée, en attente de <qui a le droit> » ou « défaite ». Un commentaire n'est pas une réponse : un
    `commenter` sur une DEC-n n'y répond pas (`repondre_question`, ou `voter` avec `option_id`, qui dépose
    aussi la réponse). `defaire_reponse` (`cible`, `question` pour une spec ou une proposition, `raison`
    facultative) n'est proposé qu'à qui a le droit de trancher, après son accord. Valider accepte les
    recommandations des questions sans réponse mais attend qu'aucune réponse proposée ne reste ; sous une
    spec validée plus rien ne se change (demander au pilote). Erreurs expliquées : `reponse_en_attente`,
    `question_sans_reponse` (`valider`), `spec_en_brouillon` (`valider`), `question_close` (`commenter`, `repondre_question`,
    `defaire_reponse`), `defaire_refuse` (`defaire_reponse`).
- Le plugin embarque son connecteur MCP (déclaré dans le plugin, pas à ajouter à la main).
- Interdiction de créer, modifier ou supprimer tout autre fichier : un garde-fou (hook `PreToolUse` sur
  Write / Edit / MultiEdit / NotebookEdit / Bash / PowerShell) bloque tout le reste. Deux scripts aux
  mêmes règles : `hooks/garde-fou` (bash) et `hooks/garde-fou.ps1` (PowerShell 5.1, pour Windows sans
  bash), déclarés tous deux dans `hooks/hooks.json` (bash en forme « shell » avec `onFailure: continue`,
  PowerShell par `powershell.exe -File`).
  - **Un seul envoi, vers Oovrage (2026-11-19)** : la seule commande admise est l'envoi d'un fichier que la
    personne désigne, au gabarit exact
    `curl -sS -o /dev/null -w '%{http_code}' -F 'fichier=@<chemin absolu>' '<adresse>'` (outil Bash) ou
    `curl.exe -sS -o NUL -w '%{http_code}' -F 'fichier=@<chemin absolu>' '<adresse>'` (outil PowerShell),
    l'adresse étant `https://app.oovrage.fr/api/envois/<jeton>` (jeton de 20 à 400 caractères
    `[A-Za-z0-9_-]`), rendue par l'outil `preparer_envoi` (`cible`, `nom`, `texte` →
    `{ adresse, limite, expire_le }`, 4 Mo, usage unique). Chemin absolu, sans apostrophe, guillemet, `;`,
    `,`, `$`, guillemet inverse, `|`, `&`, `<`, `>`, `%` ni retour à la ligne, sans segment qui commence par
    un point, hors emplacements sensibles (clés, profils de navigateur, réglages du système). La route
    `POST /api/envois/<jeton>` (formulaire `fichier`) répond 201, sinon 400, 403, 404, 410, 413 ou 503 sans
    corps : le skill donne alors le lien de la page (jusqu'à 1 Go ; au-delà, directement au builder).
  - **Le garde-fou n'agit que dans un dossier qui contient le fichier de config.** Ailleurs, il ne fait
    rien : le propriétaire a aussi le plugin `oovrage` (pilote) et ne doit jamais être bloqué dans son
    travail de pilote.

## Le fichier de config

Nom proposé : `.oovrage-client.json` (jamais `_projet/`, `_suivi.yaml`, `.claude/` ni rien que le plugin
`oovrage` reconnaît comme un projet piloté). Contenu proposé :

```json
{ "plateforme": "https://plateforme.example", "organisation": "fjord", "projet": "atlas" }
```

`organisation` est l'identifiant de l'organisation du projet, rempli une seule fois au démarrage (voir
plus haut) ; il part avec l'en-tête `X-Oovrage-Organisation` quand il est valide (même règle de forme que
`projet`), et il est omis sinon.

Aucun jeton dedans : la connexion est gardée par Claude Code dans son propre stockage, hors du dossier.

## Changements côté plateforme (dépôt `oovrage`, `apps/platform`)

1. **Adresse unique** `/mcp` (en plus de `/mcp/<slug>`, qui reste pour claude.ai). Le projet n'est plus dans
   l'adresse : il arrive avec chaque requête.
   - Piste A : un en-tête (ex. `X-Oovrage-Projet`) que Claude Code construit depuis le fichier de config.
     **À vérifier en premier** : Claude Code sait-il ajouter à un serveur MCP de plugin un en-tête calculé
     à partir du dossier courant (variable d'environnement, `headersHelper` ou équivalent) ?
   - Piste B, de repli : chaque outil prend un argument `projet` ; le skill le lit dans le fichier de config
     et consigne à Claude de le passer à chaque appel.
   - **Résultat de l'essai (2026-10-19, Claude Code 2.1.303) : piste A retenue.** Syntaxe qui marche dans
     le `.mcp.json` du plugin :
     `"headersHelper": "${CLAUDE_PLUGIN_ROOT}/scripts/entete-projet \"${CLAUDE_PROJECT_DIR}\""`.
     `${CLAUDE_PROJECT_DIR}` est remplacé par Claude Code dans la config (le helper reçoit le chemin du
     dossier de la session en `$1`) ; la variable n'est pas dans l'environnement du helper, et le helper
     tourne dans le dossier du plugin (son `pwd` ne sert donc pas). L'en-tête part sur chaque requête,
     y compris celles de découverte OAuth (`/.well-known/…`, `/register`) : sans effet.
   - **Puis piste B ajoutée (2026-10-27)** : l'application Claude de bureau sous Windows n'envoie pas
     l'en-tête (connexion refusée en `400 projet_absent`). Chaque outil déclare désormais l'argument
     `projet`, requis, que le skill passe à chaque appel ; l'en-tête reste un repli.
   - Décisions prises par le plan : nom du skill `correspondant` ; nom du serveur MCP `oovrage-client` (pas `correspondant`, qui se
     confondait avec un ancien connecteur du même nom chez le client) ; adresse du connecteur
     `https://app.oovrage.fr/mcp`, en dur (une adresse variable empêchait la connexion depuis
     `/mcp` dans l'application de bureau : « points at a different server URL ») ; un appel d'outil sans
     argument `projet` ni en-tête reçoit l'erreur d'outil `projet_absent` ; projet inconnu ou dont la personne n'est pas membre : `403 projet_refuse`
     (même message) ; portée OAuth `correspondant`, ressource `<origine>/mcp` ; dans un dossier client,
     toute commande shell est bloquée (reconnaître sûrement une commande qui écrit est impossible), sauf
     un seul envoi, vers Oovrage (voir plus haut).
   - **Organisations (2026-10-28)** : outil `mes_organisations` (sans argument) → `{ organisations: [{
     organisation, nom }] }` ; `mes_projets` accepte l'argument facultatif `organisation` (à défaut,
     l'en-tête facultatif `X-Oovrage-Organisation`) ; sans l'un ni l'autre, les projets de toutes les
     organisations de la personne.
2. **Jeton lié à la personne**, plus au projet : aujourd'hui `resolveMcpToken(token, slug)`
   (`src/lib/correspondant/auth.ts`) refuse un jeton d'un autre projet. Avec l'adresse unique, le jeton
   porte l'email ; à chaque requête la plateforme vérifie que la personne est membre du projet demandé, puis
   résout l'instance comme aujourd'hui. Les métadonnées OAuth (`resource`, `scope`) suivent l'adresse unique.
3. **Connexion depuis Claude Code** : le code accepte déjà la boucle locale (`OAUTH_ALLOW_LOOPBACK=1`,
   `src/lib/oauth/config.ts`), coupée en production. L'allumer en production est un geste de production :
   montrer la commande exacte et attendre le go du propriétaire.

La porte du corpus, les portées (dont `code`), les gestes, le journal et l'accord avant écriture restent
ceux d'aujourd'hui : rien ne change dans les droits.

4. **Statuts en libellés (2026-11-10)** : le Correspondant rend des libellés et non des clés.
   `accueil.urgents[].statut` est le statut affiché (l'étape du bloc prime), `urgents[].sujet.statut` le
   libellé de l'étape ; dans `mes_depots[]` (`accueil`, `reprendre`), `statut` est le statut affiché et
   `motif` remplace `releve` ; `lire` d'un ticket rend `statut` et `motif`, `lire` d'un bloc un `statut`
   libellé, `etiquettes` et `raison_abandon` ; `chercher` rend des libellés ; `etat` rend `blocs[].etape`,
   `etiquettes` et `raison_abandon`, et `urgents[].statut`. Le Correspondant les montre tels quels.
5. **Validation par les seuls rôles désignés (2026-11-10)** : `valider` refuse une spec ou des maquettes
   à un client ou une MOA dont le rôle n'est pas désigné (`role_non_designe`) ; le Correspondant l'explique et
   propose `commenter`, sans réessayer. `propositions_a_valider` ne liste que ce qui attend encore la
   personne.

6. **Contrat du 2026-11-19 (Oovrage 1.0.89)** : nom de connexion `plugin:oovrage-client:oovrage-client`
   dans `/mcp`. Outils nouveaux : `preparer_envoi` (voir le garde-fou), `lire_fichier` (`fichier?`,
   `page?`, `images?`, `suite?` : lit une pièce ou un document, sans `fichier` liste les documents),
   `ranger_demande` (`demande`, `action` : `archiver` | `traiter` | `rouvrir` | `partager`, `emails?`),
   `defaire_reponse` (voir plus haut). Outils changés : `lire` rend `pieces` (commentaires, réponses) et
   `documents` (demande) ; `mes_preferences` : voir le contrat 14 ; `reunions` rend aussi `passees` et leur `compte_rendu`
   publié ; `recettes` rend `vagues` (état et plan) ; `deposer` et `completer_depot` ne prennent plus de
   fichier. `deposer` accepte la nature `idea` (section `idee` obligatoire, `apport` facultative) ; la
   relève « En attente d'un bloc » (`attente_bloc`) peut paraître dans les dépôts rendus. `lire`,
   `chercher`, `commenter` et `changer_priorite` portent sur tout dépôt que la personne voit (son sujet, ou
   tout le projet) ; `completer_depot` reste réservé à ses dépôts.

7. **Contrat du 2026-11-20 (Oovrage 1.0.90)** : spec et maquettes liées : `valider` refuse des maquettes
   liées à la spec de leur bloc (`valider_avec_la_spec`) ; `propositions_a_valider` ne les liste pas, et
   la spec de leur bloc porte `avec_maquettes: true`. Le Correspondant annonce les deux ensemble et fait valider
   la spec. Projet sans vagues : en `vagues: off`, `recettes` rend `{ comite: false, vagues: [], recettes:
   [] }` pour tous et refuse une `vague` nommée ; `propositions_de_vague` est vide dans
   `questions_en_attente` et `accueil` ; aucun bloc ne porte de vague.

8. **Contrat du 2026-11-27 (Oovrage 1.4.0)** : la description de `commenter` ajoute « Un message au projet
   sans pièce jointe est vu par le pilote à ses moments de lecture ; une demande passe par un dépôt ou une
   réponse à une question. » Un message sur `__project__` va dans la Discussion du projet ; `commenter` ne
   connaît ni `repond_a` ni `mentions`, et `lire` ne rend pas la Discussion. Le skill n'en change pas.
   `compte_rendu_tache` répond `statut: "rendue" | "ouverte" | "traite"` : faite, bloquée ou refusée
   rendent la tâche, chez le demandeur pour vérification ; « plus tard » la laisse `ouverte` ; `traite`
   seulement pour un assigné qui peut la clore. Un fichier qui répond à une tâche confiée à la personne se
   joint à sa `TAC-n` (`preparer_envoi`, `cible`).

9. **Contrat du 2026-11-27 (Oovrage 1.4.0, téléphone)** : `mes_preferences` : voir le contrat 14. La
   notification sur les appareils se choisit sur l'appareil, depuis « Mes notifications ». Le skill n'en
   change pas.

10. **Plugin à jour (Oovrage 1.4.0)** : le skill écrit sa version en toutes lettres (« Version du plugin :
    x.y.z », égale à `.claude-plugin/plugin.json`, vérifié par `tests/test-skill.sh`) et la passe dans
    l'argument `version_client` de chaque appel d'outil sur `/mcp`, `mes_organisations` et `mes_projets`
    compris : elle dit ce que la session a chargé (après `claude plugin update`, l'ancienne version part
    jusqu'à `/reload-plugins`). La plateforme la compare à la version publiée, lue dans `plugin.json` de la
    branche par défaut de ce dépôt ; plus ancienne ou absente (0.1.20 et avant) → erreur d'outil
    `plugin_a_mettre_a_jour`. Le skill s'arrête alors et donne la commande `claude plugin update
    oovrage-client@oovrage-client` dans un bloc d'une ligne, que la personne lance elle-même (« Run » dans
    l'application de bureau, `!` dans le terminal : ce n'est pas un appel d'outil, le garde-fou ne s'y
    applique pas), puis `/reload-plugins` ; sur claude.ai, il demande de redéposer l'archive, fournie par le
    builder. Le garde-fou ne change pas : la commande reste refusée en appel d'outil. Publier une version (le
    commit de version sur la branche par défaut) arrête donc tous les plugins plus anciens : il part en
    dernier, reprise fusionnée et tests verts. Essai manuel à faire : sur un dossier client jetable (avec
    `.oovrage-client.json`, garde-fou actif), vérifier que « Run » dans l'application de bureau et
    `!claude plugin update oovrage-client@oovrage-client` dans le terminal passent malgré le garde-fou, et
    que `/reload-plugins` fait porter la nouvelle version à l'appel suivant. Les deux voies restent dans le
    skill et le README tant que l'essai n'est pas fait ; une voie bloquée par le hook en sera retirée.

11. **Spec en brouillon lisible (2026-11-27)** : `lire` d'une spec en brouillon rend `brouillon` ; `valider`
    la refuse `spec_en_brouillon` ; une réponse à ses questions est refusée `question_close` ; `commenter`
    sans `question` passe. Le skill le dit et propose `commenter`.

12. **Contrat du 2026-11-30 (Oovrage 1.5.0)** :
    - **« À reprendre »** : outil nouveau `demander_reprise` (`cible`, `note?` facultative, plus
      `version_client` comme tout outil), ouvert avec le geste `valider` de l'instance. La personne a fini de
      commenter une spec « à valider » ou aux questions ouvertes, ou des maquettes à part « à valider », et
      demande une nouvelle version, qui embarquera toutes ses remarques. Un seul « à reprendre » ferme la
      version pour tous. Réponse `{ ok, evenement, apres_decision }` comme les autres gestes. Refus :
      `role_non_designe`, `validation_interdite_metier` (spec « à valider »), `valider_avec_la_spec`
      (maquettes liées à la spec : on le demande sur la spec), `pas_en_validation` (hors validation : un
      retour se donne par `commenter`). `valider` refuse en plus `version_a_reprendre` (une nouvelle version a
      déjà été demandée : celle-ci ne se valide plus) ; `voter` refuse `vote_refuse_en_validation` sur une
      spec ou des maquettes en validation. La description de `commenter` dit que, sur une spec ou des
      maquettes en validation, un commentaire seul ne lance pas de nouvelle version (`demander_reprise` le
      fait), et que sous un brouillon le commentaire attend la version suivante. Le skill (point 9.4)
      demande à la personne si elle a fini avant de proposer `demander_reprise`.
    - **Code avant le titre** : le Correspondant nomme chaque élément par son code puis son titre
      (« BLO-3 · … »), pour les seuls codes `BLO`, `BES`, `DEF`, `CAN`, `TAC`, `DEC`, `MAQ` et `VAG` ; les
      vagues s'appellent `VAG-n`. Une spec, une proposition, un cahier ou un cas se nomme par son titre seul,
      jamais par un identifiant comme `PROPOSITION_VAG-1`. La conduite servie par `accueil` le dit ; le skill
      l'applique au visuel d'accueil (point 5).
    - Version exigée : la plateforme exige la version qui porte cette reprise dès qu'elle est publiée
      (point 10) ; un plugin plus ancien reçoit `plugin_a_mettre_a_jour`.

13. **Contrat du 2026-12-01 (Oovrage 1.7.0)** : `commenter` gagne l'argument facultatif `recommandation`
    (booléen, avec `question` seulement). La réponse porte alors `recommandation: true`, retenue ou proposée
    selon le droit de trancher de la personne, comme le bouton « Accepter la recommandation » à l'écran ; une
    réponse proposée qui la porte n'attend personne sous une spec ou une proposition de vague (elle ne bloque
    pas `valider`), et le pilote peut valider seul une spec dont chaque question a une telle réponse. Sans
    `question`, l'argument ne marque rien. Le skill (point 9.5) passe l'argument quand la personne accepte la
    recommandation telle quelle. Version exigée dès la publication (point 10).

14. **Contrat du 2026-12-15 (Oovrage 1.21.0, notifications À faire / Pour info)** : `mes_preferences` règle
    « Mes notifications », valable pour tous les projets de la personne. Arguments, tous facultatifs (sans
    argument : lecture) : `a_faire` et `pour_info`, la liste des canaux cochés pour la catégorie parmi `email`
    et `discord` (`[]` décoche tout) ; `discord_user_id`, 17 à 20 chiffres, ou `null` pour l'effacer.
    Réponse : `{ a_faire: { categorie, email, discord, appareils }, pour_info: { … }, discord_user_id, portee,
    notes, modifie }` (`appareils` se coche sur l'appareil, depuis « Mes notifications », et n'est jamais
    changé par l'outil). Refus : l'ancienne forme (`notifications`, `inscrit`, `canaux`, `frequence`,
    `pause_jours`, `motifs`) avec `detail: "forme_ancienne:<clés>"` et la forme attendue dans le message,
    rien n'est changé ; Discord coché sans identifiant connu, `detail: "discord_requis"`. Une mention arrive
    toujours ; un À faire dont aucun canal coché ne part arrive par e-mail. Le skill n'appelle pas
    `mes_preferences` avec `notifications` : le Correspondant lit les arguments dans la description de
    l'outil.

15. **Contrat du 2026-12-15 (Oovrage 1.21.0, fichiers fournis d'un cahier)** : sur un cahier de test
    (`cahier_test`) ou un cas (`cahier_cas`), `lire` rend aussi `pieces` : `[{ fichier, nom, type, taille }]`,
    les fichiers fournis du cas puis ceux de son cahier. Chaque `fichier` se lit par `lire_fichier`, avec la
    visibilité du cahier et la portée `cahiers` de l'instance. `contenu` ne porte plus `pieces`. Aucun autre
    contrat ne change. Le skill n'en change pas : il ne décrit pas ce que `lire` rend.

## Compatibilité avec le plugin `oovrage`

- Plugin à part, sans dépendance au plugin `oovrage` ; son code vit dans ce dépôt (`oovrage-client`). Pour la marketplace : soit
  une source qui pointe vers ce dépôt git, soit une marketplace propre à ce dépôt. Tranché : **une marketplace propre à ce dépôt**
  (`.claude-plugin/marketplace.json`, source `./`) ; installation par
  `/plugin marketplace add gkfa-solutions/oovrage-client` puis `/plugin install oovrage-client@oovrage-client`.
  Une entrée dans la marketplace de `oovrage` écrirait le compte GitHub de la société dans ce dépôt-là, ce
  que son test d'anonymat refuse.
- Préfixes séparés : les commandes sont `/oovrage-client:…`, aucune collision avec `/oovrage:…`.
- Le garde-fou ne s'active que là où il y a `.oovrage-client.json` (voir plus haut).
- Rien de nouveau dans le plugin `oovrage` : le pilote continue de gérer les instances par
  `oovrage correspondant`.

## Limites connues

- Le client doit avoir un abonnement Claude payant et Claude Code 2.1.295 ou plus, dans l'application de
  bureau (onglet Code) ou dans le terminal. Le mode Cowork n'est pas vérifié. Depuis claude.ai web et
  mobile, il travaille à l'écran de la plateforme, sans Correspondant.
- Le code lu reste l'instantané publié à la mise en prod (`oovrage code publier`), pas le dépôt.

## Règles du dépôt

- **Aucun nom réel** de client, de projet ou de personne : exemples sur des noms fictifs (atlas, bistro,
  cobalt, ember, fjord…).
- Pas d'estimation de temps ; arbitrer par valeur, complexité et sûreté.
- Vérifier par des tests automatisés, et par un scénario sur un projet d'essai jetable.

## Ordre proposé

1. Essai : un plugin minimal qui déclare un serveur MCP HTTP et tente la piste A (en-tête depuis le dossier).
   Le résultat tranche entre A et B.
2. Plateforme : adresse `/mcp` unique, jeton lié à la personne, tests.
3. Plugin : skill `/correspondant`, fichier de config, garde-fou, tests.
4. Scénario de bout en bout sur un projet d'essai (cobalt), boucle locale allumée en local seulement.
   **Joué le 2026-10-19 en local** : écran de consentement « Correspondant Oovrage pour tous tes projets »
   (cobalt, hôte de retour `127.0.0.1:33418`) ; ancien écran `/mcp/cobalt` inchangé ; flux OAuth en boucle
   locale jusqu'au jeton (`api_tokens` kind `mcp`, `project_slug` NULL) ; `accueil` sur `/mcp` avec
   `X-Oovrage-Projet: cobalt` (journal `correspondant_journal` : `accueil`, `ok`) ; sans en-tête → 400,
   autre projet → 403 ; le skill crée seul `.oovrage-client.json` ; dans ce dossier, `Write notes.md` et
   `ls` sont refusés par le garde-fou ; ailleurs, l'écriture passe. Claude Code atteint `/mcp` avec l'en-tête
   et l'adresse tirée de `OOVRAGE_PLATEFORME`. Défauts trouvés et corrigés : `/mcp` renvoyé vers `/sign-in`
   par le proxy de la plateforme ; entrée de marketplace dans `oovrage` refusée par son test d'anonymat
   (marketplace propre à ce dépôt). Non joué : la connexion `/mcp` dans une session interactive
   (`docs/suivi/DETTE.md`).
5. Go du propriétaire pour la production.
