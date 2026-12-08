# Laboratorul 7

!!! abstract "Obiective"

    Să înțelegem cum funcționează tranzacțiile în PostgreSQL (`BEGIN`, `COMMIT`, `ROLLBACK`, `SAVEPOINT`) și cum proprietățile **ACID** protejează integritatea datelor. Să reproducem practic anomaliile de concurență (citiri nerepetabile, citiri fantomă, actualizări pierdute, *write skew* și *deadlocks*), să analizăm nivelurile de izolare și mecanismele interne ale PostgreSQL (**MVCC** și blocări), precum și compromisurile și limitările pe care tranzacțiile concurente le impun în sistemele relaționale.

## Ce este o tranzacție și de ce avem nevoie de ea?

Până acum am executat interogări individuale, presupunând implicit că suntem singurii utilizatori conectați la baza de date și că nicio comandă nu se întrerupe la jumătate. În sistemele reale însă, zeci sau mii de cereri rulează simultan pe aceleași tabele.

Să presupunem că echipa `TEAM-ALPHA` transferă `300.00` din buget către `TEAM-BETA`, iar operația este compusă din trei pași SQL:

```sql
-- 1. Scădem suma din contul sursă
UPDATE lab_accounts SET balance = balance - 300.00 WHERE code = 'TEAM-ALPHA';

-- 2. Adăugăm suma în contul destinație
UPDATE lab_accounts SET balance = balance + 300.00 WHERE code = 'TEAM-BETA';

-- 3. Înregistrăm transferul în istoric
INSERT INTO transfers (from_account_id, to_account_id, amount)
SELECT src.id, dst.id, 300.00
FROM lab_accounts AS src, lab_accounts AS dst
WHERE src.code = 'TEAM-ALPHA' AND dst.code = 'TEAM-BETA';
```

Dacă rulăm aceste trei comenzi separat, în modul implicit al PostgreSQL (numit **_autocommit_**, în care fiecare comandă este confirmată imediat pe disk), apar două probleme majore:

- **Eșec parțial**: dacă pasul 1 reușește, dar pasul 2 sau 3 eșuează (de exemplu, din cauza unei constrângeri `CHECK`, a unei întreruperi de rețea sau a unei căderi de curent), banii au dispărut din `TEAM-ALPHA` fără să ajungă în `TEAM-BETA`.
- **Stare intermediară vizibilă**: între pasul 1 și pasul 2, o altă sesiune care calculează bugetul total al laboratorului (`SELECT SUM(balance) FROM lab_accounts;`) va vedea o sumă cu `300.00` mai mică decât cea reală.

O [**tranzacție**](https://www.postgresql.org/docs/current/tutorial-transactions.html) grupează o secvență de operații într-o singură unitate logică de lucru, de tip **„totul sau nimic”**: fie toate modificările devin permanente împreună, fie niciuna nu are efect.

### `BEGIN`, `COMMIT`, `ROLLBACK` și `SAVEPOINT`

Pentru a grupa mai multe comenzi într-o tranzacție explicită în PostgreSQL, folosim:

- **`BEGIN;`** (sau `BEGIN TRANSACTION;`): deschide blocul tranzacției;
- **`COMMIT;`**: validează și salvează permanent toate modificările realizate în tranzacție;
- **`ROLLBACK;`**: anulează toate modificările realizate de la `BEGIN` și readuce baza de date la starea inițială;
- **`SAVEPOINT nume;`** și **`ROLLBACK TO SAVEPOINT nume;`**: creează un punct de salvare intermediar în interiorul tranzacției, permițând anularea parțială a ultimelor comenzi fără a pierde întreaga tranzacție.

```sql
BEGIN;

UPDATE lab_accounts SET balance = balance - 300.00 WHERE code = 'TEAM-ALPHA';
UPDATE lab_accounts SET balance = balance + 300.00 WHERE code = 'TEAM-BETA';

INSERT INTO transfers (from_account_id, to_account_id, amount)
SELECT src.id, dst.id, 300.00
FROM lab_accounts AS src, lab_accounts AS dst
WHERE src.code = 'TEAM-ALPHA' AND dst.code = 'TEAM-BETA';

COMMIT;
```

Dacă ne răzgândim înainte de `COMMIT`, putem rula `ROLLBACK;` și soldurile rămân nemodificate.

!!! warning "Erorile în interiorul unei tranzacții PostgreSQL"

    În PostgreSQL, dacă orice comandă dintr-un bloc `BEGIN ... COMMIT` produce o eroare (de ex. încălcarea unei constrângeri `CHECK (balance >= 0)` sau o eroare de sintaxă), **întreaga tranzacție intră în stare invalidată (*aborted*)**. Orice comandă executată după aceea va fi respinsă cu mesajul:

    ```text
    ERROR:  current transaction is aborted, commands ignored until end of transaction block
    ```

    Chiar dacă rulați `COMMIT;`, PostgreSQL va face de fapt `ROLLBACK`. Pentru a continua să folosiți sesiunea, trebuie să încheiați tranzacția cu `ROLLBACK;` (sau să reveniți la un `SAVEPOINT` creat înaintea comenzii care a eșuat).

Pentru a proteja doar o parte dintr-o tranzacție mai lungă, putem folosi un `SAVEPOINT`:

```sql
BEGIN;

UPDATE lab_accounts SET balance = balance - 100.00 WHERE code = 'TEAM-ALPHA';
SAVEPOINT before_risky_debit;

-- Să presupunem că încercăm să scădem o sumă prea mare și încălcăm CHECK (balance >= 0)
UPDATE lab_accounts SET balance = balance - 5000.00 WHERE code = 'TEAM-GAMMA';
-- Eroare! Revenim doar la savepoint-ul anterior:
ROLLBACK TO SAVEPOINT before_risky_debit;

-- Prima modificare (pentru TEAM-ALPHA) este încă păstrată și o putem confirma:
COMMIT;
```

## Proprietățile ACID

Fiabilitatea tranzacțiilor într-un sistem de gestiune a bazelor de date relaționale este descrisă prin acronimul **ACID** (*Atomicity, Consistency, Isolation, Durability*):

| Proprietate | Ce garantează | Cum este realizată în PostgreSQL |
| - | - | - |
| **A — Atomicitate** (*Atomicity*) | O tranzacție se execută complet sau deloc („totul sau nimic”). | Modificările neconfirmate nu devin definitive decât la `COMMIT`; în caz de eroare sau `ROLLBACK`, sunt eliminate. |
| **C — Consistență** (*Consistency*) | Baza de date trece dintr-o stare validă în altă stare validă, respectând regulile definite. | Constrângerile schemei (`CHECK`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL`) sunt verificate de SGBD; regulile de domeniu complexe rămân în sarcina aplicației. |
| **I — Izolare** (*Isolation*) | Tranzacțiile care rulează simultan nu se interferează și nu expun stări intermediare invalide. | Prin **MVCC** (*Multi-Version Concurrency Control*), snapshot-uri și blocări la nivel de rând (*row locks*), configurabile prin nivelurile de izolare. |
| **D — Durabilitate** (*Durability*) | După ce `COMMIT` a reușit, datele nu se pierd nici în cazul unei pene de curent sau al unui crash. | Prin jurnalul [**WAL** (*Write-Ahead Logging*)](https://www.postgresql.org/docs/current/wal-intro.html): modificările sunt scrise și sincronizate pe disk (`fsync`) înainte ca `COMMIT` să confirme succesul. |

!!! note "Consistența nu este asigurată automat în întregime de SGBD"

    PostgreSQL garantează automat că nicio tranzacție nu poate lăsa un sold negativ (`CHECK (balance >= 0)`) sau o cheie străină invalidă. Totuși, reguli precum „suma totală a bugetelor trebuie să rămână constantă la transfer” sau „două echipe reunite nu pot scădea sub un prag comun” depind de modul în care aplicația grupează comenzile în tranzacții și de **nivelul de izolare** ales.

## Concurență și anomalii la accesul simultan

Când mai mulți utilizatori sau servicii rulează tranzacții în paralel asupra acelorași tabele, izolarea insuficientă poate produce rezultate surprinzătoare.

!!! tip "Cum testăm cu două sesiuni concurente"

    Pentru a observa problemele de concurență, aveți nevoie de **două sesiuni independente** conectate la aceeași bază de date (`lab7`), pe care le vom numi **Sesiunea A** și **Sesiunea B**:

    - **În terminal**: deschideți două ferestre separate și rulați în fiecare `podman exec -it postgres-laborator psql -U postgres -d lab7`.
    - **În DataGrip**: deschideți două console de interogare distincte (*Query Console*) pentru aceeași sursă de date și asigurați-vă că modul tranzacțiilor este setat pe **Manual** (sau folosiți explicit `BEGIN;` / `COMMIT;` în fiecare consolă).

Principalele anomalii care pot apărea la execuția concurentă sunt:

1. **Citire murdară (*Dirty Read*)**: O tranzacție citește modificări făcute de o altă tranzacție care **încă nu a dat `COMMIT`** (și care ulterior poate face `ROLLBACK`). Dacă acest lucru ar fi permis, prima tranzacție ar lua decizii pe baza unor date care nu au existat niciodată oficial.

2. **Citire nerepetabilă (*Non-Repeatable Read*)**: În interiorul aceleiași tranzacții, executăm de două ori același `SELECT` pe același rând (de ex. soldul lui `TEAM-ALPHA`) și obținem **valori diferite**, deoarece între cele două citiri o altă tranzacție a modificat acel rând și a dat `COMMIT`.

3. **Citire fantomă (*Phantom Read*)**: În interiorul aceleiași tranzacții, rulăm de două ori o interogare cu o condiție `WHERE` (de ex. `SELECT COUNT(*) FROM transfers WHERE amount >= 200;`) și apar **rânduri noi** (sau dispar rânduri) în al doilea rezultat, deoarece o altă tranzacție a făcut `INSERT` sau `DELETE` și a dat `COMMIT` între timp.

4. **Actualizare pierdută (*Lost Update*)**: Două tranzacții citesc aceeași valoare inițială, calculează separat o nouă valoare în aplicație și o scriu înapoi. A doua scriere o suprascrie pe prima, astfel încât prima actualizare se pierde complet:

    ```mermaid
    sequenceDiagram
        participant A as Sesiunea A
        participant DB as PostgreSQL (LIDAR-01)
        participant B as Sesiunea B

        Note over DB: available_qty = 10
        A->>DB: BEGIN; SELECT available_qty (primește 10)
        B->>DB: BEGIN; SELECT available_qty (primește 10)
        Note over A: Vrea să comande 3 bucăți (10 - 3 = 7)
        Note over B: Vrea să comande 3 bucăți (10 - 3 = 7)
        A->>DB: UPDATE ... SET available_qty = 7; COMMIT;
        B->>DB: UPDATE ... SET available_qty = 7; COMMIT;
        Note over DB: Rezultat final: 7 în loc de 4 (o comandă pierdută!)
    ```

5. **Scriere încrucișată (*Write Skew*)**: Este o anomalie mai subtilă în care două tranzacții concurente citesc același set de date pentru a verifica o regulă comună, dar modifică **rânduri diferite**. De exemplu, dacă `TEAM-ALPHA` și `TEAM-BETA` au fiecare `1000.00` și politica laboratorului cere ca suma lor combinată să rămână cel puțin `1000.00`, Sesiunea A poate verifica suma (`2000 >= 1000`) și retrage `1000.00` de la `TEAM-ALPHA`, în timp ce Sesiunea B verifică aceeași sumă (`2000 >= 1000`) și retrage `1000.00` de la `TEAM-BETA`. Individual fiecare modificare este validă, dar împreună lasă suma `0.00`.

## Niveluri de izolare (*Isolation Levels*)

Standardul SQL definește patru **niveluri de izolare** care controlează ce anomalii sunt permise în favoarea performanței. Putem alege nivelul de izolare la începutul unei tranzacții și îl putem inspecta în sesiunea curentă:

```sql
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SHOW transaction_isolation;
```

Comportamentul real din **PostgreSQL** este chiar mai strict decât minimul cerut de standardul SQL (detaliat în [documentația oficială](https://www.postgresql.org/docs/current/transaction-iso.html)):

| Nivel de izolare | Dirty Read | Non-Repeatable Read | Phantom Read | Write Skew |
| - | - | - | - | - |
| `READ UNCOMMITTED` | Posibil în SQL / **Imposibil în PG** | Posibil | Posibil | Posibil |
| `READ COMMITTED` *(implicit)* | Imposibil | Posibil | Posibil | Posibil |
| `REPEATABLE READ` | Imposibil | Imposibil | Posibil în SQL / **Imposibil în PG** | Posibil |
| `SERIALIZABLE` | Imposibil | Imposibil | Imposibil | **Imposibil** |

Cum funcționează fiecare nivel în PostgreSQL:

- **`READ UNCOMMITTED`**: În PostgreSQL se comportă identic cu `READ COMMITTED` — citirile murdare nu există niciodată.
- **`READ COMMITTED`** (nivelul implicit): Fiecare interogare (`SELECT`, `UPDATE`, `DELETE`) din tranzacție vede o „fotografie” (*snapshot*) cu toate datele confirmate până în **momentul în care începe acea comandă**. De aceea, două `SELECT`-uri succesive din aceeași tranzacție pot vedea date diferite dacă altă tranzacție a dat `COMMIT` între ele.
- **`REPEATABLE READ`**: Toate comenzile din tranzacție văd același *snapshot* creat la **prima interogare a tranzacției**. În PostgreSQL, acest nivel previne inclusiv *phantom reads*. Dacă două tranzacții `REPEATABLE READ` încearcă să modifice **același rând**, a doua va aștepta finalizarea primei și, dacă prima dă `COMMIT`, a doua este oprită cu eroarea `ERROR: could not serialize access due to concurrent update` (prevenind astfel *lost updates*). Totuși, nu previne *write skew*.
- **`SERIALIZABLE`**: Garantează că rezultatul execuției concurente este echivalent cu o execuție **secvențială** (una după alta) a tranzacțiilor, prevenind inclusiv *write skew*. PostgreSQL folosește tehnica **SSI (*Serializable Snapshot Isolation*)**, care urmărește conflictele de dependență între citiri și scrieri; dacă detectează un ciclu periculos, anulează una dintre tranzacții cu codul `SQLSTATE 40001` (`could not serialize access due to read/write dependencies among transactions`).

## Cum funcționează concurența în PostgreSQL: MVCC, blocări și *deadlocks*

### MVCC (*Multi-Version Concurrency Control*)

Pentru a evita ca citirile să blocheze scrierile (și invers), PostgreSQL folosește [**MVCC**](https://www.postgresql.org/docs/current/mvcc-intro.html). Atunci când un rând este actualizat printr-un `UPDATE`, PostgreSQL nu suprascrie versiunea veche pe loc, ci creează o **nouă versiune a rândului** (*tuple*) pe disk și marchează versiunea veche ca expirată pentru tranzacțiile noi.

Astfel, fiecare tranzacție primește un *snapshot* consistent cu versiunile vizibile la momentul ei:

- **Cititorii nu blochează scriitorii**, iar **scriitorii nu blochează cititorii**.
- Costul ascuns este acumularea de **versiuni moarte** (*dead tuples*), care ocupă spațiu pe disk (*table bloat*) și necesită curățare periodică de către procesul `autovacuum` (sau manual cu `VACUUM`).

### Blocări (*Locks*) și `SELECT ... FOR UPDATE`

Chiar și cu MVCC, două tranzacții nu pot modifica același rând simultan fără coordonare: la un `UPDATE` sau `DELETE`, PostgreSQL achiziționează automat o **blocare la nivel de rând** (*row-level lock*). A doua tranzacție care încearcă să modifice același rând va **aștepta** până când prima execută `COMMIT` sau `ROLLBACK`.

Pentru a preveni *lost updates* atunci când citim o valoare și apoi o actualizăm în `READ COMMITTED`, putem bloca explicit rândurile încă de la citire cu `FOR UPDATE`:

```sql
BEGIN;

-- Blocăm rândul până la finalul tranzacției
SELECT available_qty
FROM equipment_stock
WHERE code = 'LIDAR-01'
FOR UPDATE;

-- Nicio altă tranzacție nu poate modifica (sau bloca cu FOR UPDATE) acest rând acum
UPDATE equipment_stock
SET available_qty = available_qty - 3
WHERE code = 'LIDAR-01';

COMMIT;
```

Dacă nu vrem să așteptăm la infinit după un rând blocat, PostgreSQL oferă variantele `FOR UPDATE NOWAIT` (eșuează imediat cu eroare dacă rândul e blocat) sau `FOR UPDATE SKIP LOCKED` (sare peste rândurile blocate de alte sesiuni, foarte util pentru cozi de procesare).

!!! tip "Inspectarea blocărilor active"

    Dacă o sesiune pare „înghețată”, cel mai probabil așteaptă o blocare deținută de altă tranzacție neîncheiată. Puteți vedea sesiunile blocate interogând catalogul de sistem:

    ```sql
    SELECT pid, state, wait_event_type, wait_event, left(query, 60) AS query
    FROM pg_stat_activity
    WHERE datname = 'lab7';
    ```

### Interblocări (*Deadlocks*)

Blocările introduc riscul de **interblocare (*deadlock*)**: două sau mai multe tranzacții se așteaptă reciproc în cerc, iar niciuna nu poate avansa.

```mermaid
sequenceDiagram
    participant A as Sesiunea A
    participant DB as PostgreSQL
    participant B as Sesiunea B

    A->>DB: BEGIN; UPDATE lab_accounts ... WHERE code = 'TEAM-ALPHA';
    Note over DB: A deține lock pe TEAM-ALPHA
    B->>DB: BEGIN; UPDATE lab_accounts ... WHERE code = 'TEAM-BETA';
    Note over DB: B deține lock pe TEAM-BETA
    A->>DB: UPDATE lab_accounts ... WHERE code = 'TEAM-BETA';
    Note over A,DB: A așteaptă după B!
    B->>DB: UPDATE lab_accounts ... WHERE code = 'TEAM-ALPHA';
    Note over B,DB: B așteaptă după A -> ciclu!
    DB-->>B: ERROR: deadlock detected (40P01) -> ROLLBACK automat
    Note over A,DB: A își poate continua execuția
```

PostgreSQL verifică periodic graful de așteptări (după intervalul `deadlock_timeout`, implicit `1` secundă). Când detectează un ciclu, alege o tranzacție „victimă” și o anulează cu `ERROR: deadlock detected` (`SQLSTATE 40P01`), eliberând blocările astfel încât cealaltă tranzacție să poată continua.

Cea mai simplă metodă de prevenire a *deadlock*-urilor este **accesarea resurselor într-o ordine deterministă** (de exemplu, actualizăm întotdeauna conturile în ordine crescătoare după `id` sau `code`) și păstrarea tranzacțiilor cât mai scurte posibil.

## Complexitatea și limitările tranzacțiilor concurente în SQL

Tranzacțiile și proprietățile **ACID** sunt unul dintre cele mai mari avantaje ale bazelor de date relaționale: ele ne scapă de o mulțime de bug-uri greu de depistat atunci când mai mulți utilizatori modifică datele simultan. Totuși, aceste garanții nu sunt gratuite — pe măsură ce aplicația crește, apar câteva compromisuri importante de care trebuie să ținem cont:

- **Compromisul dintre izolare și viteză**: Cu cât vrem o izolare mai strictă, cu atât baza de date trebuie să facă mai multe verificări, să țină mai multe sesiuni în așteptare și să anuleze mai des tranzacțiile care se suprapun. Din acest motiv, nivelul implicit din PostgreSQL este `READ COMMITTED`, care oferă un echilibru practic între siguranță și viteză, chiar dacă nu previne toate anomaliile posibile.

    ```mermaid
    flowchart LR
        RC["READ COMMITTED<br/>Rapid, puține blocări<br/>(unele anomalii posibile)"] -->|"Mai multă izolare"| RR["REPEATABLE READ<br/>Echilibru bun<br/>(citiri stabile)"]
        RR -->|"Mai multă izolare"| SER["SERIALIZABLE<br/>Siguranță maximă<br/>(mai lent, mai multe reîncercări)"]
        SER -.->|"Mai multă viteză"| RR
        RR -.->|"Mai multă viteză"| RC
    ```

- **Aplicația trebuie să trateze erorile și să țină tranzacțiile scurte**: O tranzacție nu are garanția că va reuși din prima. Dacă două sesiuni intră în conflict sau ajung să se aștepte reciproc, PostgreSQL va anula una dintre ele, iar codul aplicației trebuie să prindă eroarea și să reîncerce operația. În plus, o tranzacție lăsată deschisă prea mult timp (de exemplu, cât timp așteaptă un răspuns de la utilizator) poate bloca alți utilizatori care vor să modifice aceleași rânduri.
- **Costul garanțiilor ACID și al tabelelor normalizate**: Pentru a nu pierde date la o cădere de curent, fiecare `COMMIT` presupune scrierea și confirmarea modificărilor pe disk, ceea ce consumă timp. În paralel, păstrarea versiunilor mai vechi ale rândurilor pentru citirile concurente ocupă spațiu suplimentar. Mai mult, într-o schemă normalizată (cu datele împărțite în mai multe tabele legate între ele), o singură acțiune a utilizatorului ajunge adesea să modifice și să blocheze rânduri din mai multe tabele deodată.
- **Limitele unui singur server (scalarea pe mai multe mașini)**: Cât timp toate datele se află pe un singur server, baza de date coordonează ușor blocările și verificările ACID în memoria locală. Însă atunci când volumul de date sau traficul crește atât de mult încât datele trebuie împărțite pe mai multe servere legate prin rețea, fiecare tranzacție trebuie să aștepte confirmarea tuturor serverelor implicate înainte de a se încheia — ceea ce face operațiile mai lente și mai sensibile la probleme de rețea sau la căderea unui nod.

    ```mermaid
    flowchart TD
        subgraph Single["Un singur server SQL"]
            direction TB
            T1["Tranzacție"] --> DB["Coordonare locală rapidă<br/>(memorie și disk local)"]
        end

        subgraph Multi["Mai multe servere în rețea"]
            direction TB
            T2["Tranzacție"] --> S1["Server 1"]
            T2 --> S2["Server 2"]
            T2 --> S3["Server 3"]
            S1 --> WAIT["Așteaptă confirmarea tuturor prin rețea"]
            S2 --> WAIT
            S3 --> WAIT
        end
    ```

Pe scurt, tranzacțiile ACID stricte sunt esențiale atunci când corectitudinea datelor nu poate fi negociată (operații financiare, gestiunea stocurilor, rezervări), dar pentru scenarii cu trafic uriaș sau date distribuite unde viteza și disponibilitatea primează, aceste garanții pot deveni o limitare greu de scalat.

## Exerciții

Pentru exerciții, creați o bază de date nouă (`lab7`) și încărcați scriptul [`lab_transactions.sql`](data/lab_transactions.sql). Pentru exercițiile 2–6 veți lucra cu **două sesiuni paralele** (`Sesiunea A` și `Sesiunea B`) conectate la `lab7`.

1. **Transfer sigur și recuperare după o eroare**:
    - Realizați un transfer de `250.00` de la `TEAM-ALPHA` la `TEAM-GAMMA` și înregistrați operația în `transfers`, astfel încât o altă sesiune să vadă toate modificările împreună sau niciuna. Verificați din a doua sesiune ce se vede înainte și după finalizarea operației.
    - Într-o nouă secvență de modificări, schimbați numele echipei `TEAM-BETA` în `'AeroDrones v2'`, apoi încercați să scădeți `5000.00` din soldul lui `TEAM-GAMMA` (ceea ce încalcă o constrângere a tabelului). Observați ce se întâmplă dacă încercați să rulați apoi un `SELECT * FROM lab_accounts;`. Cum puteți adapta secvența de comenzi astfel încât redenumirea echipei `TEAM-BETA` să fie păstrată, chiar dacă a doua operație eșuează?

2. **Modificări neconfirmate și citiri repetate**:
    - În **Sesiunea A**, scădeți `100.00` din soldul lui `TEAM-ALPHA`, dar nu finalizați încă operația. Verificați din **Sesiunea B** dacă modificarea este deja vizibilă (testați și cu cel mai permisiv mod de izolare disponibil), apoi anulați modificarea din **Sesiunea A**.
    - În **Sesiunea A**, citiți soldul lui `TEAM-ALPHA` de două ori în interiorul aceluiași bloc de lucru, în timp ce între cele două citiri **Sesiunea B** adaugă `+200.00` aceluiași cont și confirmă modificarea. Notați ce se întâmplă la a doua citire din A, apoi schimbați configurarea din **Sesiunea A** astfel încât ambele citiri să întoarcă exact aceeași valoare, indiferent ce confirmă B între timp.

3. **Numărări consistente în timpul inserărilor**:
    - În **Sesiunea A**, porniți un bloc de lucru și rulați `SELECT COUNT(*) FROM transfers WHERE amount >= 200;`.
    - Cât timp **Sesiunea A** este încă deschisă, inserați în **Sesiunea B** un transfer nou de `400.00` de la `LAB-FUND` către `TEAM-GAMMA` și confirmați-l.
    - Re-executați aceeași interogare `SELECT COUNT(*)` în **Sesiunea A**. Observați diferența, identificați fenomenul și adaptați modul de lucru din **Sesiunea A** astfel încât rândurile inserate între timp să nu schimbe rezultatul în mijlocul analizei.

4. **Comenzi simultane pe același stoc**:
    - Două aplicații vor să comande simultan câte `3` bucăți din `'LIDAR-01'` (stocul inițial este `10`). Simulați acest scenariu în **Sesiunea A** și **Sesiunea B**: fiecare sesiune citește `available_qty` (`10`), calculează `10 - 3 = 7` și actualizează rândul la `7` înainte de confirmarea finală. Verificați stocul rămas și explicați de ce rezultatul este greșit.
    - Resetați stocul la `10` și găsiți **două soluții diferite** astfel încât, atunci când cele două sesiuni rulează concurent, nicio comandă să nu fie ignorată sau suprascrisă.

5. **Transferuri simultane în sens opus**:
    - Simulați două transferuri concurente în direcții opuse: **Sesiunea A** mută `10.00` de la `TEAM-ALPHA` la `TEAM-BETA` (actualizând mai întâi `TEAM-ALPHA`, apoi `TEAM-BETA`), iar **Sesiunea B** mută `10.00` de la `TEAM-BETA` la `TEAM-ALPHA` (actualizând mai întâi `TEAM-BETA`, apoi `TEAM-ALPHA`).
    - Executați actualizările alternativ între cele două sesiuni (prima actualizare în A, prima în B, a doua în A, a doua în B). Observați cum reacționează PostgreSQL, notați eroarea apărută și explicați cum putem preveni problema schimbând doar ordinea operațiilor.

6. **Regulă comună pe două conturi (opțional)**:
    - Setați soldurile pentru `TEAM-ALPHA` și `TEAM-BETA` la `1000.00` fiecare. Presupunem regula că suma combinată a celor două echipe trebuie să rămână întotdeauna cel puțin `1000.00`.
    - **Sesiunea A** vrea să retragă `1000.00` de la `TEAM-ALPHA`, iar **Sesiunea B** vrea simultan să retragă `1000.00` de la `TEAM-BETA`. Fiecare verifică mai întâi că `SELECT SUM(balance) FROM lab_accounts WHERE code IN ('TEAM-ALPHA', 'TEAM-BETA');` este cel puțin `1000.00`, apoi actualizează doar contul propriu.
    - Testați scenariul folosind setarea de izolare găsită la exercițiile 2–3: se respectă regula la final? Ce trebuie să schimbați astfel încât PostgreSQL să împiedice încălcarea regulii?
