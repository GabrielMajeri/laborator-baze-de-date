# Laboratorul 7

!!! abstract "Obiective"

    Să descoperim ce este MongoDB (un sistem de baze de date orientat pe documente, NoSQL) și cum îl putem configura local. Să învățăm cum putem crea colecții în MongoDB și cum putem insera documente în ele. Să învățăm cum putem actualiza sau șterge documentele existente.

## Introducere în MongoDB

### De ce nu SQL?

În laboratoarele de până acum, am lucrat cu PostgreSQL, un sistem de gestiune a bazelor de date relaționale, cu care am interacționat prin intermediul limbajului SQL (_Structured Query Language_). Așa cum am discutat anterior, paradigma relațională a apărut în anii '70 și pentru mult timp a fost (și încă este) fundamentul proiectării bazelor de date software.

Având în vedere popularitatea limbajului SQL și familiaritatea pe care am dobândit-o cu acesta, poate fi neclar de ce am încerca să folosim și alte tipuri de SGBD-uri. Pe parcursul acestor laboratoare, ne-am lovit însă și de limitările și dificultățile asociate modelelor relaționale, care în practică ajung să fie foarte complicate. Bazele de date „alternative” nu sunt o panacee, dar vom vedea în următoarele câteva laboratoare la ce sunt utile și ce avantaje / dezavantaje au.

### Ce înseamnă NoSQL?

Așa cum v-am spus și în primul laborator (și ați discutat mai pe larg și la curs), pe lângă datele _tabelare_, care se potrivesc cu modelul _relațional_, avem tot felul de alte tipuri de date:

- **Documente** neomogene
- **Serii de timp**
- **Grafuri**
- **Chei și valori** (_dicționare_)

Baza de date de tip NoSQL pe care o vom studia începând cu acest laborator este [MongoDB](https://www.mongodb.com/), care este un SGBD orientat pe **documente**. În MongoDB, datele sunt stocate în documente JSON (_JavaScript Object Notation_), care sunt foarte flexibile și pot conține structuri de date complexe.

## Configurarea unei instanțe locale de MongoDB

[MongoDB](https://www.mongodb.com/) este software proprietar, dar vine în două ediții: [_Community_](https://www.mongodb.com/products/self-managed/community-edition) și [_Enterprise_](https://www.mongodb.com/products/self-managed/enterprise-advanced). Având în vedere că vrem să-l folosim doar pentru învățare / scopuri necomerciale, putem folosi fără probleme varianta _Community_. Ghidul oficial de instalare este disponibil [aici](https://www.mongodb.com/docs/manual/administration/install-community/).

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

Ulterior, ne vom continua la acest container folosind numele de utilizator `root` și parola `parola` pe adresa `localhost:27017`.

Nu uitați că puteți opri și porni oricând container-ul de MongoDB folosind

```bash
podman stop mongo-laborator
podman start mongo-laborator
```

### Direct pe calculatorul nostru

Dacă vreți să instalați MongoDB direct pe calculatorul vostru, fără să folosiți containere, urmați pașii din [ghidul oficial de instalare](https://www.mongodb.com/docs/manual/administration/install-community/) pentru MongoDB Community.

Detaliile diferă în funcție de sistemul de operare folosit: pe Windows, trebuie să descărcați fișierul de instalare `.msi`; pe MacOS, puteți folosi `homebrew`; pe Linux, majoritatea distribuțiilor oferă pachete de instalare MongoDB în repo-urile oficiale (i.e. pe care le puteți instala folosind `apt` sau `dnf`).

## Interfețe grafice pentru MongoDB

La fel ca în cazul serverului PostgreSQL, MongoDB nu vine cu o interfață grafică inclusă. Dacă vrem să lucrăm cu baza de date, putem folosi [DataGrip](https://www.jetbrains.com/datagrip/) (care are un driver / plugin de integrare cu Mongo) sau aplicația web dedicată [`mongo-express`](https://github.com/mongo-express/mongo-express).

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

Deoarece nu am modificat setările implicite, credențialele de conectare sunt username `admin` și parola `pass`.

#### Direct pe calculatorul nostru

`mongo-express` este o aplicație web bazată pe biblioteca [Express](https://expressjs.com/), deci necesită o instalare de [Node.js](https://nodejs.org/en) și [npm](https://www.npmjs.com/).

## Configurarea DataGrip

Din moment ce am lucrat cu DataGrip și în laboratoarele precedente, o să presupunem că aveți aplicația deja instalată pe calculatorul vostru. Pentru a configura conexiunea la MongoDB, adăugați un nou _Data Source_, urmând [instrucțiunile oficiale](https://www.jetbrains.com/help/datagrip/mongodb.html) sau exemplul din imaginea de mai jos:

<figure markdown="span">
![DataGrip - Interfață adăugare nou data source de tip MongoDB](images/datagrip-setup-guide/mongodb-data-source.png)
<figcaption>Configurarea sursei de date de MongoDB în DataGrip</figcaption>
</figure>
