# wheres-my-vds-team

A Rails app that shows which riders from each [Podium Cafe Directeur Sportif (VDS)](https://pdcvds.com) team are on the
startlists of upcoming races. Search for a team by name or manager to see its riders on the next ten men's or
women's races.

## How it works

* Teams and races are loaded into SQLite from the seed files in `db/seeds/` (`teams.csv` and `races.csv`).
* Startlists are scraped from [CyclingFlash](https://cyclingflash.com) on demand (see `Race#refresh_startlist!`) and
  cached on the race for six hours. Reserve riders are excluded.
* A team's riders are matched to a startlist by normalised name (accents, case, hyphens and punctuation ignored), and
  every word of the VDS rider name must appear in the CyclingFlash name.
* The VDS data (teams, rosters, race calendars) comes from the VDS GraphQL API via `Vds::Scraper`. This is only run
  manually at the start of each season to generate the seed files.

## Development

Requirements: Ruby (see `.ruby-version`) and SQLite.

```sh
bin/setup                       # install gems, create and seed the database, then start the server
bin/dev                         # run the app on http://localhost:3000
bin/rails db:seed               # reload seed files into an existing database
bundle exec rspec               # tests
bundle exec rubocop             # linting
bundle exec brakeman -q -w2     # security scan
```

## Deployment

Pushing to `main` deploys to [Render](https://render.com) as a Docker service (`render.yaml`, `Dockerfile`). The
database is not persisted: on every boot `docker-entrypoint.sh` runs `db:prepare db:seed`, which reloads teams and races
from `db/seeds/` and pre-fetches startlists for upcoming races. Changes to the seed files therefore take effect on the
next deploy.

## The VDS GraphQL API

`Vds::GraphQlClient` queries `https://api-pdcvds.mwmbwls.co.uk/graphql`. The API has introspection disabled, so the
schema cannot be downloaded; `lib/vds/schema.graphql` is a hand-maintained subset covering the fields used in
`lib/vds/queries.rb`. If you add a field to a query, add it to the schema too. If the API changes, the queries will
fail with an error from the API rather than returning stale data.

The API only allows a team's riders to be requested for a single team, so `Vds::Scraper.teams` lists the teams and then
fetches each locked team's roster separately (one request per team, roughly 700 per season).

## Each season

The scraper appends to the CSV files in `lib/data/`, so delete any existing ones before running it. It uses the current
year and scrapes both men's and women's data.

Pre-season:
* rename the `races.csv` and `teams.csv` seed files from the previous season, e.g. to `races-2026.csv`
* open a rails console `bin/rails c`
* run `Vds::Scraper.races` to scrape the VDS race calendars
* copy `lib/data/races.csv` to `db/seeds/races.csv`
* the columns are `race_type, name, pcs_name, start_date, stage_count`. `pcs_name` (column 3) is generated from the VDS
  race name; where necessary, amend it to match the race's slug on CyclingFlash, i.e. the `<slug>` in
  `https://cyclingflash.com/race/<slug>-<year>/startlist`

After teams have been revealed:
* open a rails console `bin/rails c`
* run `Vds::Scraper.teams` to scrape team rosters
* copy `lib/data/teams.csv` to `db/seeds/teams.csv`
* where necessary, amend rider names to fix discrepancies between VDS and CyclingFlash. Because matching ignores accents,
  punctuation and extra words in the CyclingFlash name, only differently spelt names or extra words in the VDS name
  need fixing. Historical problems include:
    * `Derek Gee`
    * `Juan Sebastian Molano`
    * `Jhonatan Narvaez`
    * `Tom Pidcock`
    * `Lorenzo Mark Finn`
    * `Mikkel Froelich Honoré`
    * `Florian Sénéchal`
    * `Matisse Van Kerckhove`
    * `Alfred Wright`
    * `Harry Sweeny`
    * `Amanuel Gebreigzabhier`
    * `Rémi Cavagna`
    * `Nicolas Vinokurov`
    * `Sven Erik Bystrøm`
    * `Iván Ramiro Sosa`
    * `Mattéo Vercher`
    * `Kimberly Le Court Pienaar`
    * `Katarzyna Niewiadoma`
    * `Juliette Berthet`
    * `Noemi Rüegg`
    * `Pauline Ferrand-Prévot`
    * `Viktória Chladoňová`
    * `Célia Gery`
    * `Margarita Victoria Garcia`
    * `Mereia Benito`
    * `Julie Van De Velde`
    * `Rosa Klöser`
    * `Urška Žigart`

Pushing the updated seed files to `main` deploys them.
