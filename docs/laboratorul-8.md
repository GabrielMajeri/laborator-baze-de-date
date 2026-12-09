# Laboratorul 8

!!! abstract "Obiective"

    Să descoperim ce este MongoDB (un sistem de baze de date orientat pe documente, NoSQL) și cum îl putem configura local împreună cu `mongosh`, `mongo-express` și DataGrip. Să înțelegem principalele diferențe față de bazele de date relaționale și să exersăm operațiile fundamentale **CRUD** (creare, citire, actualizare și ștergere de documente).

## Introducere în MongoDB

### De ce nu SQL?

În laboratoarele de până acum, am lucrat cu PostgreSQL, un sistem de gestiune a bazelor de date relaționale, cu care am interacționat prin intermediul limbajului SQL (_Structured Query Language_). Așa cum am discutat anterior, paradigma relațională a apărut în anii '70 și pentru mult timp a fost (și încă este) fundamentul proiectării bazelor de date software.

Având în vedere popularitatea limbajului SQL și familiaritatea pe care am dobândit-o cu acesta, poate fi neclar de ce am încerca să folosim și alte tipuri de SGBD-uri. Pe parcursul acestor laboratoare, ne-am lovit însă și de limitările și dificultățile asociate modelelor relaționale, care în practică ajung să fie foarte complicate: scheme rigide greu de modificat când datele sunt neomogene, necesitatea multor operații `JOIN` pentru a reconstrui un obiect complex din mai multe tabele, sau dificultatea distribuirii tranzacțiilor stricte pe mai multe servere (așa cum am văzut în [laboratorul precedent](laboratorul-7.md#complexitatea-si-limitarile-tranzactiilor-concurente-in-sql)). Bazele de date „alternative” nu sunt un panaceu, dar vom vedea în următoarele câteva laboratoare la ce sunt utile și ce avantaje și dezavantaje au.

### Ce înseamnă NoSQL?

Așa cum v-am spus și în primul laborator (și ați discutat mai pe larg și la curs), pe lângă datele _tabelare_, care se potrivesc cu modelul _relațional_, avem tot felul de alte tipuri de date:

- **Documente** neomogene
- **Serii de timp**
- **Grafuri**
- **Chei și valori** (_dicționare_)

Termenul **NoSQL** (_Not Only SQL_) desemnează această familie diversă de SGBD-uri care nu folosesc modelul tabelar clasic ca reprezentare principală. Baza de date de tip NoSQL pe care o vom studia începând cu acest laborator este [MongoDB](https://www.mongodb.com/), care este un SGBD orientat pe **documente**. În MongoDB, datele sunt stocate în documente asemănătoare formatului JSON (_JavaScript Object Notation_), care sunt foarte flexibile și pot conține structuri de date complexe (liste și obiecte imbricate) direct într-o singură înregistrare.

### Documente, colecții și diferențele față de SQL

Pentru a face tranziția mai ușoară de la PostgreSQL la MongoDB, este util să comparăm termenii echivalenți din cele două lumi:

| Concept în SQL (PostgreSQL) | Echivalent în MongoDB | Observații |
| - | - | - |
| `DATABASE` (bază de date) | `database` (bază de date) | Container logic pentru colecții. |
| `TABLE` (tabel) | `collection` (colecție) | Grupează documente înrudite, dar **nu impune o schemă fixă**. |
| `ROW` (rând / tuplu) | `document` | Un obiect JSON/BSON care poate conține liste și sub-documente. |
| `COLUMN` (coloană) | `field` (câmp / pereche cheie–valoare) | Câmpurile pot diferi de la un document la altul în aceeași colecție. |
| `PRIMARY KEY` | Câmpul `_id` | Unic în colecție; dacă nu îl furnizăm, MongoDB generează automat un `ObjectId`. |
| `FOREIGN KEY` + `JOIN` | Documente imbricate (*embedded*) / liste | Datele asociate sunt adesea stocate direct în același document, evitând `JOIN`-urile. |

Două idei sunt esențiale pentru a înțelege cum lucrează MongoDB:

- **JSON și BSON**: La nivel vizual (în terminal sau în aplicații), documentele arată ca obiecte JSON (cu perechi `"cheie": valoare`, liste `[...]` și sub-documente `{...}`). Intern însă, MongoDB stochează datele în format binar [**BSON**](https://www.mongodb.com/docs/manual/reference/bson-types/) (_Binary JSON_), care este mai rapid de parcurs și adaugă tipuri de date absente din JSON-ul clasic, precum `ObjectId`, `Date`, `Int32`/`Int64` sau `Decimal128`.
- **Schemă flexibilă (*dynamic schema*)**: Într-un tabel PostgreSQL, toate rândurile trebuie să aibă exact aceleași coloane, iar adăugarea unei coloane noi cere `ALTER TABLE`. Într-o colecție MongoDB, un document pentru un senzor de temperatură poate avea câmpul `range_c`, în timp ce alt document din aceeași colecție — pentru un senzor LIDAR — poate avea `scan_rate_hz` și `range_m`, fără să fie nevoie de valori `NULL` pentru câmpurile neaplicabile.

!!! note "Flexibilitatea nu înseamnă lipsă totală de disciplină"

    Faptul că MongoDB nu impune o schemă strictă la nivelul colecției oferă viteză la prototipare și naturalețe pentru date eterogene, însă mută în aplicația noastră responsabilitatea de a păstra denumirile câmpurilor și tipurile de date consecvente. Vom discuta despre modelarea datelor și validarea schemelor în laboratorul următor.

## Configurarea unei instanțe locale de MongoDB

[MongoDB](https://www.mongodb.com/) este software cu sursă disponibilă (*source-available*), distribuit în două ediții: [_Community_](https://www.mongodb.com/products/self-managed/community-edition) și [_Enterprise_](https://www.mongodb.com/products/self-managed/enterprise-advanced). Având în vedere că vrem să-l folosim doar pentru învățare și scopuri necomerciale, putem folosi fără probleme varianta _Community_. Ghidul oficial de instalare este disponibil [aici](https://www.mongodb.com/docs/manual/administration/install-community/).

### Containerizat

La fel ca pentru PostgreSQL, vă recomandăm să lucrați cu o instanță locală de MongoDB într-un [container](https://en.wikipedia.org/wiki/Containerization_(computing)), ca să nu afectați programele instalate pe calculatorul vostru și să vă fie mai ușor să o recreați în caz că se strică ceva.

Pentru a porni o instanță de MongoDB Community Edition într-un container, putem folosi comanda `podman run` (sau `docker run`, dacă folosiți Docker), la fel ca în [laboratorul 1](laboratorul-1.md#containerizat). Comanda de mai jos pornește un container cu MongoDB, expunând portul `27017` pe calculatorul nostru și configurând utilizatorul inițial `root` cu parola `parola`:

```bash
podman run \
    --detach \
    --name mongo-laborator \
    --env MONGO_INITDB_ROOT_USERNAME=root \
    --env MONGO_INITDB_ROOT_PASSWORD=parola \
    --publish '27017:27017' \
    docker.io/mongo:latest
```

Ulterior, ne vom conecta la acest container folosind numele de utilizator `root` și parola `parola` pe adresa `localhost:27017`. Dacă vreți să verificați dacă serverul a pornit fără erori, puteți inspecta logurile containerului:

```bash
podman logs mongo-laborator
```

Nu uitați că puteți opri și porni oricând containerul de MongoDB folosind:

```bash
podman stop mongo-laborator
podman start mongo-laborator
```

!!! danger "Atenție"

    Pentru a șterge complet containerul împreună cu datele salvate în el (de exemplu, dacă vreți să resetați totul de la zero), puteți rula:

    ```bash
    podman rm --force --volumes mongo-laborator
    ```

### Direct pe calculatorul nostru

Dacă vreți să instalați MongoDB direct pe calculatorul vostru, fără să folosiți containere, urmați pașii din [ghidul oficial de instalare](https://www.mongodb.com/docs/manual/administration/install-community/) pentru MongoDB Community.

Detaliile diferă în funcție de sistemul de operare folosit: pe Windows, trebuie să descărcați fișierul de instalare `.msi`; pe macOS, puteți folosi `homebrew`; pe Linux, puteți instala pachetele oficiale oferite pentru distribuția voastră (cu `apt` sau `dnf`).

## Interfața de linie de comandă `mongosh`

Echivalentul utilitarului `psql` din PostgreSQL este [`mongosh`](https://www.mongodb.com/docs/mongodb-shell/) (*MongoDB Shell*), o interfață interactivă în linia de comandă bazată pe JavaScript, în care putem scrie direct comenzi pentru a interoga și modifica baza de date.

Dacă folosiți containerul creat mai sus, nu este nevoie să instalați nimic suplimentar — `mongosh` este deja inclus în imaginea de MongoDB și îl puteți porni cu:

```bash
podman exec -it mongo-laborator mongosh -u root -p parola --authenticationDatabase admin
```

Parametrul `--authenticationDatabase admin` este necesar deoarece utilizatorul `root`, creat automat de variabilele de mediu `MONGO_INITDB_ROOT_*`, este stocat în baza de date de sistem `admin`.

Dacă ați instalat MongoDB direct pe calculatorul vostru (sau ați instalat separat [pachetul `mongosh`](https://www.mongodb.com/try/download/shell)), vă puteți conecta direct cu:

```bash
mongosh "mongodb://root:parola@localhost:27017/?authSource=admin"
```

(sau simplu `mongosh`, dacă instanța locală nu are autentificare activată).

După conectare, veți ajunge într-un prompt interactiv (de forma `test>`). Câteva comenzi esențiale de navigare în `mongosh`:

```javascript
show dbs          // listează bazele de date existente (care conțin cel puțin un document)
use lab8          // comută la baza de date `lab8`
db                // afișează numele bazei de date active
show collections  // listează colecțiile din baza de date activă
exit              // închide sesiunea mongosh
```

!!! note "Crearea leneșă (*lazy creation*) în MongoDB"

    Spre deosebire de SQL, unde rulăm explicit `CREATE DATABASE ...` și `CREATE TABLE ...`, în MongoDB comanda `use lab8` nu creează imediat baza de date pe disc — aceasta nu va apărea în `show dbs` decât după ce inserăm cel puțin un document într-o colecție. La fel, colecțiile se creează automat la prima inserare.

## Interfețe grafice pentru MongoDB

La fel ca în cazul serverului PostgreSQL, serverul MongoDB nu vine cu o interfață grafică inclusă. Dacă vrem să explorăm vizual bazele de date și documentele, putem folosi aplicația web [`mongo-express`](https://github.com/mongo-express/mongo-express) sau [DataGrip](https://www.jetbrains.com/datagrip/) (care are integrare dedicată pentru MongoDB).

### Interfața web `mongo-express`

#### Containerizat

Putem rula `mongo-express` direct în Podman (sau Docker) folosind [imaginea oficială](https://hub.docker.com/_/mongo-express/):

```shell
podman run \
    --detach \
    --name mongo-express-laborator \
    --env 'ME_CONFIG_MONGODB_URL=mongodb://root:parola@host.containers.internal:27017/?authSource=admin' \
    --publish '8081:8081' \
    docker.io/mongo-express
```

După pornire, interfața web este accesibilă din browser la adresa [`http://localhost:8081`](http://localhost:8081). Deoarece nu am modificat setările implicite, credențialele de autentificare din browser sunt username `admin` și parola `pass`.

<figure markdown="span">
![mongo-express - Panoul principal cu lista bazelor de date și starea serverului](images/mongo/mongo-express-dashboard.png)
<figcaption>Panoul principal al interfeței web mongo-express</figcaption>
</figure>

!!! tip "Dacă folosiți Docker în locul Podman"

    În comanda de mai sus, înlocuiți `host.containers.internal` cu `host.docker.internal` pentru ca `mongo-express` să poată comunica cu containerul MongoDB pornit pe `localhost:27017`.

#### Direct pe calculatorul nostru

`mongo-express` este o aplicație web bazată pe biblioteca [Express](https://expressjs.com/), deci necesită o instalare de [Node.js](https://nodejs.org/en) și [npm](https://www.npmjs.com/). Dacă aveți deja Node.js instalat, o puteți porni rapid fără container setând variabila de mediu `ME_CONFIG_MONGODB_URL` și rulând `npx mongo-express` (însă varianta containerizată este mai simplă și mai curată).

### DataGrip

Din moment ce am lucrat cu DataGrip și în laboratoarele precedente, o să presupunem că aveți aplicația deja instalată pe calculatorul vostru. Pentru a configura conexiunea la MongoDB, adăugați un nou _Data Source_ de tip **MongoDB**, urmând [instrucțiunile oficiale](https://www.jetbrains.com/help/datagrip/mongodb.html) sau exemplul din imaginea de mai jos:

<figure markdown="span">
![DataGrip - Interfață adăugare nou data source de tip MongoDB](images/datagrip-setup-guide/mongodb-data-source.png)
<figcaption>Configurarea sursei de date de MongoDB în DataGrip</figcaption>
</figure>

Completați câmpurile `Host` (`localhost`), `Port` (`27017`), `User` (`root`) și `Password` (`parola`), apoi verificați conexiunea cu **Test Connection** (DataGrip va descărca automat driverul necesar dacă nu este deja prezent).

După conectare, puteți deschide un _Query Console_ exact ca la PostgreSQL și puteți rula aceleași comenzi `mongosh` (cu completare automată pentru metode și nume de câmpuri), vizualizând rezultatele atât sub formă arborescentă (JSON), cât și tabelară.

<figure markdown="span">
![DataGrip - Vizualizarea unei colecții MongoDB în format tabelar](images/mongo/datagrip-mongo-collection-view.png)
<figcaption>Explorarea unei colecții MongoDB în DataGrip</figcaption>
</figure>

## Operații de bază (CRUD) în MongoDB

Orice aplicație care lucrează cu o bază de date efectuează patru operații fundamentale, cunoscute sub acronimul **CRUD**:

- **Create** (Creare / Inserare)
- **Read** (Citire / Interogare)
- **Update** (Actualizare)
- **Delete** (Ștergere)

În `mongosh`, operațiile asupra unei colecții au forma generală `db.<nume_colectie>.<metoda>(...)`. În exemplele de mai jos, vom folosi o bază de date numită `lab8` și o colecție `devices` pentru echipamente și senzori dintr-un laborator de fizică și robotică.

### Crearea documentelor (`insertOne`, `insertMany`)

Mai întâi selectăm baza de date `lab8`, apoi inserăm un prim document folosind [`insertOne`](https://www.mongodb.com/docs/manual/reference/method/db.collection.insertOne/):

```javascript
use lab8

db.devices.insertOne({
    code: "TEMP-01",
    name: "Senzor temperatură DS18B20",
    type: "sensor",
    power_w: 0.5,
    active: true,
    tags: ["temperature", "waterproof", "1-wire"],
    location: {
        building: "Fizică",
        room: "L104"
    }
})
```

MongoDB va răspunde cu un obiect de confirmare care include identificatorul `_id` generat automat:

```javascript
{
    acknowledged: true,
    insertedId: ObjectId('67574a9e1c2b3d4e5f6a7b8c')
}
```

Observați cum `tags` este o listă de șiruri de caractere, iar `location` este un document imbricat direct în `TEMP-01` — în SQL, pentru a evita repetarea sau limitările unei singure valori, am fi avut nevoie de tabele separate și chei străine.

Pentru a insera mai multe documente într-o singură operație, folosim [`insertMany`](https://www.mongodb.com/docs/manual/reference/method/db.collection.insertMany/) cu o listă (`[...]`) de documente. Observați că fiecare echipament poate avea câmpuri specifice propriului tip:

```javascript
db.devices.insertMany([
    {
        code: "LIDAR-01",
        name: "RPLIDAR A2M8",
        type: "sensor",
        power_w: 2.5,
        active: true,
        range_m: 12,
        scan_rate_hz: 10,
        tags: ["robotics", "navigation", "laser"],
        location: { building: "Fizică", room: "R201" }
    },
    {
        code: "DRONE-01",
        name: "Quadcopter Lab Alpha",
        type: "robot",
        power_w: 180,
        active: true,
        payload_kg: 0.8,
        tags: ["robotics", "aerial"],
        location: { building: "Fizică", room: "R201" }
    },
    {
        code: "SPEC-01",
        name: "Spectrometru USB",
        type: "instrument",
        power_w: 2.0,
        active: false,
        wavelength_nm: { min: 200, max: 850 },
        tags: ["optics", "spectroscopy"],
        location: { building: "Fizică", room: "L104" }
    }
])
```

### Citirea și filtrarea documentelor (`find`, `findOne`)

Pentru a citi documente dintr-o colecție folosim [`find(filtru, proiectie)`](https://www.mongodb.com/docs/manual/reference/method/db.collection.find/) (echivalentul lui `SELECT ... FROM ... WHERE ...` din SQL) sau [`findOne(filtru, proiectie)`](https://www.mongodb.com/docs/manual/reference/method/db.collection.findOne/) atunci când ne interesează un singur document:

```javascript
// Toate documentele din colecție (echivalent SELECT * FROM devices;)
db.devices.find()

// Un singur document care are codul "LIDAR-01"
db.devices.findOne({ code: "LIDAR-01" })

// Filtrare simplă după egalitate
db.devices.find({ type: "sensor" })

// Filtrare pe un câmp imbricat (folosind notația cu punct, între ghilimele)
db.devices.find({ "location.room": "L104" })

// Filtrare pe un element conținut într-o listă (array)
db.devices.find({ tags: "robotics" })
```

#### Operatori de comparație

Pentru condiții mai expresive decât egalitatea simplă, MongoDB folosește operatori prefixați cu `$` în interiorul filtrului:

| Operator | Semnificație | Echivalent SQL |
| - | - | - |
| `$eq` / `$ne` | Egal / Diferit | `=` / `<>` |
| `$gt` / `$gte` | Mai mare / Mai mare sau egal | `>` / `>=` |
| `$lt` / `$lte` | Mai mic / Mai mic sau egal | `<` / `<=` |
| `$in` | Valoarea aparține unei liste | `IN (...)` |

Când punem mai multe câmpuri în același obiect de filtrare, condițiile se combină implicit cu `AND` logic:

```javascript
// Echipamente active cu consum mai mare de 1 W
db.devices.find({ active: true, power_w: { $gt: 1 } })

// Echipamente de tip "sensor" sau "robot"
db.devices.find({ type: { $in: ["sensor", "robot"] } })
```

#### Proiecție, sortare, limitare și numărare

Al doilea argument al metodei `find` se numește **proiecție** și controlează ce câmpuri sunt returnate (`1` pentru a include câmpul, `0` pentru a-l exclude). Câmpul `_id` este inclus implicit dacă nu îl excludem explicit cu `_id: 0`:

```javascript
// Afișează doar numele și consumul (fără _id) pentru echipamentele active
db.devices.find(
    { active: true },
    { name: 1, power_w: 1, _id: 0 }
)
```

Rezultatele unei interogări `find` pot fi sortate și limitate înlănțuind metodele `.sort(...)` (`1` crescător, `-1` descrescător) și `.limit(n)`. Pentru a număra rapid documentele care respectă un filtru, folosim `countDocuments`:

```javascript
// Primele 2 echipamente după consum, în ordine descrescătoare
db.devices.find().sort({ power_w: -1 }).limit(2)

// Câte echipamente active există în baza de date
db.devices.countDocuments({ active: true })
```

### Actualizarea documentelor (`updateOne`, `updateMany`)

Pentru a modifica documentele existente folosim [`updateOne(filtru, operatii)`](https://www.mongodb.com/docs/manual/reference/method/db.collection.updateOne/) (modifică primul document care se potrivește filtrului) și [`updateMany(filtru, operatii)`](https://www.mongodb.com/docs/manual/reference/method/db.collection.updateMany/) (modifică toate documentele care se potrivesc).

Principali operatori de actualizare sunt:

- `$set`: modifică valoarea unui câmp existent sau adaugă un câmp nou dacă nu există;
- `$unset`: șterge un câmp din document;
- `$inc`: incrementează (sau decrementează, cu valoare negativă) un câmp numeric;
- `$push`: adaugă un element nou la sfârșitul unei liste (*array*).

```javascript
// Activăm spectrometrul și îi adăugăm un câmp nou `calibrated`
db.devices.updateOne(
    { code: "SPEC-01" },
    { $set: { active: true, calibrated: true } }
)

// Creștem consumul lui DRONE-01 cu 20 W și îi adăugăm un tag nou
db.devices.updateOne(
    { code: "DRONE-01" },
    {
        $inc: { power_w: 20 },
        $push: { tags: "autonomous" }
    }
)

// Adăugăm un câmp comun tuturor echipamentelor din sala R201
db.devices.updateMany(
    { "location.room": "R201" },
    { $set: { status: "available" } }
)

// Eliminăm câmpul `calibrated` de pe SPEC-01
db.devices.updateOne(
    { code: "SPEC-01" },
    { $unset: { calibrated: "" } }
)
```

!!! warning "Folosiți întotdeauna operatori de actualizare"

    În `updateOne` și `updateMany`, modificările trebuie împachetate în operatori precum `$set` sau `$inc`. Dacă vreți să înlocuiți complet conținutul unui document (păstrând doar `_id`), există metoda separată [`replaceOne`](https://www.mongodb.com/docs/manual/reference/method/db.collection.replaceOne/).

### Ștergerea documentelor (`deleteOne`, `deleteMany`)

Pentru a elimina documente dintr-o colecție folosim [`deleteOne(filtru)`](https://www.mongodb.com/docs/manual/reference/method/db.collection.deleteOne/) și [`deleteMany(filtru)`](https://www.mongodb.com/docs/manual/reference/method/db.collection.deleteMany/):

```javascript
// Șterge un singur document după cod
db.devices.deleteOne({ code: "SPEC-01" })

// Șterge toate documentele din sala L104
db.devices.deleteMany({ "location.room": "L104" })
```

!!! danger "Atenție la filtrele goale"

    Comanda `db.devices.deleteMany({})` (cu filtru gol) șterge **toate** documentele din colecția `devices`, echivalent cu `DELETE FROM devices;` în SQL. Dacă vreți să ștergeți complet colecția (inclusiv indexurile ei), puteți folosi `db.devices.drop()`.

În laboratorul următor vom explora mai în detaliu modelarea datelor în MongoDB, agregările (*aggregation pipelines*) și indexarea, dar acum aveți deja uneltele necesare pentru a începe să lucrați practic cu documente.

## Exerciții

Pentru exercițiile de mai jos, lucrați din `mongosh` (sau din consola de interogare DataGrip) și urmăriți rezultatele și din `mongo-express` dacă l-ați configurat.

1. **Configurare și explorare inițială**:
    - Porniți containerul `mongo-laborator` (sau instanța locală) și conectați-vă cu `mongosh`.
    - Rulați `show dbs`, apoi comutați la o bază de date nouă cu `use lab8_ex`. Rulați din nou `show dbs` — apare `lab8_ex` în listă? Explicați de ce.

2. **Inserarea de documente heterogene**:
    - În `lab8_ex`, creați colecția `experiments` inserând un prim document cu `insertOne` (de exemplu, un experiment de optică sau mecanică) care să conțină cel puțin: un cod (`code`), un titlu (`title`), un câmp numeric (`duration_min` sau `budget`), o listă (`tags` sau `equipment`) și un sub-document imbricat (`supervisor: { name: "...", lab: "..." }`). Verificați apoi cu `show dbs` că baza de date a devenit vizibilă.
    - Adăugați încă 4–5 experimente folosind `insertMany`, incluzând intenționat câmpuri specifice care apar doar la unele dintre ele (de exemplu, `laser_wavelength_nm` la un experiment de optică sau `robot_model` la unul de robotică).

3. **Interogare, filtrare și proiecție**:
    - Afișați toate documentele din `experiments`, apoi extrageți un singur document după cod folosind `findOne`.
    - Scrieți o interogare care filtrează folosind un operator de comparație (`$gt`, `$lte` sau `$in`), una care filtrează după un câmp din sub-documentul imbricat (cu notația cu punct) și una care verifică prezența unui element într-o listă.
    - Afișați primele 2 experimente ordonate descrescător după un câmp numeric, folosind o proiecție care să ascundă `_id`, și calculați numărul total de documente care respectă una dintre condiții cu `countDocuments`.

4. **Actualizarea documentelor**:
    - Folosiți `updateOne` cu `$set` pentru a actualiza un câmp existent și a adăuga un câmp nou (de ex. `status: "completed"`) unui experiment.
    - Folosiți `updateOne` cu `$inc` și `$push` pentru a modifica o valoare numerică și a adăuga un element nou într-o listă a aceluiași document.
    - Folosiți `updateMany` cu `$set` pentru a marca un grup de experimente (de ex. cele dintr-un anumit laborator), apoi eliminați un câmp folosind `$unset`.

5. **Ștergerea documentelor**:
    - Ștergeți un experiment specific folosind `deleteOne` și un grup de experimente folosind `deleteMany`. Verificați cu `find()` și `countDocuments()` ce documente au mai rămas în colecție.

6. **Reflecție (SQL vs. MongoDB)**:
    - Gândiți-vă cum ar fi trebuit să proiectați colecția `experiments` de mai sus în PostgreSQL: de câte tabele și relații ați fi avut nevoie pentru a stoca listele (`tags`/`equipment`), datele despre coordonator și câmpurile specifice fiecărui tip de experiment?
    - Numiți un avantaj concret și un posibil dezavantaj al schemei flexibile din MongoDB pentru acest scenariu.
