# Cerințe proiect

Pentru disciplina „Baze de date - Proiect” de la Robotică, ne așteptăm să realizați un proiect practic centrat pe **proiectarea, implementarea și validarea unei baze de date** care să integreze ideile discutate în cadrul disciplinei „Baze de date” (curs și laborator).

!!! info "Organizare, prezentare și resurse permise"

    - **Format de lucru:** proiectul se realizează **individual**.
    - **Prezentare și predare:** proiectele vor fi prezentate laborantului **în sesiune**.
    - **Utilizarea resurselor online și IA:** folosirea documentației oficiale, a resurselor online și a asistenților AI este permisă și încurajată, cu o condiție esențială: **trebuie să înțelegeți pe deplin și să puteți explica, modifica și depana** la prezentare orice decizie de proiectare, schemă, interogare sau bucată de cod din proiect.

---

## 1. Cerințe de bază (obligatorii)

Cerințele minime vizează exclusiv **baza de date, scripturile aferente și documentația**. Nu este obligatoriu să dezvoltați o aplicație sau o interfață grafică (acestea intră în categoria de punctaj suplimentar, prezentată în secțiunea 3).

### 1.1. Modelarea și structura bazei de date

Alegeți ca bază de date principală **PostgreSQL** sau **MongoDB**:

- **Minim 5 tabele** (pentru SQL) sau **minim 5 colecții** (pentru NoSQL).
- **Cel puțin 3 referințe de tip `FOREIGN KEY`** între tabele (cu politici potrivite `ON DELETE` / `ON UPDATE`), respectiv **minim 3 referințe sau documente imbricate (*embedding*)** între colecțiile NoSQL.
- **Calitatea proiectării:**
    - Pentru **PostgreSQL**: schemă normalizată (cel puțin până la **3NF**), tipuri de date potrivite și constrângeri reale de integritate (`PRIMARY KEY`, `NOT NULL`, `UNIQUE`, `CHECK`), incluzând și cel puțin o relație *many-to-many* (`N:M`) acolo unde domeniul o cere.
    - Pentru **MongoDB**: justificarea alegerii între *embedding* și *referencing* pentru relațiile dintre entități.

### 1.2. Popularea și interogarea bazei de date

- **Scripturi reproductibile:** fișiere SQL (sau scripturi `mongosh` / JS / Python etc.) cu comenzile de creare a structurii și de populare cu date de test, astfel încât baza de date să poată fi recreată curat de la zero.
- **Operații CRUD și interogări complexe (minim 3 rapoarte / interogări relevante):**
    - În **PostgreSQL**: interogări care combină `JOIN` pe mai multe tabele, filtrări, agregări (`GROUP BY`, `HAVING`), sub-interogări, expresii `CTE` (`WITH`) sau funcții fereastră.
    - În **MongoDB**: interogări și *aggregation pipelines* (`$match`, `$group`, `$sort`, `$unwind`, `$lookup`, `$project`).

Cu alte cuvinte: salvații toate codurile pe care le folosiți pentru a crea baza de date și pentru a lucra ulterior cu ea.

---

## 2. Cele 3 etape ale proiectului

Proiectul vostru constă în **3 etape**, iar toate cele trei etape vor trebui documentate (cum ați gândit baza de date, cum ați implementat-o, de ce fel de probleme v-ați lovit, cum ați testat-o că merge etc.):

### Etapa 1: Analiză, design și proiectare

- **Descrierea domeniului:** ce informații gestionează baza de date și care sunt principalele scenarii de utilizare.
- **Diagrama ER / structura datelor:**
    - Pentru SQL: o **diagramă ER** (realizată în [dbdiagram.io](https://dbdiagram.io/), [drawDB](https://www.drawdb.app/), DBeaver, Mermaid, sau chiar desenată pe hârtie), însoțită de explicația tabelelor, cheilor, relațiilor (`1:1`, `1:N`, `N:M`) și a normalizării (până la 3NF).
    - Pentru NoSQL: structura documentelor exemplu pentru fiecare colecție și justificarea relațiilor (referințe vs. *embedding*).

### Etapa 2: Dezvoltare și implementare

- **Crearea și popularea bazei de date:** scripturile DDL (`CREATE TABLE`, constrângeri) și datele inițiale (`INSERT` / scripturi de import / *seed*). Opțional, puteți include și un `compose.yaml` pentru pornirea automată a bazei de date.
- **Interogările proiectului:** scripturile cu operațiile CRUD și interogările/rapoartele complexe salvate și comentate clar.
- **Probleme întâmpinate:** o secțiune în documentație despre dificultățile de care v-ați lovit pe parcurs (erori de modelare, constrângeri care s-au bătut cap în cap, ajustări ale schemei, import de date etc.) și cum le-ați rezolvat.

### Etapa 3: Testare și validare

Documentați și demonstrați concret cum ați verificat că baza de date funcționează corect:

- **Validarea constrângerilor:** exemple concrete de date **valide** acceptate și date **invalide** respinse de baza de date (încălcarea unui `CHECK`, `UNIQUE`, `FOREIGN KEY` sau `NOT NULL`).
- **Verificarea interogărilor:** rularea interogărilor/rapoartelor și verificarea faptului că rezultatele returnate corespund datelor din tabele/colecții (inclusiv cazuri limită, de ex. valori `NULL` sau înregistrări fără corespondent în `LEFT JOIN`).

---

## 3. Cerințe extra

Pentru cei care doresc să meargă dincolo de cerințele minime și să obțină punctaj suplimentar, puteți adăuga oricare dintre următoarele elemente (individual sau combinate):

- **Aplicație sau interfață conectată la baza de date:** o aplicație funcțională (CLI, API web/backend sau o interfață grafică/web — UI) care interacționează cu baza de date și expune operațiile într-un mod plăcut și practic.
- **Persistență poliglotă:** integrarea a cel puțin încă un tip de bază de date din cele studiate la curs/laborator (de ex. **Redis** pentru cache/TTL/contoare/clasamente, **InfluxDB** pentru telemetrie/serii de timp sau **MongoDB** alături de **PostgreSQL**), cu explicarea rolului fiecărei baze de date.
- **Tranzacții și concurență:** definirea și testarea cel puțin a unui flux tranzacțional atomic (`BEGIN ... COMMIT / ROLLBACK`), incluzând demonstrarea unui `ROLLBACK` la eroare sau gestionarea accesului concurent.
- **Indexare și optimizarea performanței:** adăugarea de indecși suplimentari justificați (compuși, parțiali sau unici) pe un volum mai mare de date și analiza comparativă *before / after* folosind `EXPLAIN (ANALYZE, BUFFERS)` (PostgreSQL) sau `.explain("executionStats")` (MongoDB).

---

## 4. Exemplu de organizare a proiectului

Vă puteți organiza materialele în formatul care vi se potrivește cel mai bine (repository Git, arhivă cu scripturi și documentație PDF/Markdown etc.). Mai jos este doar **un exemplu** de structură pentru un proiect SQL:

```text
proiect-baze-de-date/
├── README.md            # Prezentare generală și pașii de rulare
├── schema.sql           # Crearea tabelelor și a constrângerilor
├── seed.sql             # Date de test pentru popularea bazei de date
├── queries.sql          # Operații CRUD, rapoarte și teste de validare
├── erd.png              # Diagrama Entity-Relationship
└── documentatie.md      # Documentația celor 3 etape (sau .pdf)
```

---

## 5. Evaluare și susținere în sesiune

Proiectul face parte din evaluarea practică a disciplinei, alături de examenul scris și testul practic de laborator (cu probleme similare exercițiilor lucrate la ore).

La susținerea **în sesiune**, evaluarea urmărește:

| Componentă | Pondere orientativă | Ce urmărim |
| --- | :---: | --- |
| **Analiză și proiectare** | 30% | Diagramă ER clară, normalizare (3NF), alegerea tipurilor de date și a constrângerilor |
| **Implementare** | 35% | Scripturi corecte și reproductibile, popularea cu date, operații CRUD și minim 3 interogări complexe |
| **Testare și documentație** | 20% | Validarea constrângerilor (date valide/invalide), documentarea celor 3 etape și a problemelor întâmpinate |
| **Prezentare și înțelegere** | 15% | Demo live în sesiune și capacitatea de a explica și ajusta schema sau interogările la cerere |
| **Cerințe extra** | *Bonus* | Aplicație/UI conectată la DB, persistență poliglotă, tranzacții (`COMMIT`/`ROLLBACK`), indecși și analiză `EXPLAIN ANALYZE` |

### Checklist înainte de prezentare

- [ ] Schema are minim 5 tabele și minim 3 `FOREIGN KEY` (sau minim 5 colecții și 3 relații/embedding-uri pentru NoSQL).
- [ ] Scripturile pot recrea și popula baza de date de la zero fără erori.
- [ ] Există minim 3 interogări / agregări complexe și exemple concrete de testare a constrângerilor.
- [ ] Documentația acoperă toate cele 3 etape (design + diagramă ER, implementare + probleme întâmpinate, testare/validare).
- [ ] Sunteți pregătiți să rulați interogările live în sesiune și să explicați fiecare decizie luată (inclusiv pentru cerințele extra, dacă le-ați rezolvat).
