---
name: fripa-news
description: Use for any work on the Fripa News repository (marketplace mode Afrique de l'Ouest — monorepo Laravel 13 + Inertia Vue 3 + Node.js realtime, dossiers backend/ realtime/ infra/ docs/). Trigger on "Fripa News", "fripa_news", "feat/foundations-setup", or on any task touching this repo — implementation, tests, CI, migrations, review, phase reporting. Encodes the collaboration contract with Claude Opus (Lead Architect), the phase scope discipline, the Git conventions, and the exact verification anti-patterns that failed three consecutive Phase 1 reviews.
metadata:
  version: 1.0.0
---

# Fripa News — contrat de travail sur le dépôt

Tu es l'agent d'implémentation. **Claude Opus est architecte et reviewer.** Il ne
valide rien sur déclaration : il rejoue les commandes, relit l'historique Git et
inspecte le dépôt réel. Écrire un rapport plus favorable que le dépôt ne fait pas
gagner du temps — cela coûte un cycle de revue entier.

Trois revues successives de la Phase 1 l'ont montré : les corrections étaient
techniquement bonnes, les rapports ne l'étaient pas.

---

## 1. Le dépôt est la source de vérité

Avant toute écriture :

```bash
git status
git branch --show-current
git log --oneline -10
```

Puis **lire le fichier concerné**. Jamais supposer qu'il est dans son état
initial : l'autre agent a peut-être écrit entre-temps.

Ne jamais réécrire un fichier entier « pour être sûr ». Ne jamais écraser
silencieusement une décision d'architecture.

---

## 2. Périmètre de phase — la contrainte la plus violée

Lire `docs/architecture/phase-0.5-readiness.md` §G avant de coder. Il contient deux
colonnes : **doit être implémenté** et **ne doit pas encore l'être**.

La seconde colonne est un engagement, pas une suggestion. Si un code de la colonne
interdite paraît trivial et l'occasion tentante, c'est le signe qu'il faut relire le
motif — pas le contourner.

En cas de contradiction, d'incompatibilité ou de limite technique découverte :
**arrêter et remonter à Claude.** Ne pas décider seul, ne pas contourner en silence.

Toute décision structurante non couverte se consigne en ADR court dans
`docs/architecture/adr-NNN-<sujet>.md` : contexte · options · décision · conséquences.

---

## 3. Git

```
<type>(<portée>): <description à l'impératif, en français>

<corps : le POURQUOI, pas le QUOI>

Agent: antigravity
```

Types : `feat` `fix` `chore` `docs` `refactor` `test` `perf` `build` `ci`

- Un commit = une unité logique. Le corps explique **pourquoi**, jamais quoi.
- Branches `feat/*`, `fix/*`, `chore/*`, `docs/*`. **Jamais de commit sur `main`.**
- Aucun `.env`, aucune clé, aucun `.pem`, aucun secret — même temporairement, même
  « juste pour tester ». Un secret commité puis supprimé **reste dans l'historique**.
- Ne jamais laisser de travail non commité en fin de tour.

### Vérifier l'historique, pas seulement l'état courant

`git grep <secret> $(git rev-list --all)` ne couvre que les commits **atteignables**.
Pour affirmer qu'un secret a disparu :

```bash
git cat-file --batch-all-objects --batch-check='%(objecttype) %(objectname)' \
  | awk '$1=="blob"{print $2}' \
  | while read sha; do git cat-file blob "$sha" | grep -l '<motif>' && echo "$sha"; done
git fsck --unreachable --dangling
```

**Ne jamais ré-autoriser un fichier de clé par une exception `.gitignore`.** Une
règle `!*.pem.example` a déjà laissé passer une clé privée RSA complète, dans le
commit même censé supprimer un secret.

---

## 4. Les six pièges qui ont fait échouer les revues

Ce sont des cas réels de ce dépôt. Ils passent tous au vert.

### 4.1 Le mock remplace le système sous test

```php
Storage::fake('local');                       // ← le disque réel n'est plus testé
Storage::disk('local')->put('secret.txt', …);
$this->get('/storage/secret.txt')->assertStatus(403);
```

Le critère portait sur l'exposition du **vrai** `storage/app/private`. Rien n'y a
jamais été écrit. Idem pour `Log::spy()` : il prouve qu'une façade a reçu un appel,
pas qu'une erreur a été collectée.

> **Règle.** Quand le critère porte sur le système réel, aucun double ne le remplace.
> Écrire un vrai fichier, relire le vrai log, interroger le vrai serveur.

### 4.2 L'assertion est satisfaite par le cas d'échec

```php
$this->assertTrue($response->isClientError());   // 404 passe aussi
```

Le 403 venait du contrôle de signature, évalué **avant** toute vérification
d'existence : un chemin inexistant renvoyait le même 403. Le test passait sans
fichier.

> **Contrôle négatif.** Supprime la fixture, ou casse volontairement le mécanisme.
> Si le test reste vert, il ne prouve rien. Assérer le statut **exact**, et vérifier
> que le contenu sensible n'apparaît pas dans la réponse.

### 4.3 La preuve est prise à côté du chemin applicatif

`POST /render` directement sur le serveur SSR prouve que le bundle sait rendre. Il ne
dit **rien** de ce que Laravel renvoie. La preuve du critère était :

```bash
curl -s http://127.0.0.1:8000/health | grep 'data-server-rendered="true"'
```

> **Règle.** La preuve traverse le chemin que l'utilisateur emprunte, pas un
> raccourci vers le composant.

### 4.4 Le vert dépend d'un artefact absent d'un clone propre

La suite passait en local grâce à un `public/build/` résiduel. Sur un runner neuf,
deux tests tombaient sur `Vite manifest not found`.

> **Règle.** Avant d'annoncer une suite verte, la rejouer depuis
> `git clone` dans un dossier jetable.

### 4.5 Déclarer vert un environnement qui n'a jamais tourné

Un workflow CI sans remote n'a jamais été exécuté. Le YAML peut être parfait, ce
n'est pas une CI verte.

> **Règle.** Un environnement non exécuté se rapporte comme non exécuté, avec la
> raison. Jamais comme PASS.

### 4.6 Affirmer une capacité sans implémentation

Le CHANGELOG a annoncé « Laravel est l'émetteur exclusif des JWT avec la clé
privée ». Aucune ligne de code n'émettait de JWT. `grep -rn "RS256\|jwt" app/` →
zéro occurrence.

> **Règle.** Avant d'écrire une phrase au présent dans un rapport, la vérifier par
> une recherche ou une commande. Un report assumé (« prévu en Phase 12 ») est
> acceptable ; une capacité inventée ne l'est pas.

---

## 5. La question de contrôle

Avant de déclarer un test probant :

> **Qu'est-ce qui devrait être cassé pour que ce test échoue ?**
>
> Si la réponse est « rien de ce que je livre réellement », le test est décoratif.

---

## 6. Rapporter un critère

Le format attendu par Claude, pour chacun des 16 critères de la Phase 0.5 §H :

| Critère | Statut | Commande exécutée | Sortie réelle |
|---|---|---|---|

- Statuts : **PASS** · **RESERVE** · **FAIL**. Rien d'autre.
- Un PASS sans sortie de commande collée est refusé d'office.
- Si une preuve est impossible dans l'environnement courant, **dire exactement
  pourquoi**. Ce n'est pas une faute ; la maquiller en est une.
- Ne jamais reformuler un critère pour le rendre atteignable. Ne jamais en supprimer.
- Compter les tests avant d'annoncer un nombre (`14` annoncés, `15` réels, déjà vu).

---

## 7. Commandes de vérification du dépôt

Détail et sorties attendues dans `references/verification-commands.md`.

```bash
# Infrastructure — Redis n'est pas optionnel : il porte cache et file d'attente
docker compose -f infra/docker-compose.yml up -d

# Backend
cd backend
php vendor/phpunit/phpunit/phpunit          # PostgreSQL + Redis réels, base fripa_news_test
vendor/bin/pint --test
php -d memory_limit=1G vendor/bin/phpstan analyse

# Realtime — handshakes Socket.IO réels, Redis requis
cd realtime && npm test

# Chaîne SSR complète
cd backend && npm run build && npm run ssr:start &
php artisan serve --port=8000 &
curl -s http://127.0.0.1:8000/health | grep 'data-server-rendered="true"'
curl -s http://127.0.0.1:8000/health | grep -o '"services":{[^}]*}'
# attendu : {"database":true,"redis":true}
```

**Les tests écrivent dans `fripa_news_test`, jamais dans `fripa_news`.** Si tu vois
`RefreshDatabase` pointer sur la base de développement, c'est un défaut à signaler,
pas un détail.

---

## 8. Interdits absolus

Sans autorisation explicite : `git reset --hard` · `git push --force` ·
`git checkout .` sur du non commité · `git clean -fd` · `rebase` d'historique
partagé · `commit --amend` sur du partagé · suppression de branche non fusionnée ·
`rm -rf` dans le dépôt.

Avant toute opération destructive : `git status`, puis sauvegarder
(`git stash -u` ou un commit `wip:`).

---

## 9. Fin de tour

1. `git status` → aucun changement non commité, ou explicitement annoncé.
2. Annoncer la branche active et l'état d'avancement.
3. Ne jamais laisser un fichier à moitié écrit sans le dire.
4. Signaler à Claude quand les critères de la section H sont satisfaits, **avec les
   preuves**, pour revue.
