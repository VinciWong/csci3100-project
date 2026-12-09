# CUHK Lost & Found (CSCI3100 course project, Option B)

> **Course demonstration only.** This is not an official CUHK service. All data is synthetic.

A small multi-tenant SaaS app where each CUHK facility keeps its own online record of found items,
the public can search those items, and registered claimants submit ownership claims that facility
staff review.

| | |
|---|---|
| **Member** | Wong Wan Chi (solo) |
| **Topic** | Option B: Lost and found for CUHK facilities |
| **Deployed URL** | `https://<your-render-service>.onrender.com` ← *fill in after deploying* |
| **CI run for submitted version** | `https://github.com/VinciWong/csci3100-project/actions/runs/<id>` ← *fill in* |
| **Graded commit SHA** | *fill in* |

## Runtime versions

| Component | Version |
|---|---|
| Ruby | 3.3.6 (see `.ruby-version`; any 3.2+ works) |
| Rails | 8.0.x |
| Database | SQLite 3 (development/test), PostgreSQL (production on Render) |
| Auth | Devise 4.9 · Authorization: Pundit 2.4 |
| Tests | RSpec 7 · Cucumber 9 + Capybara (rack_test) · SimpleCov |

## Roles and organizations

| Role | What they can do |
|---|---|
| **Visitor** (not signed in) | Browse and filter public listings; view an item's public fields |
| **Claimant** (self-registers) | Everything a visitor can, plus submit claims with private evidence, and view their own claims |
| **Facility staff** (seeded; belongs to one facility) | Log/edit items for their facility, see private item details, review that facility's claims, confirm collection |

Each **facility is a separate organization**. Seeded facilities: University Library,
University Sports Centre, Yasumoto International Academic Park (YIA).

## Implemented features

**User stories**

1. *Log a found item* – Library staff log an item (title, category, date found, location,
   public description, private details). It appears as **Available** in public search; private details
   (serial numbers, marks) are only visible to that facility's staff.
2. *Claim an item with proof* – A claimant submits ownership evidence and contact details;
   the item becomes **Claim pending**. Only the claimant and that facility's staff can see the evidence.
   Collected items cannot be claimed, and the same claimant cannot claim the same item twice.
3. *Approve / reject claims* – Staff approve or reject claims. Approving one claim automatically
   rejects all other open claims on that item; if every claim is rejected, the item returns to **Available**.
   Staff then confirm collection, which moves the item to **Collected**.

**Business rules** (where they are enforced)

| Rule | Enforcement |
|---|---|
| State flow `available → claim_pending → collected` (and back to `available` when all claims are rejected) | `Item`, `Claim#approve!/#reject!`, `Item#confirm_collection!`; DB check constraint on `items.status` |
| At most one successful claim per item | `Claim` validation **and** partial unique index `index_claims_one_approved_per_item` (`WHERE status = 'approved'`) |
| A claimant cannot claim the same item twice | `Claim` uniqueness validation **and** unique index on `(item_id, claimant_id)` |
| Collected items (or items with an approved claim) cannot be claimed | `Claim#item_must_be_open` validation |
| Only staff of the item's facility can approve/reject claims or confirm collection | `ClaimPolicy`, `ItemPolicy` (server-side, Pundit) – direct URLs/requests return **403** |
| Evidence and contact details are private | `ClaimPolicy#show?`, `ClaimPolicy::Scope`; never rendered on public pages; filtered from logs |
| Facilities are isolated | `ItemPolicy::Scope` / `ClaimPolicy::Scope` restrict staff to their facility; item facility always comes from the signed-in staff member, never from the form |
| Claimants may hold several claims at once | No restriction across different items (tested) |
| Public sign-up can only create claimants | Devise strong params ignore `role`/`facility_id` (tested) |

**Search / filter:** keyword (title + public description only), facility, category, status, and date-found range.
Staff dashboard filters the facility's items by status; claims list filters by claim status.

## Demo accounts

All demo accounts use the password **`password123`** (synthetic, not real credentials).

| Role | Email | Facility |
|---|---|---|
| Staff | `library.staff@demo.test` | University Library |
| Staff | `sports.staff@demo.test` | University Sports Centre |
| Staff | `yia.staff@demo.test` | YIA |
| Claimant | `alice@demo.test` | – |
| Claimant | `bob@demo.test` | – |
| Claimant | `carol@demo.test` | – |

Seed data covers every state: an available item, a claim-pending item with one claim (Sports Centre bottle),
an item with two competing claims (YIA wallet – good for demoing auto-reject), an approved claim awaiting
collection (Library charger), and a collected item (YIA earphones).

## Local setup

```bash
git clone https://github.com/VinciWong/csci3100-project.git
cd csci3100-project

# Skip the production-only pg gem locally (it needs libpq)
bundle config set --local without production
bundle install
# First time only, so the lockfile also works on CI/Render (Linux):
bundle lock --add-platform x86_64-linux

bin/rails db:prepare      # create + migrate (writes db/schema.rb – commit it)
bin/rails db:seed         # demo facilities, users, items, claims (idempotent)
bin/rails server          # http://localhost:3000
```

Reset the database at any time with `bin/rails db:reset`.

## Running the tests

```bash
bin/rails db:test:prepare
bundle exec rspec          # unit + policy + request specs
bundle exec cucumber       # acceptance tests for the three user stories
open coverage/index.html   # merged RSpec + Cucumber coverage
```

| Suite | What it covers |
|---|---|
| `spec/models` | validations, state transitions, one-approved-claim rule (validation + DB index), duplicate claims, search filters |
| `spec/policies` | every Pundit permission for visitor / claimant / own-facility staff / other-facility staff, plus scopes |
| `spec/requests` | direct-URL and crafted-request access restrictions (403), facility isolation, privacy of evidence, invalid actions (422 + messages) |
| `features/*.feature` | BDD scenarios for stories 1–3 including invalid actions and cross-facility access |

**Coverage.** Measured with SimpleCov (line + branch) over `app/`, merging the RSpec and Cucumber runs
(`.simplecov`). Target ≥ 80%. Reported result for the submitted version: **`__%`** ← *fill in from `coverage/index.html` or the CI artifact*.
CI uploads the HTML report as the `coverage` artifact on every run.

## Continuous integration

`.github/workflows/ci.yml` runs on every push to `main` and on pull requests:
install gems → prepare SQLite test DB → `rspec` → `cucumber` → upload coverage.

## Deployment (Render)

`render.yaml` is a Render Blueprint that creates a free PostgreSQL database and a web service.

1. Push to GitHub, then in Render choose **New → Blueprint** and select this repository.
2. Render runs `bin/render-build.sh` (bundle, precompile assets, migrate, seed) and starts Puma.
3. `SECRET_KEY_BASE` is generated by Render; `DATABASE_URL` comes from the database. No secrets are committed.

Health check: `GET /up`.

## One TDD/BDD iteration (Story 3: approve/reject claims)

1. **BDD (red):** wrote `features/review_claims.feature` → *"Approving a claim rejects the other open claims"*.
   It failed because there was no Approve button or route.
2. **TDD (red):** wrote `spec/models/claim_spec.rb` → `#approve!` *"automatically rejects every other open claim"*
   and *"keeps at most one approved claim per item at the database level"*, and
   `spec/policies/claim_policy_spec.rb` → *"allows only staff of the item's facility"*.
3. **Green:** implemented `Claim#approve!` (transaction + row lock, auto-reject siblings), the partial unique
   index migration, `ClaimPolicy#approve?`, the `PATCH /claims/:id/approve` route and controller action.
4. **Refactor / next iteration:** the reject scenario (*"Rejecting every claim returns the item to available"*)
   drove `Item#refresh_status_after_rejection!`, and request specs for direct `PATCH` requests by another
   facility's staff confirmed the 403 path.

## Known limitations

- Staff accounts are created by seeds/console only (no admin UI for managing facilities or staff).
- No photo uploads for items; no email notifications to claimants.
- A claimant whose claim was rejected cannot re-claim the same item (by design: one claim per claimant per item).
- Collected items stay listed (filter status = Collected); there is no archive/delete.
- Item edits are not versioned (no audit log).

## Acknowledgements

- **Libraries:** Ruby on Rails, Devise, Pundit, RSpec, Cucumber, Capybara, FactoryBot, DatabaseCleaner, SimpleCov,
  Propshaft, Puma. Configuration follows each library's generator defaults/documentation.
- **AI assistance:** Claude (Anthropic) was used to scaffold the application code, tests, CI workflow, Render
  configuration and this README from the Phase 1 proposal. All code was reviewed, run and tested by the
  student, who is responsible for its correctness. *(Edit this to describe exactly how you used AI.)*
- No code was reused from other student groups. No shared baseline (solo project).
