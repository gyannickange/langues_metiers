# Insertrix — instructions for Claude

Insertrix is the daily tool of PARADISIA's sales team and management (Abidjan). A mistake is not just a broken screen: a salesperson seeing another salesperson's contacts, a contact deleted or overwritten without a trace, an import that creates duplicates, a reminder sent twice or never, a wrong report shown to management. Every change must be made with that level of care.

## Principles

- **Never create a branch, commit, worktree, push, deploy or change production data without an explicit request, every time.** Production access is read-only unless told otherwise.
- **No change "because it needs doing".** Every changed line must serve the stated need. A neighbouring problem found along the way is reported, then handled separately after approval. It is not added to the current change.
- **Root cause first.** Reproduce and explain a bug with evidence (logs, data, test) before proposing a fix.
- **Plan approved before code.** Present the plan and its risks, then wait for explicit approval.
- **Go through the edge cases before saying "done".** Use the checklist below, and state clearly what was not verified.

## Checklist for every change

1. **Permissions**: every controller calls `authorize`, every list goes through `policy_scope`. Each role only sees and exports what its policy allows. Also check exports, searches, jobs and e-mails, which often bypass the scope.
2. **Data loss**: a deletion or overwrite must be intended, authorized and traceable. If a model is archived rather than deleted, lists, selects, imports, reports and e-mails must exclude archived records.
3. **Duplicates and idempotency**: a re-run import or a retried job must not create the same contacts, activities or tasks twice. A reminder or scheduled e-mail goes out only once per recipient and period. A double click on an action or send button must not duplicate anything.
4. **Callbacks**: an exception raised in an `after_commit` (sending an e-mail, enqueuing a job) propagates to the caller **although the record is already saved**. Never treat it as "nothing was saved", or the user retries and creates a duplicate.
5. **Narrow `rescue`**: rescue only the specific expected error (for example a `RecordNotUnique` from a named index) and re-raise everything else. An import lists its failing rows without swallowing unexpected errors.
6. **Incoming data types**: an Excel cell can arrive as a number (phone `707070707.0`, leading `0` lost), as text, empty or missing; a form parameter always arrives as text. Always convert and normalize before comparing, indexing or slicing a value.
7. **Amounts**: never use floats for money; totals, deposits and balances due must stay exact.
8. **Dates and time zone**: rely on `config.time_zone`. Use `Time.current` / `Date.current`, never `Date.today` or `Time.now`. Check period boundaries (day, week, month, "overdue").
9. **All callers**: a model or service is often called from admin, sales screens, jobs, import and export. Check each one.
10. **Paths that skip validation**: `insert_all`, `update_all`, `update_column` and `save(validate: false)` bypass validations and callbacks. Avoid them in business code; otherwise justify it.
11. **UI**: usable on a 360 px wide phone; every label goes through I18n.

## Language

- Code, identifiers and code comments are written in English. User-facing text lives in I18n files.

## Admin conventions

- Every admin controller inherits `Admin::BaseController` and calls `authorize`; `index` also uses `policy_scope`.
- Roles: `admin`, `direction`, `sales_manager`, `sales`, `service_staff` (on `AdminUser`).
- Catalogue policies (products, templates) inherit `ResourcePolicy`: every signed-in role reads, only admins write and archive.
- Contacts inherit `PortfolioPolicy`: admin all, direction read-all, sales_manager own team + unassigned, sales own records, service_staff nothing. Models declare `self.portfolio_owner_key`.
- Activities and tasks inherit `ContactWorkPolicy`: visible through the contact's portfolio and through their author; only the author's portfolio edits; nothing is deleted.
- Nothing is hard-deleted: contacts and products use `Discardable` (`discarded_at`); users are deactivated (`active`).
- Only admins get `_destroy` on nested attributes: use `nested_attrs(...)`.
- Enum labels live in `activerecord.enums.<model>.<attribute>.<value>`; use `Model.human_enum` / `Model.enum_options`.
- For every select use `shared/combobox`; reuse `shared/select` only when native select behaviour is required.
- Reuse `shared/table_filter` for every list search.
- Every list filters like the Catalogue (`admin/products/index`): the user picks the filters, clicks the single "Rechercher" button (`magnifying-glass` icon, `admin.actions.search`) and the page reloads. No auto-submit on change, no other submit icon or label.
- Colours only via `brand-*` tokens or Tailwind neutrals; no hex in views/JS.
- Sidebar entries live in `Admin::Navigation.items`, never hard-coded in `_sidebar`.
- Every user-facing string goes through I18n with keys in both `fr` and `en`.

## Commit plan and syntax

A request for a "commit plan", "commit syntax" or a plan "with the git commands" means **writing** the commands, **never running them**. The user runs them.

Expected format:

- **Step 0**: `git reset`, to unstage without touching files.
- **One block per commit**, in order, with a short title ("Commit 1: …"). Each block contains:
  - a `git add \` listing every file by its full path, one per line;
  - `git diff --cached --stat` to check;
  - `git commit -m "type(scope): message"`.
- **Final check**: `git status`, `git log --oneline main..HEAD`, `git diff main --stat`.
- Each commit must boot the app and pass its own tests. Say whether this was verified.

## Migrations

- Deployment uses Kamal: `bin/docker-entrypoint` runs `bin/rails db:prepare` when the container starts. **Every deploy therefore runs migrations automatically**, and a failing migration prevents the new container from starting.
- A migration must be re-runnable after a failure. Example: a failed `add_index ... algorithm: :concurrently` leaves an **invalid** index with the same name, which breaks every following deploy. Drop it if it exists before recreating it.
- Once in production, check the data **before** writing a constraint (uniqueness, `NOT NULL`, foreign key), with a separate query. Do not put that check in the migration.
- During a deploy, the **old** container still serves requests against the **new** schema. The schema must stay compatible with both code versions (no column rename or removal in a single step).
- A constraint or data migration on a table already populated in production (contacts, activities, tasks, users) goes in a separate commit, deployed after the data has been checked.
- Running `bin/rails db:migrate` locally rewrites `db/schema.rb` with the dev database's drift. Keep only the lines from the migration in question in `schema.rb`.

## Local environment

- Ruby 3.3.14 (`.ruby-version`) is installed with rbenv, not rvm: `export PATH="$HOME/.rbenv/versions/3.3.14/bin:$PATH"` before `bundle exec`, `bin/rails` or `bin/dev`. The shell loads rvm, which lacks 3.3.14 and falls back to the system ruby (2.6), which does not work.
- Run the app: `bin/dev` (web, Tailwind watch, Solid Queue via `Procfile.dev`).
- Tests (Minitest): `bin/rails test <files>`, `bin/rails test:system` for system tests. If part of the suite already fails on `main`, compare against `main` (`git stash`) before blaming your change.
