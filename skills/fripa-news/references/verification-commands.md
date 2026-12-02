# Fripa News — commandes de vérification et sorties attendues

Référence à citer telle quelle dans un rapport de phase. Une sortie qui diffère de la
colonne « attendu » est un défaut, pas une variation acceptable.

---

## Infrastructure

```bash
docker compose -f infra/docker-compose.yml up -d
docker compose -f infra/docker-compose.yml ps
```

| Vérification | Attendu |
|---|---|
| Conteneurs | `fripa_postgres` et `fripa_redis` en `healthy` |
| Bases créées | `fripa_news` **et** `fripa_news_test` |

```bash
docker exec fripa_postgres psql -U postgres -lqt | cut -d'|' -f1 | grep fripa
docker exec fripa_redis redis-cli ping        # → PONG
```

> Le script `infra/init-multiple-databases.sh` n'est joué qu'à la **création du
> volume**. Sur un volume préexistant, `fripa_news_test` manquera :
> `docker compose -f infra/docker-compose.yml down -v` puis `up -d`.

---

## Backend

```bash
cd backend
cp .env.example .env && composer install && php artisan key:generate
mkdir -p storage/jwt
openssl genrsa -out storage/jwt/private.pem 2048
openssl rsa -in storage/jwt/private.pem -pubout -out storage/jwt/public.pem
php artisan migrate:fresh --seed
npm ci && npm run build
```

| Commande | Attendu |
|---|---|
| `php vendor/phpunit/phpunit/phpunit` | `OK (N tests, M assertions)` — driver `pgsql`, base `fripa_news_test` |
| `vendor/bin/pint --test` | `{"tool":"pint","result":"passed"}` |
| `php -d memory_limit=1G vendor/bin/phpstan analyse` | `[OK] No errors` |

### Prouver que les tests n'utilisent pas SQLite

```bash
php -r 'require "vendor/autoload.php"; $a=require "bootstrap/app.php";
  $a->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
  echo DB::connection()->getDriverName()," ",DB::connection()->getDatabaseName(),PHP_EOL;'
```

Attendu : `pgsql fripa_news` en développement, `fripa_news_test` sous `APP_ENV=testing`.

### Prouver que la suite ne détruit pas la base de développement

Mesurer **avant et après** :

```bash
php artisan migrate:fresh --seed
# noter : countries=2 regions=10 cities=17 users=3
php vendor/phpunit/phpunit/phpunit
# recompter : les mêmes valeurs, sinon l'isolation est cassée
```

---

## Realtime

```bash
cd realtime
cp .env.example .env && npm ci
mkdir -p keys && cp ../backend/storage/jwt/public.pem keys/public.pem
npm test
```

Attendu : `pass 10 / fail 0`. Redis doit tourner — un des tests assère
`redis: connected` et échouera légitimement sinon.

```bash
npm start
curl -s http://127.0.0.1:3000/health
# {"status":"ok","service":"realtime","redis":"connected","timestamp":"…"}
```

### Matrice JWT à couvrir intégralement

| Cas | Attendu |
|---|---|
| RS256 signé par la bonne clé privée | **ACCEPTÉ** |
| RS256 signé par une autre clé privée | refusé — `invalid signature` |
| RS256 expiré | refusé — `jwt expired` |
| HS256 avec la clé publique comme secret | refusé — `invalid algorithm` |
| `alg=none` | refusé |
| Token absent | refusé — `Missing JWT token` |
| Démarrage sans `JWT_PUBLIC_KEY` | `exit 1` + log FATAL |

Le cas « autre clé privée » a été oublié pendant deux revues alors qu'il était
annoncé comme couvert. Il se vérifie en générant une seconde paire RSA.

---

## Chaîne SSR complète

```bash
cd backend
npm run build            # produit public/build/ ET bootstrap/ssr/ssr.js
npm run ssr:start &      # écoute sur 13714
php artisan serve --host=127.0.0.1 --port=8000 &

curl -s http://127.0.0.1:8000/health > /tmp/page.html
grep -q 'data-server-rendered="true"' /tmp/page.html && echo "SSR OK"
grep -o '"services":{[^}]*}' /tmp/page.html
# attendu : {"database":true,"redis":true}
```

> Un `POST http://127.0.0.1:13714/render` **ne prouve pas** le critère 8. Il prouve
> que le bundle sait rendre isolément. La preuve passe par le port 8000.

> Sans serveur SSR démarré, Laravel bascule **silencieusement** en rendu client :
> HTTP 200, `<div id="app"></div>` vide, aucune erreur. Toujours vérifier le
> marqueur, jamais le code de statut seul.

---

## Disque privé

```bash
mkdir -p storage/app/private/probe
echo "SECRET-DE-CONTROLE" > storage/app/private/probe/s.txt

curl -s -o /tmp/r.txt -w "%{http_code}\n" http://127.0.0.1:8000/storage/probe/s.txt
# attendu : 403
grep -q "SECRET-DE-CONTROLE" /tmp/r.txt && echo "FUITE" || echo "aucune fuite"

rm -rf storage/app/private/probe
```

Contrepartie indispensable : avec une **signature relative valide**, la même URL doit
renvoyer `200` et servir le fichier. Sans ce second test, un 403 dû à une route
cassée serait indiscernable d'un contrôle d'accès qui fonctionne.

---

## Suivi d'erreurs — les deux services

```bash
# Backend : mesurer le fichier réel, pas un spy
wc -c backend/storage/logs/errors.log
# … déclencher une erreur volontaire …
tail -1 backend/storage/logs/errors.log
```

Attendu : une ligne JSON portant `service: backend`, `correlation_id`, `exception`,
`message`, `file`, `line`. **Exactement une** entrée par exception — deux signifie
que `->stop()` manque sur le reportable.

```bash
# Realtime : sonde activée uniquement en test/CI
ERROR_PROBE_ENABLED=true npm start &
curl -s -H "X-Correlation-Id: preuve-001" http://127.0.0.1:3000/diagnostics/boom
tail -1 realtime/logs/errors.log
```

Attendu : même forme JSON, `service: realtime`, `correlation_id: preuve-001`.

---

## Secrets dans l'historique

```bash
git cat-file --batch-all-objects --batch-check='%(objecttype) %(objectname)' \
  | awk '$1=="blob"{print $2}' > /tmp/blobs.txt
while read sha; do
  git cat-file blob "$sha" 2>/dev/null | grep -q 'BEGIN.*PRIVATE KEY' && echo "CLE PRIVEE: $sha"
done < /tmp/blobs.txt

git fsck --unreachable --dangling
git ls-files | grep -iE '\.pem$|\.key$|/\.env$'
```

Attendu : aucune sortie sur les trois. Les deux premières couvrent les objets
**non atteignables**, que `git grep $(git rev-list --all)` ignore.

---

## Validation depuis un clone propre

Toujours terminer par là. C'est le seul test qui attrape les dépendances à l'état
local de la machine.

```bash
git clone --branch <branche> <chemin-du-depot> /tmp/verif
cd /tmp/verif/backend
composer install
cp .env.example .env && php artisan key:generate
mkdir -p storage/jwt && openssl genrsa -out storage/jwt/private.pem 2048
openssl rsa -in storage/jwt/private.pem -pubout -out storage/jwt/public.pem
php artisan migrate:fresh --seed
npm ci && npm run build
php vendor/phpunit/phpunit/phpunit
vendor/bin/pint --test
php -d memory_limit=1G vendor/bin/phpstan analyse
cd ../realtime && npm ci && npm test
```

Ce que le clone **ne contient pas** — et qui doit donc être reconstruit :
`vendor/`, `node_modules/`, `public/build/`, `bootstrap/ssr/`, `storage/jwt/`, `.env`.
