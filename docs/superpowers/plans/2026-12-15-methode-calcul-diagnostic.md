# Méthode de calcul du diagnostic (maquettes du 15/12/2026) — Plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Faire passer le diagnostic Insertrix à la méthode des maquettes du 15/12/2026 :

- le DISC décrit, il ne filtre plus ;
- 5 finalistes issus des 3 filières les plus fortes ;
- des compétences notées sur 4 niveaux ;
- 20 affirmations mélangées, dont des affirmations inversées ;
- des niveaux d'adéquation à la place des pourcentages ;
- un classement par affinité, sans pondération fixe : les compétences départagent les égalités et fixent le niveau ;
- des contrôles qualité, l'avis du candidat et la priorité du candidat ;
- une page d'accueil alignée sur cette méthode.

**Architecture :** le pipeline garde ses deux services.

- `Diagnostics::PreScoringService` choisit les finalistes après les étapes intérêts et DISC.
- `Diagnostics::ScoringService` calcule les scores après la validation.

Trois petits modules s'y ajoutent :

- `Diagnostics::FitLevel` : la matrice affinité × compétences, ses seuils et les libellés des niveaux ;
- `Diagnostics::SkillScale` : l'échelle de compétences à 4 niveaux ;
- `Diagnostics::QualityChecks` : réponses identiques partout, questions inversées, durée.

Les résultats restent stockés dans `diagnostics.score_data` (jsonb). Les niveaux, les « autres pistes », la règle de classement et la qualité y sont ajoutés. Il n'y a plus de score combiné (`final_score`) pour les nouveaux diagnostics. Le candidat ne voit jamais un nombre : il voit des niveaux.

**Tech Stack:** Rails 8.0, PostgreSQL (jsonb), ERB + Tailwind 4, Prawn, Minitest.

**Spec :**

- Maquettes Claude Design : <https://claude.ai/artifact/3dckV1nyRRr38nfDPfMYL6> (écrans candidat, rapport PDF, back-office et accueil).
- Rapport `reports/Méthodes de calcul orientation professionnelle.md` (recommandations 1 à 10).
- Notes `research_notes/Méthodes de calcul orientation professionnelle/`.

**Prérequis :** exécuter d'abord `docs/superpowers/plans/2026-12-14-refonte-palette-indigo-terre-cuite.md`. Ce plan utilise ses classes `bg-fit-*`, `text-fit-*`, `font-display` et les constantes PDF `BRAND`, `ACCENT`, `HIGHLIGHT`.

## Fonctionnement cible du diagnostic

| # | Étape | Ce que voit le candidat | Questions | Ce que le système calcule | Ce qui n'est jamais montré pendant le test |
| --- | --- | --- | --- | --- | --- |
| 0 | Profil | Nom, ville, diplôme, situation, et « Ce qui compte le plus pour vous » (facultatif) | 1 choix | `users.priority` : sert à présenter les résultats, n'écarte aucun métier | — |
| 1 | Intérêts | Activités de travail (« Traduire un document officiel… »), échelle de 1 « Je n'aimerais pas du tout » à 5 « J'aimerais beaucoup » | 32 (4 par filière × 8) | Score de 0 à 100 par filière ; on garde les **3 premières** | Le nom de la filière |
| 2 | Personnalité (DISC) | Affirmations sur la façon de travailler, de 1 à 5 | 32 (8 par type, dont 2 inversées) | Score par type ; les 2 premiers types sont **descriptifs**. Ils ne servent qu'à départager deux métiers d'une même filière | Le type DISC |
| — | Choix des finalistes | Rien (calcul interne) | — | **5 finalistes** : 2 métiers de la 1ʳᵉ filière, 2 de la 2ᵉ, 1 de la 3ᵉ. Si une filière manque de métiers, on complète avec le meilleur métier restant des 3 filières | — |
| 3 | Compétences | Situations concrètes, 4 niveaux : Jamais fait / Avec de l'aide / Seul(e) / Avec aisance | 1 par compétence requise par les finalistes (jusqu'à 12) | Score de compétences par métier = moyenne des niveaux (0 à 3) ramenée sur 100 | Le nom de la compétence et le métier |
| 4 | Validation | Affirmations mélangées, de 1 à 5 | 20 (4 par finaliste, dont 1 inversée) | Score d'affinité par métier = moyenne de 1 à 5 ramenée sur 100 | Le métier concerné |
| — | Classement et niveau | Rien (calcul interne) | — | **Pas de pondération.** Les finalistes sont classés par **affinité** ; à affinité égale, les **compétences** départagent (puis le DISC, puis l'intérêt pour la filière). 1ᵉʳ = métier principal, 2ᵉ = complémentaire, 3ᵉ à 5ᵉ = autres pistes. Niveau par matrice : affinité ≥ 60 et compétences ≥ 60 → « Très forte » ; affinité ≥ 60 et compétences < 60 → « Forte, compétences à développer » ; affinité < 60 → « À explorer ». On lance aussi les contrôles qualité | — |
| 5 | Résultats et rapport PDF | Métier principal, métier complémentaire, 3 autres pistes, chacun avec son niveau. Affinité (très forte / forte / à explorer) et compétences (déjà là / à développer) séparées. « Pourquoi ce métier vous correspond », style de travail DISC (« n'a écarté aucun métier »), sa priorité, la question « Le métier principal vous parle-t-il ? », la mention « aide à la réflexion » | 1 avis | `diagnostics.feedback` | Les scores chiffrés (réservés au back-office) |
| — | Back-office | Fiche : table des 5 finalistes avec affinité, compétences et niveau, rappel de la règle, contrôles qualité, avis. Tableau de bord : avis positifs, profils à vérifier, désaccords à étudier (« Pas vraiment » sur un métier « Très forte »), niveaux du métier principal | — | Agrégats sur `score_data` | — |

## Global Constraints

- **Pas de nom pendant le test.** Les étapes 1 à 4 n'affichent jamais un nom de filière, de type DISC, de compétence ou de métier : ni dans le texte, ni dans un titre, ni dans un libellé visible.
- **Pas de nombre pour le candidat.** Il voit des niveaux, jamais un score. Les scores chiffrés restent dans `score_data` et dans le back-office.
- **Règle de classement (décision du 15/12/2026) : pas de pondération fixe.** On abandonne `SKILL_WEIGHT = 0.4` / `AFFIRMATION_WEIGHT = 0.6` et toute autre répartition (50/50 compris).
  - Classement par affinité ; à égalité, compétences, puis DISC, puis intérêt pour la filière, puis `career_id`.
  - Niveau par matrice (non compensatoire) : une compétence forte ne rattrape jamais une affinité faible.
  - Pourquoi : les plateformes de référence classent sur les intérêts (O*NET Interest Profiler, Strong, Kuder) ; YouScience et France Travail présentent les compétences à part, comme « acquises / à développer » ; le modèle PIC de Gati écarte d'abord ce qui n'attire pas. Aucune ne publie de pondération fixe (rapport `reports/Méthodes de calcul orientation professionnelle.md`).
- **Seuils :** `AFFINITY_MIN = 60`, `SKILLS_MIN = 60` (matrice) et `AFFINITY_STRONG_MIN = 75` (pour décrire l'affinité seule : « très forte » ou « forte »). À calibrer pendant le pilote. Ils vivent dans `Diagnostics::FitLevel` uniquement.
- **Plus de contrôle de stabilité** (30/70 – 60/40) : sans poids, il n'a plus d'objet. La qualité du classement se suit par l'avis du candidat.
- **Anciens diagnostics :** ceux calculés avant la mise en production gardent leur `final_score` (40/60). On ne les recalcule pas ; le back-office les affiche comme « ancien calcul ».
- **Le DISC ne retire aucun métier.** Il ne sert qu'à départager deux métiers d'une même filière, puis à décrire un style de travail.
- **Mention obligatoire** sur la page de résultats et dans le PDF : « Ce diagnostic est une aide à la réflexion, pas un test psychologique. »
- **Compatibilité :** les diagnostics commencés avant la mise en production n'ont que `selected_skills`. Pour eux, une compétence cochée vaut le niveau 3 (« Avec aisance »), ce qui redonne l'ancien pourcentage. On ne recalcule pas les diagnostics déjà terminés.
- **Git :** pas de `git commit` sans accord explicite de l'utilisateur (CLAUDE.md). Les étapes « Commit » sont à sauter ; on demande une seule fois à la fin.
- **Hors périmètre :**
  - les textes « débouchés au Bénin » par métier et par priorité (contenu à écrire, pas de champ prévu) ;
  - l'option « emploi rapide » (classer par compétences parmi les métiers d'affinité ≥ 60 quand c'est la priorité du candidat) : à décider après les premiers avis ;
  - le mode sombre ;
  - la portée CLE.

---

### Task 1: Colonnes et modèles

**Files:**
- Create: `db/migrate/20261215090000_add_diagnostic_method_columns.rb`
- Modify: `app/models/user.rb`, `app/models/diagnostic.rb`, `app/models/career.rb`, `app/models/skill.rb`
- Test: `test/models/user_test.rb` (créer s'il n'existe pas), `test/models/diagnostic_test.rb`, `test/models/career_test.rb`, `test/models/skill_test.rb`

**Interfaces:**
- Produces:
  - `User::PRIORITIES` (Hash slug → libellé) et `User#priority_label`.
  - `Diagnostic::FEEDBACK_VALUES = %w[oui pas_vraiment]`.
  - Les colonnes `diagnostics.skill_levels` (Hash slug → Integer 0..3), `diagnostics.feedback` et `diagnostics.feedback_at`.
  - `Career#reverse_affirmation?(index)` → Boolean.
  - `Skill#situation_text` → String.

- [ ] **Step 1: Écrire les tests qui échouent**

```ruby
# test/models/user_test.rb (ajouter dans la classe, ou créer la classe UserTest < ActiveSupport::TestCase)
test "priority accepte une valeur connue et donne son libellé" do
  user = User.new(email: "prio#{SecureRandom.hex(3)}@test.com", password: "password123", priority: "international")
  assert user.valid?
  assert_equal "Travailler à l'international", user.priority_label
end

test "priority refuse une valeur inconnue" do
  user = User.new(email: "prio#{SecureRandom.hex(3)}@test.com", password: "password123", priority: "autre")
  assert_not user.valid?
  assert user.errors[:priority].any?
end
```

```ruby
# test/models/diagnostic_test.rb
test "feedback n'accepte que oui ou pas_vraiment" do
  user = User.create!(email: "fb#{SecureRandom.hex(3)}@test.com", password: "password123")
  diagnostic = Diagnostic.new(user: user, feedback: "peut-etre")
  assert_not diagnostic.valid?
  diagnostic.feedback = "pas_vraiment"
  assert diagnostic.valid?
end

test "skill_levels vaut un hash vide par défaut" do
  user = User.create!(email: "sl#{SecureRandom.hex(3)}@test.com", password: "password123")
  assert_equal({}, Diagnostic.create!(user: user).skill_levels)
end
```

```ruby
# test/models/career_test.rb
test "reverse_affirmation? lit reverse_affirmation_indexes" do
  career = Career.new(affirmations: %w[a b c d], reverse_affirmation_indexes: [ 3 ])
  assert career.reverse_affirmation?(3)
  assert_not career.reverse_affirmation?(0)
end
```

```ruby
# test/models/skill_test.rb
test "situation_text préfère la situation au nom" do
  assert_equal "Présenter un projet devant un groupe.", Skill.new(name: "Communication orale", situation: "Présenter un projet devant un groupe.").situation_text
  assert_equal "Communication orale", Skill.new(name: "Communication orale").situation_text
end
```

- [ ] **Step 2: Lancer les tests et vérifier qu'ils échouent**

Run: `bin/rails test test/models/user_test.rb test/models/diagnostic_test.rb test/models/career_test.rb test/models/skill_test.rb`
Expected: FAIL (`unknown attribute 'priority'`, `unknown attribute 'feedback'`…).

- [ ] **Step 3: Écrire la migration**

```ruby
# db/migrate/20261215090000_add_diagnostic_method_columns.rb
class AddDiagnosticMethodColumns < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :priority, :string
    add_column :diagnostics, :skill_levels, :jsonb, default: {}, null: false
    add_column :diagnostics, :feedback, :string
    add_column :diagnostics, :feedback_at, :datetime
    add_column :careers, :reverse_affirmation_indexes, :jsonb, default: [], null: false
    add_column :skills, :situation, :text
  end
end
```

Run: `bin/rails db:migrate && bin/rails db:test:prepare`

- [ ] **Step 4: Compléter les modèles**

```ruby
# app/models/user.rb, sous les associations
PRIORITIES = {
  "emploi_rapide" => "Trouver un emploi rapidement",
  "passion"       => "Faire un métier qui me passionne",
  "international" => "Travailler à l'international",
  "entreprendre"  => "Créer mon activité"
}.freeze

validates :priority, inclusion: { in: PRIORITIES.keys }, allow_nil: true

def priority_label
  PRIORITIES[priority]
end
```

```ruby
# app/models/diagnostic.rb, sous TEST_PRICE
FEEDBACK_VALUES = %w[oui pas_vraiment].freeze

# sous les enums
validates :feedback, inclusion: { in: FEEDBACK_VALUES }, allow_nil: true
```

```ruby
# app/models/career.rb
def reverse_affirmation?(index)
  Array(reverse_affirmation_indexes).map(&:to_i).include?(index.to_i)
end
```

```ruby
# app/models/skill.rb
# Phrase montrée au candidat à l'étape Compétences, à la place du nom.
def situation_text
  situation.presence || name
end
```

Dans `app/controllers/admin/skills_controller.rb`, ajouter `:situation` aux paramètres permis. Dans `app/views/admin/skills/_form.html.erb`, ajouter un champ `text_area` « Situation montrée au candidat » sur le modèle des champs existants.

Dans `app/controllers/admin/careers_controller.rb`, ajouter `reverse_affirmation_indexes: []` aux paramètres permis. Dans `app/views/admin/careers/_form.html.erb`, sous le champ des affirmations, ajouter un champ texte « Numéros des affirmations inversées (ex. 4) ». Le contrôleur le convertit : `params[:career][:reverse_affirmation_indexes_text].to_s.split(/[ ,;]+/).map { |n| n.to_i - 1 }.select { |i| i >= 0 }`.

- [ ] **Step 5: Lancer les tests**

Run: `bin/rails test test/models`
Expected: PASS.

- [ ] **Step 6: Commit** (sauté)

---

### Task 2: Niveaux d'adéquation et échelle de compétences

**Files:**
- Create: `app/models/diagnostics/fit_level.rb`, `app/models/diagnostics/skill_scale.rb`, `app/views/diagnostics/_fit_badge.html.erb`
- Test: `test/models/diagnostics/fit_level_test.rb`, `test/models/diagnostics/skill_scale_test.rb`

**Interfaces:**
- Produces:
  - `Diagnostics::FitLevel.for(affinity:, skills:)` → `"tres_forte" | "forte" | "a_explorer"` (matrice).
  - `Diagnostics::FitLevel.affinity_level(score)` → même valeurs, pour décrire l'affinité seule.
  - `Diagnostics::FitLevel.skills_ready?(score)` → Boolean et `Diagnostics::FitLevel.skills_label(ready)` → « Déjà là » ou « À développer ».
  - `Diagnostics::FitLevel.label(level)`, `Diagnostics::FitLevel.badge_class(level)` et `Diagnostics::FitLevel::RULE` (la règle en une phrase, pour le back-office).
  - `Diagnostics::SkillScale::LEVELS` (4 libellés), `MAX = 3`, `.valid?(value)` et `.score(levels)` → Float de 0 à 100.
  - Le partiel `diagnostics/fit_badge`, avec les locals `level:` et `prefix: true`.

- [ ] **Step 1: Écrire les tests qui échouent**

```ruby
# test/models/diagnostics/fit_level_test.rb
require "test_helper"

class Diagnostics::FitLevelTest < ActiveSupport::TestCase
  test "matrice : affinité et compétences au moins à 60 donnent « Très forte »" do
    assert_equal "tres_forte", Diagnostics::FitLevel.for(affinity: 60, skills: 60)
    assert_equal "tres_forte", Diagnostics::FitLevel.for(affinity: 70, skills: 75)
  end

  test "matrice : affinité suffisante, compétences à développer, donne « Forte »" do
    assert_equal "forte", Diagnostics::FitLevel.for(affinity: 90, skills: 59.99)
    assert_equal "forte", Diagnostics::FitLevel.for(affinity: 60, skills: 0)
  end

  test "matrice : une affinité faible donne « À explorer », même avec toutes les compétences" do
    assert_equal "a_explorer", Diagnostics::FitLevel.for(affinity: 59.99, skills: 100)
    assert_equal "a_explorer", Diagnostics::FitLevel.for(affinity: nil, skills: nil)
  end

  test "l'affinité seule se décrit avec les seuils 75 et 60" do
    assert_equal "tres_forte", Diagnostics::FitLevel.affinity_level(75)
    assert_equal "forte",      Diagnostics::FitLevel.affinity_level(74.99)
    assert_equal "forte",      Diagnostics::FitLevel.affinity_level(60)
    assert_equal "a_explorer", Diagnostics::FitLevel.affinity_level(59.99)
  end

  test "les compétences sont « déjà là » à partir de 60" do
    assert Diagnostics::FitLevel.skills_ready?(60)
    assert_not Diagnostics::FitLevel.skills_ready?(59.99)
    assert_equal "Déjà là", Diagnostics::FitLevel.skills_label(true)
    assert_equal "À développer", Diagnostics::FitLevel.skills_label(false)
  end

  test "libellés et classes des badges" do
    assert_equal "Très forte", Diagnostics::FitLevel.label("tres_forte")
    assert_equal "À explorer", Diagnostics::FitLevel.label("a_explorer")
    assert_equal "bg-fit-good-bg text-fit-good", Diagnostics::FitLevel.badge_class("forte")
  end
end
```

```ruby
# test/models/diagnostics/skill_scale_test.rb
require "test_helper"

class Diagnostics::SkillScaleTest < ActiveSupport::TestCase
  test "quatre niveaux de 0 à 3" do
    assert_equal [ "Jamais fait", "Avec de l'aide", "Seul(e)", "Avec aisance" ], Diagnostics::SkillScale::LEVELS
    assert Diagnostics::SkillScale.valid?(0)
    assert Diagnostics::SkillScale.valid?(3)
    assert_not Diagnostics::SkillScale.valid?(4)
    assert_not Diagnostics::SkillScale.valid?(nil)
  end

  test "score = moyenne des niveaux ramenée sur 100" do
    assert_in_delta 66.67, Diagnostics::SkillScale.score([ 3, 1 ]), 0.01
    assert_equal 100.0, Diagnostics::SkillScale.score([ 3, 3 ])
    assert_equal 0.0, Diagnostics::SkillScale.score([])
  end
end
```

- [ ] **Step 2: Lancer les tests et vérifier qu'ils échouent**

Run: `bin/rails test test/models/diagnostics/fit_level_test.rb test/models/diagnostics/skill_scale_test.rb`
Expected: FAIL, `uninitialized constant Diagnostics::FitLevel`.

- [ ] **Step 3: Écrire les modules**

```ruby
# app/models/diagnostics/fit_level.rb
module Diagnostics
  module FitLevel
    # Pas de pondération : les métiers sont classés par affinité, et le niveau vient de cette
    # matrice. Une compétence forte ne rattrape pas une affinité faible.
    # Seuils provisoires, à calibrer pendant le pilote. Le candidat ne voit que le niveau.
    AFFINITY_MIN        = 60 # en dessous : « À explorer », quelles que soient les compétences
    SKILLS_MIN          = 60 # en dessous : compétences « à développer »
    AFFINITY_STRONG_MIN = 75 # pour décrire l'affinité seule : « très forte » ou « forte »

    RULE = "Classement par affinité ; à égalité, les compétences départagent. " \
           "Affinité ≥ #{AFFINITY_MIN} et compétences ≥ #{SKILLS_MIN} : « Très forte ». " \
           "Affinité ≥ #{AFFINITY_MIN} et compétences < #{SKILLS_MIN} : « Forte, compétences à développer ». " \
           "Affinité < #{AFFINITY_MIN} : « À explorer ». Seuils à calibrer.".freeze

    LABELS = {
      "tres_forte" => "Très forte",
      "forte"      => "Forte",
      "a_explorer" => "À explorer"
    }.freeze

    BADGE_CLASSES = {
      "tres_forte" => "bg-fit-strong-bg text-fit-strong",
      "forte"      => "bg-fit-good-bg text-fit-good",
      "a_explorer" => "bg-fit-explore-bg text-fit-explore"
    }.freeze

    module_function

    def for(affinity:, skills:)
      return "a_explorer" if affinity.to_f < AFFINITY_MIN

      skills_ready?(skills) ? "tres_forte" : "forte"
    end

    def affinity_level(score)
      value = score.to_f
      return "tres_forte" if value >= AFFINITY_STRONG_MIN
      return "forte" if value >= AFFINITY_MIN

      "a_explorer"
    end

    def skills_ready?(score) = score.to_f >= SKILLS_MIN
    def skills_label(ready) = ready ? "Déjà là" : "À développer"

    def label(level) = LABELS.fetch(level.to_s)
    def badge_class(level) = BADGE_CLASSES.fetch(level.to_s)
  end
end
```

```ruby
# app/models/diagnostics/skill_scale.rb
module Diagnostics
  module SkillScale
    LEVELS = [ "Jamais fait", "Avec de l'aide", "Seul(e)", "Avec aisance" ].freeze
    MAX = LEVELS.size - 1

    module_function

    def valid?(value) = value.is_a?(Integer) && value.between?(0, MAX)

    def score(levels)
      return 0.0 if levels.empty?

      levels.sum.to_f / (levels.size * MAX) * 100
    end
  end
end
```

```erb
<%# app/views/diagnostics/_fit_badge.html.erb %>
<%# locals: (level:, prefix: true) %>
<% if level.present? %>
  <span class="inline-flex items-center rounded-full px-3 py-1 text-xs font-bold <%= Diagnostics::FitLevel.badge_class(level) %>">
    <%= prefix ? "Adéquation #{Diagnostics::FitLevel.label(level).downcase}" : Diagnostics::FitLevel.label(level) %>
  </span>
<% end %>
```

- [ ] **Step 4: Lancer les tests**

Run: `bin/rails test test/models/diagnostics`
Expected: PASS.

- [ ] **Step 5: Commit** (sauté)

---

### Task 3: Choix des 5 finalistes (le DISC ne filtre plus)

**Files:**
- Modify: `app/services/diagnostics/pre_scoring_service.rb` (réécriture)
- Test: `test/services/diagnostics/pre_scoring_service_test.rb` (réécriture complète : les anciens tests décrivent le filtre DISC et le filet de sécurité, qui disparaissent)
- Modify: `test/controllers/admin/diagnostics_controller_test.rb:47` (retirer la clé `"fallback" => false` des données de test)

**Interfaces:**
- Produces: `score_data` contient
  - `"academic_field_scores"` et `"disc_scores"` ;
  - `"dominant_academic_fields"` (3 slugs) et `"dominant_disc_types"` (2 types) ;
  - `"retained_careers"` : de 2 à 5 entrées `{ "career_id", "academic_field_slug", "academic_field_score", "matched_disc_types", "disc_match_count" }`, triées par `academic_field_score` décroissant.
  - La clé `"fallback"` disparaît.

- [ ] **Step 1: Réécrire le test**

```ruby
# test/services/diagnostics/pre_scoring_service_test.rb
require "test_helper"

class Diagnostics::PreScoringServiceTest < ActiveSupport::TestCase
  # Note d'intérêt de 1 à 5 donnée à chaque filière : 100, 75, 50 et 25 une fois ramenées sur 100.
  FIELDS = { "langues" => 5, "geo" => 4, "socio" => 3, "lettres" => 2 }.freeze

  def setup
    FIELDS.keys.each_with_index do |slug, i|
      AcademicField.find_or_create_by!(slug: slug) { |f| f.name = slug.capitalize; f.position = i + 1 }
    end
    @user = User.create!(email: "pre#{SecureRandom.hex(4)}@test.com", password: "password123",
                         first_name: "Pre", last_name: "Test", city: "Cotonou",
                         country: "BJ", diploma: "Licence", employment_status: "Étudiant")
    @assessment = Assessment.create!(title: "Pre #{SecureRandom.hex(4)}", active: false)
    @diagnostic = Diagnostic.create!(user: @user, assessment: @assessment, status: :in_progress)

    position = 0
    FIELDS.each do |slug, value|
      question = @assessment.diagnostic_questions.create!(kind: :interest, text: "Intérêt #{slug}", academic_field_slug: slug, position: position += 1)
      answer!(question, value, slug)
    end
    { "D" => 5, "I" => 4, "S" => 2, "C" => 1 }.each do |type, value|
      question = @assessment.diagnostic_questions.create!(kind: :disc, text: "DISC #{type}", disc_type: type, position: position += 1)
      answer!(question, value, type)
    end

    # Types dominants : D et I.
    @langues = [ career!("langues", [ "C" ]), career!("langues", [ "D" ]), career!("langues", [ "D" ]) ]
    @geo     = 3.times.map { career!("geo", [ "S" ]) }
    @socio   = 2.times.map { career!("socio", [ "I" ]) }
    @lettres = career!("lettres", [ "D" ])
  end

  test "retient les 3 filières les plus fortes" do
    call
    assert_equal %w[langues geo socio], score_data["dominant_academic_fields"]
  end

  test "garde 5 finalistes : 2, 2 puis 1 selon le rang de la filière" do
    call
    assert_equal 5, finalists.size
    assert_equal({ "langues" => 2, "geo" => 2, "socio" => 1 }, finalists.map { |e| e["academic_field_slug"] }.tally)
  end

  test "le DISC ne filtre pas : un métier sans type commun peut être finaliste" do
    call
    geo_ids = @geo.map(&:id)
    assert finalists.any? { |e| geo_ids.include?(e["career_id"]) && e["disc_match_count"].zero? }
  end

  test "le DISC départage les métiers d'une même filière" do
    call
    langues_ids = finalists.select { |e| e["academic_field_slug"] == "langues" }.map { |e| e["career_id"] }
    assert_not_includes langues_ids, @langues.first.id
  end

  test "classe les finalistes par intérêt de la filière" do
    call
    scores = finalists.map { |e| e["academic_field_score"] }
    assert_equal scores.sort.reverse, scores
  end

  test "complète avec le meilleur métier restant quand une filière manque de métiers" do
    @geo.drop(1).each(&:destroy!)
    call
    assert_equal 5, finalists.size
    assert_equal 1, finalists.count { |e| e["academic_field_slug"] == "geo" }
    assert_includes finalists.map { |e| e["career_id"] }, @langues.first.id
  end

  test "n'enregistre plus de clé fallback" do
    call
    assert finalists.none? { |e| e.key?("fallback") }
  end

  test "lève InsufficientCareersError avec moins de 2 métiers dans les 3 filières" do
    Career.where(academic_field_slug: %w[langues geo socio]).where.not(id: @langues.last.id).destroy_all
    assert_raises(Diagnostics::PreScoringService::InsufficientCareersError) { call }
  end

  test "ne change pas le statut du diagnostic" do
    call
    assert @diagnostic.reload.in_progress?
  end

  private

  def call = Diagnostics::PreScoringService.call(@diagnostic)
  def score_data = @diagnostic.reload.score_data
  def finalists = score_data["retained_careers"]

  def answer!(question, value, dimension)
    @diagnostic.diagnostic_answers.create!(diagnostic_question: question, dimension_slug: dimension,
                                           answer_value: value.to_s, points_awarded: value, effective_value: value)
  end

  def career!(slug, disc_types)
    Career.create!(title: "#{slug} #{SecureRandom.hex(4)}", status: :published, academic_field_slug: slug, disc_types: disc_types)
  end
end
```

- [ ] **Step 2: Lancer le test et vérifier qu'il échoue**

Run: `bin/rails test test/services/diagnostics/pre_scoring_service_test.rb`
Expected: FAIL. Seules 2 filières et 2 métiers sont retenus, et la clé `fallback` est présente.

- [ ] **Step 3: Réécrire le service**

```ruby
# app/services/diagnostics/pre_scoring_service.rb
module Diagnostics
  class PreScoringService
    class InsufficientCareersError < StandardError; end

    FIELDS_COUNT     = 3
    DISC_TYPES_COUNT = 2
    FINALISTS_COUNT  = 5
    MIN_FINALISTS    = 2
    # Nombre de finalistes pris dans la 1re, la 2e et la 3e filière.
    QUOTAS = [ 2, 2, 1 ].freeze

    def self.call(diagnostic)
      new(diagnostic).call
    end

    def initialize(diagnostic)
      @diagnostic = diagnostic
    end

    def call
      academic_field_scores = dimension_scores(kind: "interest")
      disc_scores           = dimension_scores(kind: "disc")

      dominant_academic_fields = top_dimensions(academic_field_scores, FIELDS_COUNT)
      dominant_disc_types      = top_dimensions(disc_scores, DISC_TYPES_COUNT)

      pool = Career.diagnostic.published.where(academic_field_slug: dominant_academic_fields).to_a
      raise InsufficientCareersError, "Not enough careers for the dominant academic fields" if pool.size < MIN_FINALISTS

      @diagnostic.update!(
        score_data: {
          "academic_field_scores"    => academic_field_scores,
          "disc_scores"              => disc_scores,
          "dominant_academic_fields" => dominant_academic_fields,
          "dominant_disc_types"      => dominant_disc_types,
          "retained_careers"         => finalists(pool, dominant_academic_fields, dominant_disc_types, academic_field_scores)
        }
      )
    end

    private

    def dimension_scores(kind:)
      grouped = Hash.new { |h, k| h[k] = [] }

      @diagnostic.diagnostic_answers.includes(:diagnostic_question).each do |answer|
        question = answer.diagnostic_question
        next unless question && question.kind == kind

        dimension = kind == "disc" ? question.disc_type : question.academic_field_slug
        next unless dimension

        value = answer.effective_value || Diagnostics::LikertScoring.effective_value(answer.points_awarded, reverse_scored: question.reverse_scored?)
        grouped[dimension] << value
      end

      grouped.transform_values do |values|
        Diagnostics::LikertScoring.normalize(Diagnostics::LikertScoring.average(values)).round(2)
      end
    end

    # Le nom de la dimension sert de clé secondaire : l'ordre reste le même en cas d'égalité.
    def top_dimensions(scores, count)
      scores.sort_by { |dimension, score| [ -score, dimension ] }.first(count).map(&:first)
    end

    def finalists(pool, dominant_fields, dominant_disc_types, academic_field_scores)
      entries = pool.map do |career|
        matched = career.disc_types & dominant_disc_types
        {
          career:               career,
          matched_disc_types:   matched,
          disc_match_count:     matched.size,
          academic_field_score: academic_field_scores[career.academic_field_slug].to_f
        }
      end

      # Dans une filière, le DISC départage ; il ne retire aucun métier.
      by_field = entries.group_by { |entry| entry[:career].academic_field_slug }
      picked = dominant_fields.each_with_index.flat_map do |slug, rank|
        Array(by_field[slug]).sort_by { |entry| ranking_key(entry) }.first(QUOTAS.fetch(rank, 0))
      end
      rest = (entries - picked).sort_by { |entry| ranking_key(entry) }

      (picked + rest).first(FINALISTS_COUNT).sort_by { |entry| ranking_key(entry) }.map do |entry|
        {
          "career_id"            => entry[:career].id,
          "academic_field_slug"  => entry[:career].academic_field_slug,
          "academic_field_score" => entry[:academic_field_score],
          "matched_disc_types"   => entry[:matched_disc_types],
          "disc_match_count"     => entry[:disc_match_count]
        }
      end
    end

    def ranking_key(entry)
      [ -entry[:academic_field_score], -entry[:disc_match_count], entry[:career].id.to_s ]
    end
  end
end
```

- [ ] **Step 4: Lancer les tests**

Run: `bin/rails test test/services/diagnostics/pre_scoring_service_test.rb test/controllers/diagnostics_controller_test.rb`
Expected: le premier fichier passe. Dans le second, seuls les tests qui supposent exactement 2 métiers retenus peuvent échouer : ils sont réécrits en Tasks 4 et 5.

Run: `grep -rn '"fallback"\|fallback' app test --include=*.rb --include=*.erb`
Expected: plus aucune référence au filet de sécurité DISC. Retirer celle de `test/controllers/admin/diagnostics_controller_test.rb:47`.

- [ ] **Step 5: Commit** (sauté)

---

### Task 4: Étape Compétences sur 4 niveaux

**Files:**
- Modify: `app/controllers/diagnostics_controller.rb` (`submit_skills`, lignes 135-144 ; `resolve_in_progress_step`, ligne 271)
- Modify: `app/views/diagnostics/skills.html.erb` (réécriture)
- Test: `test/controllers/diagnostics_controller_test.rb`
  - Remplacer les tests des lignes 371-410 (« GET skills lists only the union… », « POST submit_skills persists sanitized selected_skills… », « POST submit_skills is idempotent… »).
  - Adapter le test de la ligne 203 (« GET show resumes at validation once skills have been selected… ») : il doit utiliser `skill_levels: { "langues_etrangeres" => 2 }`.

**Interfaces:**
- Consumes: `Diagnostics::SkillScale` (Task 2), `Skill#situation_text` et `diagnostics.skill_levels` (Task 1).
- Produces: `diagnostic.skill_levels`, de la forme `{ "slug" => 0..3 }` pour chaque compétence requise par au moins un finaliste.

- [ ] **Step 1: Écrire les tests qui échouent** (dans `DiagnosticsControllerTest`)

```ruby
  test "GET skills montre des situations, jamais le nom de la compétence ni du métier" do
    sign_in @user
    skill = situation_skill
    c1 = Career.create!(title: "Traducteur #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [ skill.slug ])
    c2 = Career.create!(title: "Guide #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [ skill.slug ])
    get skills_diagnostic_path(diagnostic_with_finalists(c1, c2))
    assert_response :success
    assert_select "legend", text: /Échanger par écrit avec un partenaire/
    assert_select "input[type='radio'][name='skill_levels[#{skill.slug}]']", count: 4
    assert_no_match(/Langues étrangères|#{Regexp.escape(c1.title)}|#{Regexp.escape(c2.title)}/, response.body)
  end

  test "POST submit_skills enregistre un niveau de 0 à 3 par compétence requise" do
    sign_in @user
    skill = situation_skill
    c1 = Career.create!(title: "T #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [ skill.slug ])
    c2 = Career.create!(title: "G #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [])
    d = diagnostic_with_finalists(c1, c2)
    post submit_skills_diagnostic_path(d), params: { skill_levels: { skill.slug => "2", "intrus" => "3" } }
    assert_redirected_to validation_diagnostic_path(d)
    assert_equal({ skill.slug => 2 }, d.reload.skill_levels)
  end

  test "POST submit_skills refuse une situation sans réponse ou hors échelle" do
    sign_in @user
    skill = situation_skill
    c1 = Career.create!(title: "T #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [ skill.slug ])
    c2 = Career.create!(title: "G #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", required_skills: [])
    d = diagnostic_with_finalists(c1, c2)
    post submit_skills_diagnostic_path(d), params: { skill_levels: { skill.slug => "4" } }
    assert_redirected_to skills_diagnostic_path(d)
    assert_equal({}, d.reload.skill_levels)
  end

  private

  def situation_skill
    skill = Skill.find_or_create_by!(slug: "langues_etrangeres") { |s| s.name = "Langues étrangères"; s.position = 1 }
    skill.update!(situation: "Échanger par écrit avec un partenaire dans une autre langue.")
    skill
  end

  def diagnostic_with_finalists(*careers)
    Diagnostic.create!(
      user: @user, status: :in_progress, assessment: @assessment,
      score_data: {
        "retained_careers" => careers.map do |c|
          { "career_id" => c.id, "academic_field_slug" => c.academic_field_slug, "academic_field_score" => 75.0,
            "matched_disc_types" => [], "disc_match_count" => 0 }
        end
      }
    )
  end
```

Si la classe a déjà une section `private`, y placer les deux méthodes d'aide au lieu d'en ouvrir une seconde. Ces aides servent aussi en Tasks 5 et 8.

- [ ] **Step 2: Lancer les tests et vérifier qu'ils échouent**

Run: `bin/rails test test/controllers/diagnostics_controller_test.rb -n "/skill/i"`
Expected: FAIL. La vue affiche des cases à cocher et `skill_levels` reste vide.

- [ ] **Step 3: Contrôleur**

Remplacer `submit_skills` par :

```ruby
  def submit_skills
    careers = retained_career_records
    return redirect_to disc_diagnostic_path(@diagnostic), alert: "Veuillez compléter les étapes précédentes." if careers.size < 2

    allowed   = careers.flat_map(&:required_skills).uniq
    submitted = params.fetch(:skill_levels, {}).to_unsafe_h
    levels    = allowed.to_h { |slug| [ slug, Integer(submitted[slug].to_s, exception: false) ] }
    unless levels.values.all? { |value| Diagnostics::SkillScale.valid?(value) }
      return redirect_to skills_diagnostic_path(@diagnostic), alert: "Veuillez répondre à toutes les situations."
    end

    @diagnostic.update!(skill_levels: levels)
    redirect_to validation_diagnostic_path(@diagnostic)
  end
```

Dans `resolve_in_progress_step`, remplacer la ligne 271 par :

```ruby
    return validation_diagnostic_path(diagnostic) if diagnostic.skill_levels.present? || diagnostic.selected_skills.present?
```

Mettre à jour le commentaire au-dessus (lignes 265-268) : les niveaux de compétences vivent maintenant dans `diagnostic.skill_levels`, et les anciens diagnostics gardent `selected_skills`.

- [ ] **Step 4: Vue**

```erb
<%# app/views/diagnostics/skills.html.erb %>
<div class="max-w-2xl mx-auto px-4 py-8">
  <div class="mb-8">
    <p class="text-xs font-bold uppercase text-[var(--color-primary)] mb-2">Étape 3 sur 4</p>
    <h1 class="text-2xl font-bold text-slate-800">Ce que vous savez faire</h1>
    <p class="text-slate-500 mt-1">Pour chaque situation, indiquez jusqu'où vous savez déjà le faire. Il n'y a pas de bonne réponse.</p>
  </div>

  <%= form_with url: submit_skills_diagnostic_path(@diagnostic), method: :post, data: { turbo: false } do |f| %>
    <div class="space-y-6">
      <% if @skills.any? %>
        <% @skills.each_with_index do |skill, position| %>
          <fieldset class="bg-white rounded-xl border-2 border-slate-200 p-4">
            <legend class="px-1 font-semibold text-slate-800"><%= position + 1 %>. <%= skill.situation_text %></legend>
            <div class="mt-3 grid grid-cols-2 gap-2">
              <% Diagnostics::SkillScale::LEVELS.each_with_index do |label, value| %>
                <label class="diagnostic-choice flex items-center gap-2 min-h-11 px-3 rounded-lg border-2 border-slate-200 cursor-pointer has-[:checked]:border-[var(--color-primary)] has-[:checked]:bg-primary-50 transition-colors">
                  <input type="radio" required name="skill_levels[<%= skill.slug %>]" value="<%= value %>"
                         <%= "checked" if @diagnostic.skill_levels[skill.slug] == value %>
                         class="h-4 w-4 shrink-0 accent-[var(--color-primary)] focus-visible:ring-2 focus-visible:ring-secondary-700 focus-visible:ring-offset-2">
                  <span class="text-sm font-semibold text-slate-700"><%= label %></span>
                </label>
              <% end %>
            </div>
          </fieldset>
        <% end %>
      <% else %>
        <p class="text-sm text-slate-500 bg-slate-50 border border-slate-200 rounded-xl px-4 py-3">Aucune situation à évaluer à cette étape. Vous pouvez continuer directement.</p>
      <% end %>
    </div>

    <div class="mt-8">
      <%= f.submit "Continuer →",
            class: "diagnostic-action w-full min-h-12 py-4 bg-[var(--color-primary)] text-primary-foreground font-bold rounded-xl hover:bg-primary-600 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-secondary-700 focus-visible:ring-offset-2 transition-colors cursor-pointer" %>
    </div>
  <% end %>
</div>
```

- [ ] **Step 5: Lancer les tests**

Run: `bin/rails test test/controllers/diagnostics_controller_test.rb`
Expected: les tests des compétences passent. Seuls les tests de la validation (Task 5) peuvent encore échouer.

- [ ] **Step 6: Commit** (sauté)

---

### Task 5: Étape Validation, affirmations mélangées et inversées

**Files:**
- Create: `app/services/diagnostics/affirmation_deck.rb`
- Modify: `app/controllers/diagnostics_controller.rb` (`validation`, lignes 79-82 ; `submit_validation`, ligne 175)
- Modify: `app/views/diagnostics/validation.html.erb` (réécriture)
- Test: `test/services/diagnostics/affirmation_deck_test.rb`, `test/controllers/diagnostics_controller_test.rb` (remplacer le test de la ligne 69, « GET validation renders a Likert question per affirmation for each retained career »)

**Interfaces:**
- Consumes: `Career#reverse_affirmation?` (Task 1), `diagnostic_with_finalists` (Task 4).
- Produces:
  - `Diagnostics::AffirmationDeck.new(diagnostic, careers).items` → tableau de `Item(career_id:, index:, text:)`, toujours dans le même ordre pour un même diagnostic.
  - Les réponses aux affirmations inversées sont enregistrées avec `effective_value = 6 - note`.

- [ ] **Step 1: Écrire les tests qui échouent**

```ruby
# test/services/diagnostics/affirmation_deck_test.rb
require "test_helper"

class Diagnostics::AffirmationDeckTest < ActiveSupport::TestCase
  def setup
    user = User.create!(email: "deck#{SecureRandom.hex(3)}@test.com", password: "password123")
    @diagnostic = Diagnostic.create!(user: user)
    @c1 = Career.create!(title: "A #{SecureRandom.hex(3)}", status: :published, affirmations: %w[a1 a2 a3 a4])
    @c2 = Career.create!(title: "B #{SecureRandom.hex(3)}", status: :published, affirmations: %w[b1 b2 b3 b4])
  end

  test "contient toutes les affirmations des finalistes" do
    items = Diagnostics::AffirmationDeck.new(@diagnostic, [ @c1, @c2 ]).items
    assert_equal %w[a1 a2 a3 a4 b1 b2 b3 b4], items.map(&:text).sort
  end

  test "garde le même ordre pour un même diagnostic" do
    first  = Diagnostics::AffirmationDeck.new(@diagnostic, [ @c1, @c2 ]).items.map(&:text)
    second = Diagnostics::AffirmationDeck.new(@diagnostic, [ @c1, @c2 ]).items.map(&:text)
    assert_equal first, second
  end

  test "ne regroupe pas les affirmations par métier" do
    texts = Diagnostics::AffirmationDeck.new(@diagnostic, [ @c1, @c2 ]).items.map(&:text)
    assert_not_equal %w[a1 a2 a3 a4 b1 b2 b3 b4], texts
  end
end
```

Le troisième test dépend du tirage. Si l'ordre mélangé tombe par hasard sur l'ordre d'origine pour ce diagnostic, créer le diagnostic avec un autre `id` (`Diagnostic.create!(id: SecureRandom.uuid, …)`) plutôt que d'affaiblir le test.

```ruby
# test/controllers/diagnostics_controller_test.rb
  test "GET validation montre les affirmations mélangées sans nom de métier" do
    sign_in @user
    c1 = Career.create!(title: "Traducteur #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", affirmations: %w[A1 A2])
    c2 = Career.create!(title: "Guide #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", affirmations: %w[B1 B2])
    get validation_diagnostic_path(diagnostic_with_finalists(c1, c2))
    assert_response :success
    assert_select "h1", text: "Ces affirmations vous ressemblent-elles ?"
    assert_select "fieldset", count: 4
    assert_no_match(/#{Regexp.escape(c1.title)}|#{Regexp.escape(c2.title)}/, response.body)
  end

  test "POST submit_validation inverse la note d'une affirmation inversée" do
    sign_in @user
    c1 = Career.create!(title: "T #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", affirmations: %w[A1 A2], reverse_affirmation_indexes: [ 1 ])
    c2 = Career.create!(title: "G #{SecureRandom.hex(3)}", status: :published, academic_field_slug: "langues", affirmations: %w[B1])
    d = diagnostic_with_finalists(c1, c2)
    post submit_validation_diagnostic_path(d), params: { affirmations: { c1.id => { "0" => "5", "1" => "2" }, c2.id => { "0" => "3" } } }
    assert_equal 5, d.diagnostic_answers.find_by(career: c1, affirmation_index: 0).effective_value
    assert_equal 4, d.diagnostic_answers.find_by(career: c1, affirmation_index: 1).effective_value
  end
```

- [ ] **Step 2: Lancer les tests et vérifier qu'ils échouent**

Run: `bin/rails test test/services/diagnostics/affirmation_deck_test.rb test/controllers/diagnostics_controller_test.rb -n "/validation|Deck/"`
Expected: FAIL (`uninitialized constant Diagnostics::AffirmationDeck` ; la vue affiche le titre des métiers ; `effective_value` vaut 2).

- [ ] **Step 3: Écrire `AffirmationDeck`**

```ruby
# app/services/diagnostics/affirmation_deck.rb
module Diagnostics
  # Les affirmations des finalistes, mélangées pour que le candidat ne devine pas le métier visé.
  # L'ordre dépend de l'id du diagnostic : il reste le même si la page est rechargée.
  class AffirmationDeck
    Item = Data.define(:career_id, :index, :text)

    def initialize(diagnostic, careers)
      @diagnostic = diagnostic
      @careers = careers
    end

    def items
      all = @careers.flat_map do |career|
        career.affirmations.each_with_index.map { |text, index| Item.new(career_id: career.id, index: index, text: text) }
      end
      all.shuffle(random: Random.new(seed))
    end

    private

    def seed
      @diagnostic.id.to_s.delete("-").to_i(16)
    end
  end
end
```

- [ ] **Step 4: Contrôleur**

```ruby
  def validation
    @top_careers = retained_career_records
    return redirect_to skills_diagnostic_path(@diagnostic), alert: "Veuillez compléter les étapes précédentes." if @top_careers.size < 2

    @affirmation_items = Diagnostics::AffirmationDeck.new(@diagnostic, @top_careers).items
  end
```

Dans `submit_validation`, ligne 175, remplacer `reverse_scored: false` par `reverse_scored: career.reverse_affirmation?(index)`.

- [ ] **Step 5: Vue**

```erb
<%# app/views/diagnostics/validation.html.erb %>
<div class="max-w-2xl mx-auto px-4 py-8">
  <div class="mb-8">
    <p class="text-xs font-bold uppercase text-[var(--color-primary)] mb-2">Étape 4 sur 4</p>
    <h1 class="text-2xl font-bold text-slate-800">Ces affirmations vous ressemblent-elles ?</h1>
    <p class="text-slate-500 mt-1">Évaluez chaque affirmation de 1 (pas du tout moi) à 5 (tout à fait moi).</p>
  </div>

  <%= form_with url: submit_validation_diagnostic_path(@diagnostic), method: :post, data: { turbo: false } do |f| %>
    <div class="space-y-4">
      <% @affirmation_items.each_with_index do |item, position| %>
        <%= render "likert_question",
              name: "affirmations[#{item.career_id}][#{item.index}]",
              text: item.text,
              index: position,
              current_value: nil %>
      <% end %>
    </div>

    <div class="mt-8">
      <%= f.submit "Voir mon résultat",
            class: "diagnostic-action w-full min-h-12 py-4 bg-[var(--color-primary)] text-primary-foreground font-bold rounded-xl hover:bg-primary-600 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-secondary-700 focus-visible:ring-offset-2 transition-colors cursor-pointer" %>
    </div>
  <% end %>
</div>
```

`index: position` numérote les affirmations de 1 à 20 sur toute la page. L'ancien `index` par métier repartait à 1 pour chaque métier et créait des doublons.

- [ ] **Step 6: Lancer les tests**

Run: `bin/rails test test/controllers/diagnostics_controller_test.rb test/services/diagnostics/affirmation_deck_test.rb`
Expected: PASS.

- [ ] **Step 7: Commit** (sauté)

---

### Task 6: Contrôles qualité

**Files:**
- Create: `app/services/diagnostics/quality_checks.rb`
- Test: `test/services/diagnostics/quality_checks_test.rb`

**Interfaces:**
- Produces: `Diagnostics::QualityChecks.call(diagnostic, finished_at: Time.current)` → Hash :
  - `"straight_lining_steps"` : liste parmi `interest`, `disc`, `validation` ;
  - `"reverse_items_consistent"` (Integer) et `"reverse_items_total"` (Integer) ;
  - `"duration_minutes"` (Integer) ;
  - `"needs_review"` (Boolean).

- [ ] **Step 1: Écrire le test qui échoue**

```ruby
# test/services/diagnostics/quality_checks_test.rb
require "test_helper"

class Diagnostics::QualityChecksTest < ActiveSupport::TestCase
  def setup
    user = User.create!(email: "qc#{SecureRandom.hex(3)}@test.com", password: "password123")
    @assessment = Assessment.create!(title: "QC #{SecureRandom.hex(3)}", active: false)
    @diagnostic = Diagnostic.create!(user: user, assessment: @assessment, status: :in_progress)
    @diagnostic.update_column(:created_at, 30.minutes.ago)
    @position = 0
  end

  test "repère une étape où toutes les réponses sont identiques" do
    4.times { |i| answer!(kind: :interest, raw: 3, academic_field_slug: "langues") }
    assert_equal [ "interest" ], checks["straight_lining_steps"]
    assert checks["needs_review"]
  end

  test "compte les questions inversées cohérentes avec les questions directes du même type" do
    3.times { answer!(kind: :disc, raw: 5, disc_type: "D") }
    answer!(kind: :disc, raw: 1, disc_type: "D", reverse: true) # vaut 5 une fois inversée : cohérent
    3.times { answer!(kind: :disc, raw: 4, disc_type: "I") }
    answer!(kind: :disc, raw: 5, disc_type: "I", reverse: true) # vaut 1 une fois inversée : incohérent
    assert_equal 1, checks["reverse_items_consistent"]
    assert_equal 2, checks["reverse_items_total"]
  end

  test "signale une passation de moins de 8 minutes" do
    @diagnostic.update_column(:created_at, 5.minutes.ago)
    assert_equal 5, checks["duration_minutes"]
    assert checks["needs_review"]
  end

  test "un profil sans anomalie n'est pas à vérifier" do
    [ 1, 3, 5, 4 ].each { |raw| answer!(kind: :interest, raw: raw, academic_field_slug: "langues") }
    assert_equal [], checks["straight_lining_steps"]
    assert_equal false, checks["needs_review"]
  end

  private

  def checks = Diagnostics::QualityChecks.call(@diagnostic.reload, finished_at: Time.current)

  def answer!(kind:, raw:, reverse: false, **attrs)
    question = @assessment.diagnostic_questions.create!(kind: kind, text: "Q#{@position += 1}", position: @position, reverse_scored: reverse, **attrs)
    @diagnostic.diagnostic_answers.create!(diagnostic_question: question, answer_value: raw.to_s, points_awarded: raw,
                                           effective_value: Diagnostics::LikertScoring.effective_value(raw, reverse_scored: reverse))
  end
end
```

- [ ] **Step 2: Lancer le test et vérifier qu'il échoue**

Run: `bin/rails test test/services/diagnostics/quality_checks_test.rb`
Expected: FAIL, `uninitialized constant Diagnostics::QualityChecks`.

- [ ] **Step 3: Écrire le service**

```ruby
# app/services/diagnostics/quality_checks.rb
module Diagnostics
  # Signale les passations à vérifier : même réponse partout, questions inversées
  # contredites, durée trop courte. N'écarte aucun résultat : sert au back-office.
  class QualityChecks
    MIN_DURATION_MINUTES      = 8
    MIN_CONSISTENT_RATIO      = 0.75
    MAX_REVERSE_GAP           = 2
    STRAIGHT_LINING_MIN_ITEMS = 4

    def self.call(diagnostic, finished_at: Time.current)
      new(diagnostic, finished_at).call
    end

    def initialize(diagnostic, finished_at)
      @diagnostic  = diagnostic
      @finished_at = finished_at
      @answers     = diagnostic.diagnostic_answers.includes(:diagnostic_question).to_a
    end

    def call
      straight          = straight_lining_steps
      consistent, total = reverse_consistency
      duration          = ((@finished_at - @diagnostic.created_at) / 60.0).round

      {
        "straight_lining_steps"    => straight,
        "reverse_items_consistent" => consistent,
        "reverse_items_total"      => total,
        "duration_minutes"         => duration,
        "needs_review"             => straight.any? ||
                                      (total.positive? && consistent < total * MIN_CONSISTENT_RATIO) ||
                                      duration < MIN_DURATION_MINUTES
      }
    end

    private

    def straight_lining_steps
      {
        "interest"   => raw_values { |a| a.diagnostic_question&.kind == "interest" },
        "disc"       => raw_values { |a| a.diagnostic_question&.kind == "disc" },
        "validation" => raw_values { |a| a.career_id.present? }
      }.select { |_, values| values.size >= STRAIGHT_LINING_MIN_ITEMS && values.uniq.size == 1 }.keys
    end

    def raw_values(&block)
      @answers.select(&block).map(&:points_awarded)
    end

    # Une question inversée est cohérente si sa valeur (déjà inversée) reste à 2 points
    # au plus de la moyenne des questions directes du même type DISC.
    def reverse_consistency
      disc = @answers.select { |a| a.diagnostic_question&.kind == "disc" }
      checks = disc.group_by { |a| a.diagnostic_question.disc_type }.values.flat_map do |list|
        reversed, direct = list.partition { |a| a.diagnostic_question.reverse_scored? }
        next [] if direct.empty?

        mean = direct.sum { |a| effective(a) }.to_f / direct.size
        reversed.map { |a| (effective(a) - mean).abs <= MAX_REVERSE_GAP }
      end
      [ checks.count(true), checks.size ]
    end

    def effective(answer)
      answer.effective_value ||
        Diagnostics::LikertScoring.effective_value(answer.points_awarded, reverse_scored: answer.diagnostic_question.reverse_scored?)
    end
  end
end
```

- [ ] **Step 4: Lancer le test**

Run: `bin/rails test test/services/diagnostics/quality_checks_test.rb`
Expected: PASS, 4 tests.

- [ ] **Step 5: Commit** (sauté)

---

### Task 7: Classement par affinité, niveaux et autres pistes

**Files:**
- Modify: `app/services/diagnostics/scoring_service.rb` (réécriture)
- Modify: `app/services/diagnostics/results_presenter.rb:103` et `app/services/diagnostics/answer_attribution_presenter.rb:124` (reconnaître les diagnostics sans `final_score`)
- Test: `test/services/diagnostics/scoring_service_test.rb`. Les tests existants passent par `selected_skills`, l'ancien format, et restent : sauf celui de la pondération 40/60, supprimé à l'étape 1. On ajoute les tests ci-dessous.

**Interfaces:**
- Consumes: `Diagnostics::FitLevel`, `Diagnostics::SkillScale` (Task 2), `Diagnostics::QualityChecks` (Task 6), `diagnostic.skill_levels` (Task 4).
- Produces: chaque entrée de `score_data["retained_careers"]`, triée du premier au dernier, reçoit :
  - `"skill_score"`, `"affirmation_score"` (l'affinité) ;
  - `"affirmation_level"` (`FitLevel.affinity_level`), `"skills_ready"` (Boolean), `"fit_level"` (`FitLevel.for`) ;
  - `"skill_levels_snapshot"` et `"selected_matching_skills"`.

  Plus de `"final_score"` ni de `"skill_level"`. S'y ajoutent dans `score_data` :
  - `"other_tracks"` : les ids des finalistes classés 3ᵉ à 5ᵉ ;
  - `"ranking_rule"` : `"affinite_puis_competences"` ;
  - `"quality"`.

  Plus de `"weights"` ni de `"stability"`.

Rappel du jeu de test existant (`setup`) : `@c1` a 1 compétence requise sur 2 déclarée (compétences 50) et deux affirmations notées 5 (affinité 100). `@c2` n'a aucune compétence requise (compétences 0) et deux affirmations notées 3 (affinité 50).

- [ ] **Step 1: Écrire les tests qui échouent** (dans `Diagnostics::ScoringServiceTest`)

Supprimer le test « final_score weights skill_score at 40% and affirmation_score at 60% ». Renommer :

- « sets primary and complementary careers by final_score » en « sets primary and complementary careers by affirmation_score » ;
- dans les trois tests « breaks … tie … », remplacer `final_score/affirmation_score` (ou `final_score, affirmation_score`) par `affirmation_score/skill_score` dans le nom. Leur contenu ne change pas : affinité et compétences y sont à 0 partout.

Ajouter :

```ruby
  test "calcule le score de compétences à partir des niveaux déclarés" do
    @diagnostic.update!(skill_levels: { "langues_etrangeres" => 3, "numerique" => 1 })
    Diagnostics::ScoringService.call(@diagnostic)
    assert_in_delta 66.67, entry_for(@c1)["skill_score"], 0.01 # (3 + 1) / (2 × 3) × 100
  end

  test "classe par affinité, même quand un autre métier a plus de compétences" do
    # c1 : compétences 100 (selected_skills aussi, pour que l'ancien service le voie)
    @diagnostic.update!(skill_levels: { "langues_etrangeres" => 3, "numerique" => 3 }, selected_skills: %w[langues_etrangeres numerique])
    @diagnostic.diagnostic_answers.where(career: @c1).update_all(points_awarded: 2, effective_value: 2) # c1 : affinité 25
    @diagnostic.diagnostic_answers.where(career: @c2).update_all(points_awarded: 4, effective_value: 4) # c2 : affinité 75
    Diagnostics::ScoringService.call(@diagnostic)
    @diagnostic.reload
    assert_equal @c2, @diagnostic.primary_career # avec l'ancien 40/60, c1 aurait gagné : 55 contre 45
    assert_equal @c1, @diagnostic.complementary_career
  end

  test "à affinité égale, les compétences départagent" do
    @diagnostic.diagnostic_answers.where(career: @c2).update_all(points_awarded: 5, effective_value: 5) # c2 : affinité 100, comme c1
    Diagnostics::ScoringService.call(@diagnostic)
    assert_equal @c1, @diagnostic.reload.primary_career # compétences 50 contre 0
  end

  test "donne le niveau de la matrice affinité × compétences" do
    Diagnostics::ScoringService.call(@diagnostic)
    assert_equal "forte",      entry_for(@c1)["fit_level"]         # affinité 100, compétences 50 < 60
    assert_equal false,        entry_for(@c1)["skills_ready"]
    assert_equal "tres_forte", entry_for(@c1)["affirmation_level"]
    assert_equal "a_explorer", entry_for(@c2)["fit_level"]         # affinité 50 < 60

    @diagnostic.update!(skill_levels: { "langues_etrangeres" => 3, "numerique" => 2 }) # compétences 83
    Diagnostics::ScoringService.call(@diagnostic)
    assert_equal "tres_forte", entry_for(@c1)["fit_level"]
  end

  test "n'enregistre ni score combiné, ni pondération, ni stabilité" do
    Diagnostics::ScoringService.call(@diagnostic)
    data = @diagnostic.reload.score_data
    assert_not entry_for(@c1).key?("final_score")
    assert_not data.key?("weights")
    assert_not data.key?("stability")
    assert_equal "affinite_puis_competences", data["ranking_rule"]
  end

  test "range les finalistes classés après les deux premiers dans other_tracks" do
    c3 = Career.create!(title: "Métier 3 #{SecureRandom.hex(4)}", status: :published, academic_field_slug: "langues", required_skills: [], affirmations: %w[e])
    @diagnostic.score_data["retained_careers"] << { "career_id" => c3.id, "academic_field_slug" => "langues", "academic_field_score" => 90.0, "matched_disc_types" => [], "disc_match_count" => 0 }
    @diagnostic.save!
    @diagnostic.diagnostic_answers.create!(career: c3, affirmation_index: 0, affirmation_text: "e", answer_value: "1", points_awarded: 1, effective_value: 1)
    Diagnostics::ScoringService.call(@diagnostic)
    assert_equal [ c3.id ], @diagnostic.reload.score_data["other_tracks"]
  end

  test "enregistre les contrôles qualité" do
    Diagnostics::ScoringService.call(@diagnostic)
    assert @diagnostic.reload.score_data["quality"].key?("needs_review")
  end

  private

  def entry_for(career)
    @diagnostic.reload.score_data["retained_careers"].find { |e| e["career_id"] == career.id }
  end
```

Si la classe a déjà une section `private`, y placer `entry_for` au lieu d'en ouvrir une seconde.

- [ ] **Step 2: Lancer les tests et vérifier qu'ils échouent**

Run: `bin/rails test test/services/diagnostics/scoring_service_test.rb`
Expected: les anciens tests passent. Les nouveaux échouent, sauf « à affinité égale, les compétences départagent » : il passe déjà et protège le départage pendant la réécriture.

- [ ] **Step 3: Réécrire le service**

```ruby
# app/services/diagnostics/scoring_service.rb
module Diagnostics
  class ScoringService
    class InsufficientCareersError < StandardError; end

    # Pas de pondération fixe (décision du 15/12/2026) : les finalistes sont classés par affinité,
    # les compétences départagent les égalités, et le niveau vient de Diagnostics::FitLevel.
    # Voir docs/superpowers/plans/2026-12-15-methode-calcul-diagnostic.md.
    RANKING_RULE = "affinite_puis_competences".freeze

    def self.call(diagnostic)
      new(diagnostic).call
    end

    def initialize(diagnostic)
      @diagnostic = diagnostic
    end

    def call
      score_data = @diagnostic.score_data.is_a?(Hash) ? @diagnostic.score_data : {}
      retained   = Array(score_data["retained_careers"]).select { |entry| entry.is_a?(Hash) && entry["career_id"].present? }
      raise InsufficientCareersError, "At least two retained careers are required to complete a diagnostic" if retained.size < 2

      careers_by_id = Career.where(id: retained.map { |e| e["career_id"] }).index_by { |c| c.id.to_s }
      scored = retained.filter_map { |entry| score_entry(entry, careers_by_id) }
      raise InsufficientCareersError, "At least two scorable careers are required to complete a diagnostic" if scored.size < 2

      ranked      = scored.sort_by { |entry| ranking_key(entry) }
      finished_at = Time.current

      @diagnostic.update!(
        primary_career:       careers_by_id[ranked[0]["career_id"].to_s],
        complementary_career: careers_by_id[ranked[1]["career_id"].to_s],
        status:               :pending_payment,
        completed_at:         finished_at,
        score_data:           score_data.except("weights", "stability").merge(
          "retained_careers" => ranked,
          "other_tracks"     => ranked.drop(2).map { |entry| entry["career_id"] },
          "ranking_rule"     => RANKING_RULE,
          "quality"          => Diagnostics::QualityChecks.call(@diagnostic, finished_at: finished_at)
        )
      )
    end

    private

    def score_entry(entry, careers_by_id)
      career = careers_by_id[entry["career_id"].to_s]
      return nil unless career

      required          = Array(career.required_skills)
      skill_score       = required.empty? ? 0.0 : Diagnostics::SkillScale.score(required.map { |slug| skill_levels[slug].to_i })
      affirmation_score = affirmation_score_for(career)

      entry.except("final_score", "skill_level").merge(
        "required_skills_snapshot" => required,
        "skill_levels_snapshot"    => skill_levels.slice(*required),
        "selected_matching_skills" => required.select { |slug| skill_levels[slug].to_i.positive? },
        "missing_required_skills"  => required.empty?,
        "skill_score"              => skill_score.round(2),
        "affirmation_score"        => affirmation_score.round(2),
        "affirmation_level"        => Diagnostics::FitLevel.affinity_level(affirmation_score),
        "skills_ready"             => Diagnostics::FitLevel.skills_ready?(skill_score),
        "fit_level"                => Diagnostics::FitLevel.for(affinity: affirmation_score, skills: skill_score)
      )
    end

    # Niveaux de 0 à 3 par compétence. Un diagnostic commencé avant la mise en production
    # n'a que selected_skills : une compétence cochée vaut 3, ce qui redonne l'ancien pourcentage.
    def skill_levels
      @skill_levels ||=
        if @diagnostic.skill_levels.present?
          @diagnostic.skill_levels.transform_values(&:to_i)
        else
          Array(@diagnostic.selected_skills).index_with { Diagnostics::SkillScale::MAX }
        end
    end

    def affirmation_score_for(career)
      values = @diagnostic.diagnostic_answers.where(career_id: career.id).pluck(:effective_value).compact
      # Sans affirmation, la moyenne vaudrait 0 et normalize(0) donnerait -25 : on renvoie 0.
      return 0.0 if values.empty?

      Diagnostics::LikertScoring.normalize(Diagnostics::LikertScoring.average(values))
    end

    # Affinité d'abord ; puis compétences ; puis DISC, intérêt pour la filière et id, pour un ordre stable.
    def ranking_key(entry)
      [
        -entry["affirmation_score"],
        -entry["skill_score"],
        -entry["disc_match_count"].to_i,
        -entry["academic_field_score"].to_f,
        entry["career_id"].to_s
      ]
    end
  end
end
```

- [ ] **Step 4: Reconnaître les diagnostics sans `final_score`**

Deux présentateurs repèrent un diagnostic calculé par la présence de `final_score`. Les nouveaux n'en ont plus : il faut aussi accepter `fit_level`.

Dans `app/services/diagnostics/results_presenter.rb`, méthode `score_explanation_available?` (ligne 103 environ), remplacer `entry.key?("final_score")` par `(entry.key?("final_score") || entry.key?("fit_level"))`.

Dans `app/services/diagnostics/answer_attribution_presenter.rb`, méthode `build_attributions` (ligne 124 environ), remplacer `h.key?("final_score")` par `(h.key?("final_score") || h.key?("fit_level"))`. Les cartes de ce présentateur sont refaites en Task 10.

- [ ] **Step 5: Lancer les tests**

Run: `bin/rails test test/services/diagnostics`
Expected: PASS.

- [ ] **Step 6: Commit** (sauté)

---

### Task 8: Résultats, avis du candidat et rapport PDF

**Files:**
- Modify: `app/services/diagnostics/results_presenter.rb`
- Modify: `app/views/diagnostics/results.html.erb`
- Modify: `app/controllers/diagnostics_controller.rb` (nouvelle action `feedback`), `config/routes.rb` (ligne 61 environ, dans `member do`)
- Modify: `app/services/diagnostics/generate_pdf_service.rb`
- Test: `test/services/diagnostics/results_presenter_levels_test.rb` (nouveau), `test/controllers/diagnostics_controller_test.rb`

**Interfaces:**
- Consumes: `score_data` produit en Task 7 (`fit_level`, `affirmation_level`, `skills_ready`), `Diagnostics::FitLevel` (Task 2), `User#priority_label`, le partiel `diagnostics/fit_badge`.
- Produces: `ResultsPresenter` reçoit les méthodes suivantes ; le PDF et la vue les utilisent :
  - `#fit_level_for(career)` ;
  - `#sub_levels_for(career)` → `[{ label:, text: }]` : l'affinité (« Très forte », « Forte » ou « À explorer ») et les compétences (« Déjà là » ou « À développer ») ;
  - `#other_tracks` → `[{ career:, level: }]` ;
  - `#priority_label`, `#disclaimer`.

  La route `POST /diagnostics/:id/feedback` (`feedback_diagnostic_path`) est créée.

- [ ] **Step 1: Écrire les tests qui échouent**

```ruby
# test/services/diagnostics/results_presenter_levels_test.rb
require "test_helper"

class Diagnostics::ResultsPresenterLevelsTest < ActiveSupport::TestCase
  def setup
    @user = User.create!(email: "lv#{SecureRandom.hex(3)}@test.com", password: "password123", priority: "international")
    @careers = 3.times.map { |i| Career.create!(title: "Métier #{i} #{SecureRandom.hex(3)}", status: :published) }
    entries = @careers.zip(%w[tres_forte forte a_explorer]).map do |career, level|
      { "career_id" => career.id, "fit_level" => level, "affirmation_level" => (level == "a_explorer" ? "a_explorer" : "tres_forte"),
        "skills_ready" => level == "tres_forte", "affirmation_score" => 80.0, "skill_score" => 50.0 }
    end
    @diagnostic = Diagnostic.create!(
      user: @user, status: :paid, primary_career: @careers[0], complementary_career: @careers[1],
      score_data: { "retained_careers" => entries, "other_tracks" => [ @careers[2].id ], "dominant_disc_types" => [ "S" ] }
    )
    @presenter = Diagnostics::ResultsPresenter.new(@diagnostic)
  end

  test "fit_level_for donne le niveau de chaque métier" do
    assert_equal "tres_forte", @presenter.fit_level_for(@careers[0])
    assert_equal "forte", @presenter.fit_level_for(@careers[1])
  end

  test "sub_levels_for sépare affinité et compétences" do
    assert_equal [ { label: "Affinité avec le métier", text: "Très forte" }, { label: "Compétences", text: "Déjà là" } ],
                 @presenter.sub_levels_for(@careers[0])
    assert_equal [ { label: "Affinité avec le métier", text: "Très forte" }, { label: "Compétences", text: "À développer" } ],
                 @presenter.sub_levels_for(@careers[1])
  end

  test "other_tracks liste les autres pistes avec leur niveau" do
    assert_equal [ { career: @careers[2], level: "a_explorer" } ], @presenter.other_tracks
  end

  test "le DISC est présenté comme un style, qui n'a écarté aucun métier" do
    factor = @presenter.explanation_factors.find { |f| f[:key] == :disc }
    assert_match(/n’a écarté aucun métier/, factor[:text])
  end

  test "priority_label et disclaimer" do
    assert_equal "Travailler à l'international", @presenter.priority_label
    assert_match(/aide à la réflexion, pas un test psychologique/, @presenter.disclaimer)
  end

  test "un ancien diagnostic sans niveaux ne casse rien" do
    @diagnostic.update!(score_data: {})
    presenter = Diagnostics::ResultsPresenter.new(@diagnostic)
    assert_nil presenter.fit_level_for(@careers[0])
    assert_equal [], presenter.sub_levels_for(@careers[0])
    assert_equal [], presenter.other_tracks
  end
end
```

```ruby
# test/controllers/diagnostics_controller_test.rb
  test "POST feedback enregistre l'avis du candidat" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :paid, assessment: @assessment)
    post feedback_diagnostic_path(d), params: { feedback: "oui" }
    assert_redirected_to results_diagnostic_path(d, anchor: "avis")
    assert_equal "oui", d.reload.feedback
    assert_not_nil d.feedback_at
  end

  test "POST feedback refuse une valeur inconnue" do
    sign_in @user
    d = Diagnostic.create!(user: @user, status: :paid, assessment: @assessment)
    post feedback_diagnostic_path(d), params: { feedback: "bof" }
    assert_response :unprocessable_entity
    assert_nil d.reload.feedback
  end
```

- [ ] **Step 2: Lancer les tests et vérifier qu'ils échouent**

Run: `bin/rails test test/services/diagnostics/results_presenter_levels_test.rb test/controllers/diagnostics_controller_test.rb -n "/feedback|fit_level|sub_levels|other_tracks|DISC|priority|ancien/"`
Expected: FAIL (`undefined method 'fit_level_for'`, `undefined method 'feedback_diagnostic_path'`).

- [ ] **Step 3: Présentateur**

Dans `app/services/diagnostics/results_presenter.rb` :

1. Ajouter après `attr_reader` :

```ruby
    DISCLAIMER = "Ce diagnostic est une aide à la réflexion, pas un test psychologique. " \
                 "Il repose sur vos réponses du jour : parlez-en avec un conseiller avant de décider.".freeze
```

2. Ajouter ces méthodes publiques avant `private` :

```ruby
    def disclaimer = DISCLAIMER

    def priority_label
      diagnostic.user&.priority_label
    end

    def fit_level_for(career)
      entry_for(career)&.dig("fit_level")
    end

    # Deux dimensions montrées séparément, jamais additionnées.
    def sub_levels_for(career)
      entry = entry_for(career)
      return [] unless entry&.key?("fit_level")

      [
        { label: "Affinité avec le métier", text: Diagnostics::FitLevel.label(entry["affirmation_level"]) },
        { label: "Compétences",             text: Diagnostics::FitLevel.skills_label(entry["skills_ready"]) }
      ]
    end

    def other_tracks
      ids = Array(score_data_hash["other_tracks"])
      careers = Career.where(id: ids).index_by { |career| career.id.to_s }
      ids.filter_map do |id|
        career = careers[id.to_s]
        { career: career, level: fit_level_for(career) } if career
      end
    end
```

3. Ajouter ces méthodes privées :

```ruby
    def score_data_hash
      diagnostic.score_data.is_a?(Hash) ? diagnostic.score_data : {}
    end

    def entry_for(career)
      return nil unless career

      Array(score_data_hash["retained_careers"]).find { |entry| entry.is_a?(Hash) && entry["career_id"].to_s == career.id.to_s }
    end
```

4. Dans `explanation_factors`, remplacer le texte du facteur `:disc` par :

```ruby
          text: "Votre façon de travailler met en avant #{dominant_disc.to_sentence}. Elle décrit votre style : elle n’a écarté aucun métier."
```

Le texte du facteur `:interest` ne change pas : le test existant `results_presenter_test.rb:39` le vérifie.

- [ ] **Step 4: Action `feedback` et route**

Dans `config/routes.rb`, dans le bloc `member do` des diagnostics, après `get  :download_pdf`, ajouter `post :feedback`.

Dans `app/controllers/diagnostics_controller.rb` :

- ajouter `:feedback` à la liste `only:` du `before_action :set_diagnostic` (lignes 4-8) ;
- ajouter `:feedback` à la liste `only:` de `before_action :require_paid!` (ligne 9) ;
- ajouter cette action après `download_pdf` :

```ruby
  def feedback
    value = params[:feedback].to_s
    return head :unprocessable_entity unless Diagnostic::FEEDBACK_VALUES.include?(value)

    @diagnostic.update!(feedback: value, feedback_at: Time.current)
    redirect_to results_diagnostic_path(@diagnostic, anchor: "avis"), notice: "Merci pour votre avis."
  end
```

- [ ] **Step 5: Vue des résultats**

Dans `app/views/diagnostics/results.html.erb` :

1. Ligne 73 : `Profil principal` devient `Métier principal`. Ligne 100 : `Profil complémentaire` devient `Métier complémentaire`.

2. Juste après le `</h2>` du métier principal (ligne 77), ajouter :

```erb
        <div class="mb-6 flex flex-wrap items-center gap-x-4 gap-y-2">
          <%= render "fit_badge", level: @results.fit_level_for(@results.primary) %>
          <% @results.sub_levels_for(@results.primary).each do |sub| %>
            <span class="text-sm text-secondary-100"><%= sub[:label] %> : <strong class="text-white"><%= sub[:text].downcase %></strong></span>
          <% end %>
        </div>
```

3. Juste après le `</h3>` du métier complémentaire (ligne 104), ajouter :

```erb
      <div class="mb-5 flex flex-col items-start gap-2">
        <%= render "fit_badge", level: @results.fit_level_for(@results.secondary) %>
        <% if (subs = @results.sub_levels_for(@results.secondary)).any? %>
          <p class="text-sm text-gray-600"><%= subs.map { |sub| "#{sub[:label]} : #{sub[:text].downcase}" }.join(" · ") %></p>
        <% end %>
      </div>
```

4. Juste avant la section « Compétences clés du métier » (la balise `<section>` ou `<div>` qui contient le `<h2>` de la ligne 123), ajouter :

```erb
  <% if @results.other_tracks.any? %>
    <section class="mt-10" aria-labelledby="other-tracks-title">
      <h2 id="other-tracks-title" class="text-xl md:text-2xl font-bold text-secondary-900 mb-4">Autres pistes à explorer</h2>
      <ul class="grid gap-3 md:grid-cols-3">
        <% @results.other_tracks.each do |track| %>
          <li class="flex items-center justify-between gap-3 rounded-xl border border-border bg-white px-4 py-3">
            <span class="flex min-w-0 flex-col">
              <span class="font-semibold text-secondary-900"><%= track[:career].title %></span>
              <% if track[:level] == "forte" %><span class="text-sm text-gray-600">Vous attire · compétences à développer</span><% end %>
            </span>
            <%= render "fit_badge", level: track[:level], prefix: false %>
          </li>
        <% end %>
      </ul>
      <p class="mt-3 text-sm text-gray-600">Vos métiers sont classés selon ce qui vous attire le plus. Vos compétences ne changent pas l'ordre, sauf à égalité : elles indiquent si vous pouvez viser le métier dès maintenant ou s'il faut d'abord vous former.</p>
    </section>
  <% end %>

  <% if @results.priority_label %>
    <section class="mt-10 rounded-2xl bg-highlight/15 p-6">
      <p class="text-sm font-semibold text-secondary-700">Votre priorité</p>
      <p class="mt-1 text-lg font-bold text-secondary-900"><%= @results.priority_label %></p>
      <p class="mt-2 text-sm text-gray-600">Gardez-la en tête en lisant ces pistes : elle n'a pas changé le classement des métiers.</p>
    </section>
  <% end %>
```

5. À la fin du contenu principal, juste avant la dernière balise fermante `</div>` du fichier, ajouter :

```erb
  <section id="avis" class="mt-12 rounded-2xl border border-border bg-white p-6 text-center">
    <% if @diagnostic.feedback %>
      <p class="font-semibold text-secondary-900">Merci, votre avis est enregistré.</p>
    <% else %>
      <h2 class="text-lg font-bold text-secondary-900">Le métier principal vous parle-t-il ?</h2>
      <div class="mt-4 flex justify-center gap-3">
        <%= button_to "Oui, tout à fait", feedback_diagnostic_path(@diagnostic), params: { feedback: "oui" }, class: "min-h-11 rounded-xl bg-primary px-5 font-semibold text-primary-foreground" %>
        <%= button_to "Pas vraiment", feedback_diagnostic_path(@diagnostic), params: { feedback: "pas_vraiment" }, class: "min-h-11 rounded-xl border-2 border-secondary-800 px-5 font-semibold text-secondary-800" %>
      </div>
    <% end %>
  </section>

  <p class="mt-8 text-center text-sm text-gray-600"><%= @results.disclaimer %></p>
```

Ajouter à `test/controllers/diagnostics_controller_test.rb`, dans le test existant « GET results explains the recommendation… » (ligne 139) :

```ruby
    assert_select "#avis h2", text: "Le métier principal vous parle-t-il ?"
    assert_match(/aide à la réflexion, pas un test psychologique/, response.body)
```

- [ ] **Step 6: Rapport PDF**

Dans `app/services/diagnostics/generate_pdf_service.rb` (constantes renommées par le plan de palette, Task 5) :

1. Dans `profile_row`, carte du métier principal : remplacer `pdf.text "PROFIL DOMINANT", …` par :

```ruby
          pdf.text "MÉTIER PRINCIPAL", size: 8, style: :bold, character_spacing: 1
          if (level = @results.fit_level_for(@results.primary))
            pdf.text "ADÉQUATION #{Diagnostics::FitLevel.label(level).upcase}", size: 8, style: :bold
            pdf.text @results.sub_levels_for(@results.primary).map { |sub| "#{sub[:label]} : #{sub[:text].downcase}" }.join(" · "), size: 8
          end
```

2. Carte du métier complémentaire : remplacer `pdf.text "PROFIL SECONDAIRE", …` par :

```ruby
          level = @results.fit_level_for(@results.secondary)
          pdf.text ["MÉTIER COMPLÉMENTAIRE", (level && "ADÉQUATION #{Diagnostics::FitLevel.label(level).upcase}")].compact.join(" · "),
                   size: 7, style: :bold, character_spacing: 1
```

3. Dans `build`, entre `details_row(pdf)` et `pdf.move_down 30`, appeler `other_tracks_row(pdf)`. Après `quote_section(pdf)`, appeler `disclaimer(pdf)`. Ajouter ces deux méthodes privées :

```ruby
    def other_tracks_row(pdf)
      tracks = @results.other_tracks
      return if tracks.empty?

      pdf.move_down 20
      pdf.fill_color TEXT_GRAY
      pdf.text "AUTRES PISTES À EXPLORER", size: 8, style: :bold, character_spacing: 1
      pdf.move_down 6
      pdf.fill_color BRAND
      tracks.each do |track|
        level = track[:level] ? " — #{Diagnostics::FitLevel.label(track[:level])}" : ""
        pdf.text "#{track[:career].title}#{level}", size: 10
      end
    end

    def disclaimer(pdf)
      pdf.move_down 16
      pdf.fill_color TEXT_GRAY
      pdf.text @results.disclaimer, size: 7, align: :center
    end
```

- [ ] **Step 7: Lancer les tests**

Run: `bin/rails test test/services/diagnostics test/controllers/diagnostics_controller_test.rb`
Expected: PASS.

- [ ] **Step 8: Vérification visuelle**

Run: `bin/dev`. Terminer un diagnostic complet. Comparer la page de résultats et le PDF (`tmp/rapport.pdf`, commande de la Task 5 du plan de palette) avec les planches « Résultats » et « Rapport PDF » du canvas. Aucun nombre ne doit apparaître côté candidat.

- [ ] **Step 9: Commit** (sauté)

---

### Task 9: Priorité au profil et page d'accueil

**Files:**
- Modify: `app/controllers/onboarding_controller.rb:26-33`, `app/views/onboarding/show.html.erb` (après le bloc `employment_status`, ligne 80 environ)
- Modify: `app/views/home/index.html.erb` (lignes 140-142, 172-173, 201, 297-299, 418, 493)
- Test: `test/controllers/onboarding_controller_test.rb`, `test/controllers/home_controller_test.rb`

**Interfaces:**
- Consumes: `User::PRIORITIES` (Task 1).

- [ ] **Step 1: Écrire les tests qui échouent**

```ruby
# test/controllers/onboarding_controller_test.rb (dans la classe ; réutiliser l'utilisateur connecté du setup)
  test "PATCH onboarding enregistre la priorité choisie" do
    patch onboarding_path, params: { user: { first_name: "A", last_name: "B", city: "Cotonou", country: "BJ",
                                             diploma: "Licence", employment_status: "Étudiant(e)", priority: "passion" } }
    assert_equal "passion", @user.reload.priority
  end
```

Adapter `@user` au nom de la variable du setup existant.

```ruby
# test/controllers/home_controller_test.rb
  test "la page d'accueil présente des niveaux, pas un score sur 100" do
    get root_path
    assert_response :success
    assert_no_match(%r{/100|Score global}i, response.body)
    assert_match(/Adéquation très forte/, response.body)
    assert_match(/Environ 25 minutes/, response.body)
  end
```

- [ ] **Step 2: Lancer les tests et vérifier qu'ils échouent**

Run: `bin/rails test test/controllers/onboarding_controller_test.rb test/controllers/home_controller_test.rb`
Expected: FAIL (`priority` non permis ; « Score global » présent).

- [ ] **Step 3: Onboarding**

Ajouter `:priority` à la liste de `onboarding_params`. Dans `app/views/onboarding/show.html.erb`, après le bloc `employment_status`, ajouter :

```erb
          <fieldset class="sm:col-span-2">
            <legend class="<%= label_classes %>">Ce qui compte le plus pour vous <span class="font-normal text-gray-500">(facultatif)</span></legend>
            <div class="mt-2 flex flex-wrap gap-2">
              <% User::PRIORITIES.each do |value, label| %>
                <label class="inline-flex min-h-11 cursor-pointer items-center rounded-full border-2 border-border px-4 text-sm font-semibold has-[:checked]:border-primary has-[:checked]:bg-primary-50">
                  <%= f.radio_button :priority, value, class: "sr-only" %>
                  <%= label %>
                </label>
              <% end %>
            </div>
          </fieldset>
```

Le champ n'est pas `required` : le test existant qui compte 4 champs obligatoires reste vrai.

- [ ] **Step 4: Texte de la page d'accueil**

Le texte reprend la planche « Page d'accueil » du canvas (version du 15/12/2026). Dans `app/views/home/index.html.erb` :

| Ligne | Avant | Après |
| --- | --- | --- |
| 140-142 (liste « La solution ») | « Ton profil dominant », « Ton potentiel inexploité », « Trois trajectoires réalistes », « Combinaison stratégique prioritaire » | « Ton métier principal et un métier complémentaire », « Ce que tu sais déjà faire », « Trois autres pistes à explorer », « Pourquoi ces métiers te correspondent » (« Plan d'action synthétique » reste) |
| Titre de la même section | « En quelques minutes seulement, change ta vision… » | « En moins de 30 minutes, change ta vision… » |
| 172-173 (aperçu du rapport) | `72` + « /100 Score global » | une pastille `bg-highlight text-highlight-foreground` « Adéquation très forte » ; le sous-titre « Profil · … » devient « Chargé de communication internationale » |
| Tuiles Profil / Potentiel / Visibilité de cet aperçu | « Stratège analytique », « Élevé », « Modérée » | « Affinité : Très forte », « Compétences : Déjà là » (`text-fit-strong`), « Complémentaire : Traducteur » |
| 201 (barres « Compétences clés ») | barres en % (`pct`) | titre « Ce que tu sais déjà faire » ; 4 segments par ligne et le libellé du niveau (`Diagnostics::SkillScale::LEVELS`). Lignes : « Rédiger en plusieurs langues » (3), « Présenter devant un public » (2), « Animer des réseaux sociaux » (2), « Analyser des données » (1) |
| Étapes « Comment ça fonctionne » | « …en quelques minutes. » / « …selon un modèle stratégique propriétaire. » / « …avec ton score et tes trajectoires. » | « Tu réponds à des questions sur ce que tu aimes faire, ta façon de travailler et ce que tu sais déjà faire. Environ 25 minutes, à ton rythme. » / « Tes réponses sont comparées aux exigences de chaque métier : tes intérêts, tes compétences et les affirmations qui te ressemblent. » / « Tu reçois immédiatement ton rapport : ton niveau d'adéquation avec chaque métier, et pourquoi. » |
| 297-299 (« Exemple de restitution ») | `72` /100 « Score Global » | pastille « Métier principal · Adéquation très forte » |
| Même bloc, tuiles | « Profil dominant : Stratège analytique digital », « Potentiel inexploité : Élevé », « Risque d'invisibilité : Modéré » | « Métier principal : Chargé de communication internationale », « Affinité avec le métier : Très forte » (`text-fit-strong`), « Compétences : Déjà là » (`text-fit-strong`) |
| Même bloc, « Trajectoires recommandées » 1 à 3 | `[Trajectoire 1]`… | « Métier complémentaire » : Traducteur (badge Très forte), puis « Autres pistes à explorer » : Analyste en intelligence culturelle (Forte), Localisation Manager (Forte), UX Writer (À explorer), avec `render "diagnostics/fit_badge", prefix: false` |
| Sous ce bloc | — | « Les métiers sont classés selon ce qui t'attire ; tes compétences indiquent si tu peux les viser dès maintenant (« Forte » : compétences à développer). » puis « Les niveaux sont donnés à titre indicatif : ce diagnostic est une aide à la réflexion, pas un test psychologique. » |
| Phrase sous les métiers accessibles | « …en fonction du profil stratégique dominant identifié par ton diagnostic. » | « Ces métiers sont proposés selon tes intérêts, ce que tu sais déjà faire et les affirmations qui te ressemblent. » |
| 418 (offre Essentiel) | « Rapport de score immédiat », « Profil dominant identifié », « 3 trajectoires conseillées » | « Rapport immédiat avec niveaux d'adéquation », « Métier principal et métier complémentaire », « 3 autres pistes à explorer » |
| 493 (bandeau final) | « 30 minutes » | « Environ 25 minutes » |

Repérer chaque ligne avec `grep -n "<texte avant>" app/views/home/index.html.erb` : les numéros peuvent avoir bougé avec le plan de palette.

- [ ] **Step 5: Lancer les tests**

Run: `bin/rails test test/controllers/onboarding_controller_test.rb test/controllers/home_controller_test.rb`
Expected: PASS.

- [ ] **Step 6: Commit** (sauté)

---

### Task 10: Back-office, fiche diagnostic et tableau de bord

**Files:**
- Create: `app/views/admin/diagnostics/_method_summary.html.erb`
- Modify: `app/views/admin/diagnostics/show.html.erb` (rendre le partiel avant `score_overview` ; texte de la ligne 157 environ)
- Modify: `app/services/diagnostics/answer_attribution_presenter.rb` (`overview_cards`, `score_summary`), `app/views/admin/diagnostics/_score_overview.html.erb`
- Modify: `app/controllers/admin/dashboard_controller.rb`, `app/views/admin/dashboard/index.html.erb`
- Test: `test/controllers/admin/diagnostics_controller_test.rb`, `test/controllers/admin/dashboard_controller_test.rb`, `test/services/diagnostics/answer_attribution_presenter_test.rb`

**Interfaces:**
- Consumes: `score_data["retained_careers"|"quality"]` (Task 7), `Diagnostics::FitLevel::RULE` et `.skills_label` (Task 2), `diagnostic.feedback` (Task 8), le partiel `diagnostics/fit_badge` (Task 2).
- Produces: les cartes de `AnswerAttributionPresenter#overview_cards` et `#score_summary` portent `affinity`, `skills`, `fit_level` (nil pour un ancien diagnostic) et `legacy_total` (le `final_score` 40/60 d'un ancien diagnostic, nil sinon). Les clés `base_total`, `bonus`, `total`, `score`, `base_score` disparaissent.

- [ ] **Step 1: Écrire les tests qui échouent**

```ruby
# test/controllers/admin/diagnostics_controller_test.rb (dans la classe, avec l'admin connecté du setup)
  test "la fiche montre les finalistes, la règle, la qualité et l'avis" do
    user = User.create!(email: "fiche#{SecureRandom.hex(3)}@test.com", password: "password123")
    career = Career.create!(title: "Traducteur #{SecureRandom.hex(3)}", status: :published)
    d = Diagnostic.create!(
      user: user, status: :paid, feedback: "oui",
      score_data: {
        "retained_careers" => [ { "career_id" => career.id, "academic_field_score" => 75.0, "skill_score" => 75.0,
                                  "affirmation_score" => 70.0, "affirmation_level" => "forte",
                                  "skills_ready" => true, "fit_level" => "tres_forte" } ],
        "ranking_rule" => "affinite_puis_competences",
        "quality" => { "straight_lining_steps" => [], "reverse_items_consistent" => 7, "reverse_items_total" => 8,
                       "duration_minutes" => 24, "needs_review" => false }
      }
    )
    get admin_diagnostic_path(d)
    assert_response :success
    assert_select "h2", text: "Adéquation des finalistes"
    assert_match(/Classement par affinité/, response.body)
    assert_match(/Déjà là/, response.body)
    assert_match(/7 sur 8/, response.body)
    assert_match(/Oui, tout à fait/, response.body)
    assert_no_match(/30\/70|Pondération|points finaux/, response.body)
  end
```

```ruby
# test/controllers/admin/dashboard_controller_test.rb
  test "le tableau de bord montre la qualité du diagnostic" do
    user = User.create!(email: "kpi#{SecureRandom.hex(3)}@test.com", password: "password123")
    Diagnostic.create!(user: user, status: :paid, completed_at: Time.current, feedback: "pas_vraiment",
                       score_data: { "retained_careers" => [ { "fit_level" => "tres_forte" } ],
                                     "quality" => { "needs_review" => true } })
    get admin_root_path
    assert_select "h2", text: "Qualité du diagnostic"
    assert_match(/Avis positifs/, response.body)
    assert_match(/Profils à vérifier/, response.body)
    assert_match(/Désaccords à étudier/, response.body)
    assert_no_match(/30\/70/, response.body)
  end
```

```ruby
# test/services/diagnostics/answer_attribution_presenter_test.rb
# Remplacer le test « overview_cards total matches final_score » par :
  test "un ancien diagnostic garde son total 40/60, sans niveau" do
    card = @presenter.overview_cards.first
    assert_equal 100.0, card[:legacy_total]
    assert_nil card[:fit_level]
    assert_equal 100, card[:affinity]
  end

  test "un nouveau diagnostic montre affinité, compétences et niveau, sans total" do
    data = @diagnostic.score_data.deep_dup
    data["retained_careers"].each { |entry| entry.delete("final_score") }
    data["retained_careers"][0].merge!("fit_level" => "tres_forte", "skills_ready" => true)
    data["retained_careers"][1].merge!("fit_level" => "a_explorer", "skills_ready" => false)
    @diagnostic.update!(score_data: data)

    card = Diagnostics::AnswerAttributionPresenter.new(@diagnostic).overview_cards.first
    assert_equal "tres_forte", card[:fit_level]
    assert_nil card[:legacy_total]
    assert_equal 100, card[:skills]
  end
```

- [ ] **Step 2: Lancer les tests et vérifier qu'ils échouent**

Run: `bin/rails test test/controllers/admin/diagnostics_controller_test.rb test/controllers/admin/dashboard_controller_test.rb test/services/diagnostics/answer_attribution_presenter_test.rb`
Expected: FAIL (titres absents, clés `legacy_total` et `fit_level` absentes).

- [ ] **Step 3: Partiel de la fiche**

```erb
<%# app/views/admin/diagnostics/_method_summary.html.erb %>
<%# locals: (diagnostic:) %>
<% data = diagnostic.score_data.is_a?(Hash) ? diagnostic.score_data : {} %>
<% finalists = Array(data["retained_careers"]).select { |entry| entry.is_a?(Hash) && entry.key?("fit_level") } %>
<% if finalists.any? %>
  <% careers = Career.where(id: finalists.map { |entry| entry["career_id"] }).index_by { |career| career.id.to_s } %>
  <% quality = data["quality"].is_a?(Hash) ? data["quality"] : {} %>
  <section class="rounded-2xl border border-slate-200 bg-white p-6 space-y-6">
    <h2 class="text-lg font-bold text-slate-900">Adéquation des finalistes</h2>
    <div class="overflow-x-auto">
      <table class="w-full text-sm">
        <thead>
          <tr class="text-left text-slate-500">
            <th class="py-2 pr-4">Métier</th><th class="pr-4">Intérêt filière</th><th class="pr-4">Affinité</th>
            <th class="pr-4">Compétences</th><th>Niveau</th>
          </tr>
        </thead>
        <tbody>
          <% finalists.each_with_index do |entry, rank| %>
            <tr class="border-t border-slate-100">
              <td class="py-2 pr-4 font-semibold text-slate-800">
                <%= careers[entry["career_id"].to_s]&.title %>
                <% if rank < 2 %><span class="ml-2 text-xs text-slate-500"><%= rank.zero? ? "Principal" : "Complémentaire" %></span><% end %>
              </td>
              <td class="pr-4"><%= entry["academic_field_score"].to_f.round %></td>
              <td class="pr-4 font-bold"><%= entry["affirmation_score"].to_f.round %></td>
              <td class="pr-4"><%= entry["skill_score"].to_f.round %> <span class="text-xs text-slate-500">· <%= Diagnostics::FitLevel.skills_label(entry["skills_ready"]) %></span></td>
              <td><%= render "diagnostics/fit_badge", level: entry["fit_level"], prefix: false %></td>
            </tr>
          <% end %>
        </tbody>
      </table>
    </div>
    <p class="text-xs text-slate-500"><%= Diagnostics::FitLevel::RULE %> Le candidat ne voit que les niveaux.</p>

    <dl class="grid grid-cols-1 gap-4 text-sm md:grid-cols-3">
      <div><dt class="text-slate-500">Même réponse partout</dt><dd class="font-semibold"><%= Array(quality["straight_lining_steps"]).presence&.join(", ") || "Non" %></dd></div>
      <div><dt class="text-slate-500">Questions inversées cohérentes</dt><dd class="font-semibold"><%= quality["reverse_items_consistent"].to_i %> sur <%= quality["reverse_items_total"].to_i %></dd></div>
      <div><dt class="text-slate-500">Durée</dt><dd class="font-semibold"><%= quality["duration_minutes"] ? "#{quality["duration_minutes"]} min" : "—" %></dd></div>
    </dl>

    <p class="text-sm">
      <span class="text-slate-500">Avis du candidat :</span>
      <strong><%= { "oui" => "Oui, tout à fait", "pas_vraiment" => "Pas vraiment" }.fetch(diagnostic.feedback.to_s, "Pas encore donné") %></strong>
    </p>
    <% if quality["needs_review"] %>
      <p class="rounded-lg bg-fit-explore-bg px-3 py-2 text-sm font-semibold text-fit-explore">Profil à vérifier</p>
    <% end %>
  </section>
<% end %>
```

Dans `app/views/admin/diagnostics/show.html.erb` :

- juste avant la ligne qui rend `admin/diagnostics/score_overview`, ajouter `<%= render "admin/diagnostics/method_summary", diagnostic: @diagnostic %>` ;
- ligne 157 environ, remplacer « Cette validation a ajouté un bonus au score du métier concerné. » par « Cette réponse compte dans l'affinité avec le métier concerné. ».

- [ ] **Step 4: Audit du calcul (présentateur et partiel `score_overview`)**

Dans `app/services/diagnostics/answer_attribution_presenter.rb`, remplacer `overview_cards` et `score_summary` par :

```ruby
    def overview_cards
      @attributions.map do |attribution|
        entry = attribution.entry
        {
          label:                attribution.label,
          career:               attribution.career,
          retained:             true,
          affinity:             entry["affirmation_score"].to_f.round,
          skills:               entry["skill_score"].to_f.round,
          fit_level:            entry["fit_level"],
          # Diagnostic calculé avant la règle « affinité d'abord » : on garde son total 40/60, sans le recalculer.
          legacy_total:         entry["final_score"]&.to_f&.round(2),
          categories:           category_breakdown(attribution),
          has_affirmation_data: true
        }
      end
    end

    def score_summary
      overview_cards.map { |card| card.slice(:label, :career, :affinity, :skills, :fit_level, :legacy_total, :retained) }
    end
```

Dans `category_breakdown`, renommer la ligne « Affirmations » en « Affinité (affirmations) ». Mettre à jour en conséquence l'assertion des libellés dans le test « category_breakdown reports… » : `[ "Filière académique", "Personnalité (DISC)", "Compétences", "Affinité (affirmations)" ]`.

Dans `app/views/admin/diagnostics/_score_overview.html.erb` :

1. Encadré « À retenir » : remplacer le texte par « Pas de score combiné : les métiers sont classés par affinité, les compétences départagent et donnent le niveau. La filière choisit les finalistes ; le DISC ne départage que deux métiers d'une même filière. »
2. Remplacer le tableau des quatre règles par :

```erb
      <% [
        ["Filière académique", "Choix des finalistes", "Les 3 filières les plus fortes donnent les 5 finalistes."],
        ["DISC", "Départage dans une filière", "N'écarte aucun métier ; décrit le style de travail."],
        ["Affinité", "Classe les métiers", "Moyenne des notes de 1 à 5 données aux affirmations du métier, ramenée sur 100."],
        ["Compétences", "Départagent et donnent le niveau", "Moyenne des niveaux déclarés (de « Jamais fait » à « Avec aisance ») sur les compétences requises."]
      ].each do |title, label, description| %>
```

3. Dans chaque carte de `score_summary`, remplacer le bloc du score (`summary[:score]` et « points finaux ») par :

```erb
            <div class="text-right">
              <% if summary[:fit_level] %>
                <%= render "diagnostics/fit_badge", level: summary[:fit_level], prefix: false %>
              <% else %>
                <p class="text-2xl font-black text-[var(--color-secondary)]"><%= summary[:legacy_total] %></p>
                <p class="text-[11px] font-semibold text-slate-400">ancien calcul 40/60</p>
              <% end %>
            </div>
```

   et la grille « Compétences (40%) » / « Affirmations (60%) » par :

```erb
          <div class="mt-5 grid grid-cols-2 gap-3 border-t border-slate-100 pt-4 text-xs">
            <div>
              <p class="text-slate-400">Affinité</p>
              <p class="mt-1 font-black text-slate-700"><%= summary[:affinity] %> / 100</p>
            </div>
            <div>
              <p class="text-slate-400">Compétences</p>
              <p class="mt-1 font-black text-slate-700"><%= summary[:skills] %> / 100</p>
            </div>
          </div>
```

4. Dans « Détail par métier », remplacer `<%= card[:total] %> pts` par `<%= card[:fit_level] ? Diagnostics::FitLevel.label(card[:fit_level]) : "#{card[:legacy_total]} pts (ancien calcul)" %>`.

- [ ] **Step 5: Tableau de bord**

```ruby
# app/controllers/admin/dashboard_controller.rb
module Admin
  class DashboardController < BaseController
    def index
      @diagnostics_count = Diagnostic.count
      @users_count = User.count
      @skills_count = Skill.count
      @careers_count = Career.count

      finished = Diagnostic.where.not(completed_at: nil)
      feedback_count = finished.where.not(feedback: nil).count
      @positive_feedback_rate = feedback_count.zero? ? nil : (finished.where(feedback: "oui").count * 100.0 / feedback_count).round
      @needs_review_count = finished.where("score_data -> 'quality' ->> 'needs_review' = 'true'").count
      # « Pas vraiment » sur un métier principal « Très forte » : le signal pour recalibrer les seuils.
      @disagreement_count = finished.where(feedback: "pas_vraiment")
                                    .where("score_data -> 'retained_careers' -> 0 ->> 'fit_level' = 'tres_forte'").count
      @primary_levels = finished.pluck(Arel.sql("score_data -> 'retained_careers' -> 0 ->> 'fit_level'")).compact.tally
    end
  end
end
```

Dans `app/views/admin/dashboard/index.html.erb`, après la grille des `stat_card`, ajouter :

```erb
  <section class="space-y-4">
    <h2 class="text-2xl font-bold text-slate-900">Qualité du diagnostic</h2>
    <div class="grid grid-cols-1 gap-6 md:grid-cols-3">
      <div class="rounded-2xl border border-slate-200 bg-white p-6">
        <p class="text-sm text-slate-500">Avis positifs</p>
        <p class="mt-2 text-3xl font-bold text-slate-900"><%= @positive_feedback_rate ? "#{@positive_feedback_rate} %" : "—" %></p>
        <p class="mt-1 text-xs text-slate-500">« Le métier principal vous parle-t-il ? » = Oui</p>
      </div>
      <div class="rounded-2xl border border-slate-200 bg-white p-6">
        <p class="text-sm text-slate-500">Profils à vérifier</p>
        <p class="mt-2 text-3xl font-bold text-slate-900"><%= @needs_review_count %></p>
        <p class="mt-1 text-xs text-slate-500">Même réponse partout, questions inversées contredites ou moins de 8 minutes</p>
      </div>
      <div class="rounded-2xl border border-slate-200 bg-white p-6">
        <p class="text-sm text-slate-500">Désaccords à étudier</p>
        <p class="mt-2 text-3xl font-bold text-slate-900"><%= @disagreement_count %></p>
        <p class="mt-1 text-xs text-slate-500">« Pas vraiment » sur un métier principal « Très forte » : sert à calibrer les seuils</p>
      </div>
    </div>
    <div class="rounded-2xl border border-slate-200 bg-white p-6">
      <p class="text-sm text-slate-500 mb-3">Niveau du métier principal</p>
      <% total = @primary_levels.values.sum %>
      <% Diagnostics::FitLevel::LABELS.each do |level, label| %>
        <% count = @primary_levels.fetch(level, 0) %>
        <div class="flex items-center gap-3 py-1 text-sm">
          <span class="w-28"><%= label %></span>
          <div class="h-2 flex-1 rounded-full bg-slate-100">
            <div class="h-2 rounded-full <%= Diagnostics::FitLevel.badge_class(level).split.first %>" style="width: <%= total.zero? ? 0 : (count * 100.0 / total).round %>%"></div>
          </div>
          <span class="w-10 text-right font-semibold"><%= count %></span>
        </div>
      <% end %>
      <p class="mt-3 text-xs text-slate-500">« Forte » = le métier attire, des compétences sont à développer.</p>
    </div>
  </section>
```

Les barres utilisent la couleur de fond du badge. Si leur contraste avec `bg-slate-100` paraît trop faible à l'œil, utiliser `bg-fit-strong`, `bg-fit-good` et `bg-fit-explore` (les couleurs de texte) : choisir à la vérification visuelle et l'appliquer aux 3 niveaux.

- [ ] **Step 6: Lancer les tests**

Run: `bin/rails test test/controllers/admin test/services/diagnostics/answer_attribution_presenter_test.rb`
Expected: PASS. Les tests admin existants qui créent des diagnostics avec `final_score` (anciens) restent verts : leur carte affiche « ancien calcul 40/60 ».

- [ ] **Step 7: Vérification visuelle** de `/admin` et d'une fiche diagnostic. Comparer avec les planches « Tableau de bord » et « Fiche diagnostic » du canvas.

- [ ] **Step 8: Commit** (sauté)

---

### Task 11: Contenus du questionnaire et test des données

**Files:**
- Modify: `db/seeds.rb` (questions d'intérêt, questions DISC, `METIER_AFFIRMATIONS`, liste des compétences)
- Create: `test/seeds/diagnostic_content_test.rb`

Le contenu est écrit par l'équipe Insertrix. Ce plan fixe le format, les règles et le test qui les vérifie. Les exemples viennent des maquettes.

**Règles de contenu :**

| Élément | Nombre | Règles | Exemples (maquettes) |
| --- | --- | --- | --- |
| Questions d'intérêt | 32 : 4 par filière × 8 filières | Une **activité de travail**, jamais une discipline ni un métier. Formulation « [verbe] … ». Échelle : « Je n'aimerais pas du tout » à « J'aimerais beaucoup » | « Traduire un document officiel d'une langue à une autre. » · « Mener des entretiens auprès d'habitants d'un quartier. » · « Cartographier les quartiers d'une ville. » |
| Questions DISC | 32 : 8 par type, dont 2 `reverse_scored: true` | Comportement au travail. Les questions inversées décrivent l'opposé du type | (D, inversée) « Je préfère qu'on me dise quoi faire plutôt que de décider moi-même. » |
| Affirmations métier | 4 par métier publié, dont 1 inversée (`reverse_affirmation_indexes`) | Jamais le nom du métier ni celui de la filière. Une situation du quotidien du métier | (inversée) « Passer mes journées à traduire des documents me lasserait vite. » |
| Situations de compétences | 1 par compétence (12) | Jamais le nom de la compétence. Une situation concrète qu'on sait faire ou non | « Échanger par écrit avec un partenaire dans une autre langue. » · « Présenter un projet devant un groupe. » |

Les 16 anciennes questions d'intérêt et les 16 anciennes questions DISC sont désactivées (`active: false`), pas supprimées : les anciens diagnostics y sont liés.

- [ ] **Step 1: Écrire le test**

```ruby
# test/seeds/diagnostic_content_test.rb
require "test_helper"

class DiagnosticContentTest < ActiveSupport::TestCase
  def setup
    Rails.application.load_seed
    @assessment = Assessment.find_by!(active: true)
  end

  test "4 questions d'intérêt actives par filière" do
    counts = @assessment.diagnostic_questions.interest.active.group(:academic_field_slug).count
    AcademicField.pluck(:slug).each { |slug| assert_equal 4, counts[slug], "filière #{slug}" }
  end

  test "8 questions DISC actives par type, dont 2 inversées" do
    disc = @assessment.diagnostic_questions.disc.active
    %w[D I S C].each do |type|
      assert_equal 8, disc.where(disc_type: type).count, "type #{type}"
      assert_equal 2, disc.where(disc_type: type, reverse_scored: true).count, "type #{type}, inversées"
    end
  end

  test "4 affirmations par métier, dont 1 inversée, sans le nom du métier" do
    Career.diagnostic.published.find_each do |career|
      assert_equal 4, career.affirmations.size, career.title
      assert_equal 1, career.reverse_affirmation_indexes.size, career.title
      assert career.reverse_affirmation_indexes.all? { |i| i.to_i.between?(0, 3) }, career.title
      career.affirmations.each { |text| assert_no_match(/#{Regexp.escape(career.title)}/i, text) }
    end
  end

  test "chaque compétence a une situation qui ne contient pas son nom" do
    Skill.find_each do |skill|
      assert skill.situation.present?, skill.slug
      assert_no_match(/#{Regexp.escape(skill.name)}/i, skill.situation, skill.slug)
    end
  end

  test "aucune question d'intérêt ne cite un métier" do
    titles = Career.diagnostic.published.pluck(:title)
    @assessment.diagnostic_questions.interest.active.pluck(:text).each do |text|
      titles.each { |title| assert_no_match(/#{Regexp.escape(title)}/i, text) }
    end
  end
end
```

- [ ] **Step 2: Lancer le test et vérifier qu'il échoue**

Run: `bin/rails test test/seeds/diagnostic_content_test.rb`
Expected: FAIL (2 questions d'intérêt par filière, 4 DISC par type, 5 affirmations par métier, pas de situations).

- [ ] **Step 3: Écrire les contenus dans `db/seeds.rb`**

- Remplacer la liste `interest_questions` (16 entrées) par 32 entrées `{ text:, academic_field_slug:, position: }`. Positions : 1 à 32.
- Remplacer la liste `disc_questions` par 32 entrées `{ text:, disc_type:, position:, reverse_scored: }`. Positions : 33 à 64. Dans la boucle de création, affecter `dq.reverse_scored = q.fetch(:reverse_scored, false)`.
- Après chaque boucle, désactiver les questions du même `kind` absentes de la nouvelle liste : `assessment.diagnostic_questions.interest.where.not(id: seeded_question_ids).update_all(active: false)`, et de même pour `disc`.
- `METIER_AFFIRMATIONS` : passer chaque métier de 5 à 4 affirmations, en mettant l'affirmation inversée **en dernier**. Dans la création des métiers (ligne 173 environ), affecter `reverse_affirmation_indexes: [ 3 ]`.
- Liste des compétences (lignes 27-38) : ajouter `situation:` à chacune et utiliser `find_or_initialize_by(slug:)` + `assign_attributes` + `save!`, pour que les situations s'appliquent aussi aux compétences existantes.

- [ ] **Step 4: Lancer le test**

Run: `bin/rails test test/seeds/diagnostic_content_test.rb`
Expected: PASS.

- [ ] **Step 5: Commit** (sauté)

---

### Task 12: Vérification finale

- [ ] **Step 1: Suite complète**

Run: `bin/rails test`
Expected: PASS, aucun nouvel échec par rapport à `main`.

- [ ] **Step 2: Aucun nom pendant le test**

Run: `bin/dev`. Faire un diagnostic complet avec un compte de test. Aux étapes 1 à 4, vérifier qu'aucun nom de filière, de type DISC, de compétence ou de métier n'apparaît, ni dans la page ni dans son titre d'onglet.

- [ ] **Step 3: Aucun nombre pour le candidat**

Run: `grep -rnE "final_score|skill_score|affirmation_score|/100" app/views/diagnostics app/views/home`
Expected: aucune ligne. Les scores chiffrés ne s'affichent que dans `app/views/admin`.

Run: `grep -rnE "SKILL_WEIGHT|AFFIRMATION_WEIGHT|STABILITY_WEIGHTS|\* 0\.[46]|\(40%\)|\(60%\)" app/services/diagnostics app/views`
Expected: aucune ligne. Plus aucune pondération dans le code (« ancien calcul 40/60 » dans `_score_overview` est attendu : il ne s'affiche que pour les anciens diagnostics).

- [ ] **Step 4: Ancien diagnostic**

Ouvrir la page de résultats et le PDF d'un diagnostic terminé avant la migration. Les deux s'affichent sans badge de niveau et sans erreur.

- [ ] **Step 5: Durée réelle**

Chronométrer une passation complète. Si elle dépasse 30 minutes, signaler à l'utilisateur que « Environ 25 minutes » (accueil, Task 9) est à corriger.

- [ ] **Step 6: Demander à l'utilisateur s'il veut committer, et comment** (CLAUDE.md). Rappeler les décisions encore ouvertes :
  - seuils 60 (affinité, compétences) et 75 (affinité très forte) à calibrer pendant le pilote, à l'aide du compteur « Désaccords à étudier » ;
  - option « emploi rapide » (classer par compétences quand c'est la priorité du candidat) ;
  - échelle de compétences à 4 niveaux ou cases à cocher ;
  - textes « débouchés au Bénin » par métier.
