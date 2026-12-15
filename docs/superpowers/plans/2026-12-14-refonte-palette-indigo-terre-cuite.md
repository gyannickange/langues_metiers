# Refonte de la palette (indigo et terre cuite) — Plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remplacer la palette doré et vert d'Insertrix par la palette indigo, terre cuite et ocre, partout où une couleur est rendue : site, back-office, e-mails et rapport PDF. Chaque paire texte/fond doit atteindre au moins 4,5:1 (WCAG AA).

**Architecture:** Les vues utilisent déjà des tokens sémantiques Tailwind 4 (`primary`, `secondary`, nuances 50 à 900), définis dans `:root` dans `app/assets/tailwind/application.css` et exposés par `@theme inline`. On garde les **noms** des tokens et on change leurs **valeurs** : `primary` passe du doré à la terre cuite (couleur d'action), `secondary` passe du vert à l'indigo (couleur de marque). On ajoute un token `highlight` (ocre), des tokens d'état et des tokens DISC. Une classe de portée `.surface-dark` redéfinit `--primary` en ocre sur les fonds indigo. C'est le même mécanisme que la portée `.primary-cle` existante. Un test Ruby lit le CSS et vérifie les contrastes, pour qu'une future modification ne puisse pas les dégrader sans le signaler.

**Tech Stack:** Rails 8.0, Tailwind CSS 4 (`tailwindcss-rails`), ERB, Prawn (PDF), Minitest.

**Spec:** la proposition validée dans la conversation du 14/12/2026 (direction A), et les maquettes Claude Design qui l'appliquent (<https://claude.ai/artifact/3dckV1nyRRr38nfDPfMYL6>, mises à jour le 15/12/2026).

**Plan compagnon :** les maquettes du 15/12/2026 changent aussi la méthode de calcul du diagnostic : DISC descriptif, 5 finalistes, niveaux d'adéquation, échelle de compétences à 4 niveaux, avis du candidat, contrôles qualité. Ces changements sont dans `docs/superpowers/plans/2026-12-15-methode-calcul-diagnostic.md`. Ce plan-ci ne traite que l'apparence : couleurs, polices et badges de niveau. Exécuter d'abord ce plan-ci : le plan de méthode utilise les classes `bg-fit-*` créées en Task 1.

**Mise à jour du 15/12/2026 :**

- **Task 1** reçoit deux étapes de plus : les polices Space Grotesk et Inter (Step 7), puis les tokens des badges de niveau (Step 8).
- **Task 2** renvoie le texte de la page d'accueil au plan compagnon.

## Global Constraints

- Contraste minimum 4,5:1 pour tout texte ; 3:1 pour les éléments graphiques (pastilles DISC, icônes, bordures de focus).
- L'ocre `#E8A33D` n'est **jamais** une couleur de texte sur fond clair (2,2:1). On l'utilise en fond, en décor, ou en texte sur indigo uniquement.
- Le texte posé sur `bg-primary` (terre cuite) est blanc. Le texte posé sur `bg-highlight` (ocre) est indigo `#1E2A5A`.
- La sous-marque CLE (`.primary-cle`, `--primary-cle-*`, `--secondary-cle-*`, `app/views/home/cle.html.erb`, `app/views/shared/_cle_header.html.erb`) est **hors périmètre** et ne change pas.
- Le mode sombre (`.dark`) est hors périmètre : on ne modifie pas ce bloc.
- Les couleurs de marque Google (`#4285F4`, `#34A853`, `#FBBC05`, `#EA4335`) du bouton OAuth ne changent pas.
- Pas de `git commit` sans accord explicite de l'utilisateur (CLAUDE.md). Les étapes « Commit » ci-dessous sont **à sauter** pendant l'exécution ; on demande une seule fois à la fin.
- Polices : **Space Grotesk** (titres `h1` à `h3`, chiffres mis en avant) et **Inter** (texte courant), chargées depuis Google Fonts. Ubuntu Condensed disparaît du site, sauf dans la portée CLE.
- Les niveaux d'adéquation (« Très forte », « Forte », « À explorer ») ont chacun leur paire de couleurs (tableau ci-dessous). On ne les remplace jamais par une couleur DISC ni par une couleur d'état.

### Palette de référence

| Token | Valeur | Rôle |
| --- | --- | --- |
| `--primary` / `--primary-500` | `#b4472f` | Terre cuite : boutons, liens, texte d'accent |
| `--primary-foreground` | `#ffffff` | Texte sur terre cuite (5,41:1) |
| `--secondary` / `--secondary-800` | `#1e2a5a` | Indigo : marque, titres, fonds sombres |
| `--secondary-foreground` | `#ffffff` | Texte sur indigo (13,69:1) |
| `--highlight` | `#e8a33d` | Ocre : décor, badges, accent sur indigo (6,35:1) |
| `--highlight-foreground` | `#1e2a5a` | Texte sur ocre |
| `--background` | `#f7f3ec` | Sable : fond de page |
| `--card` | `#ffffff` | Cartes |
| `--foreground` | `#171a2b` | Texte courant (15,57:1 sur sable) |
| `--success` | `#2f7d5b` | Succès (4,99:1 sur blanc) |
| `--warning` | `#8a5300` | Alerte (6,33:1 sur blanc) |
| `--destructive` | `#b42318` | Erreur (6,57:1 sur blanc) |
| `--disc-d` / `-i` / `-s` / `-c` | `#b4472f` / `#a86d14` / `#2f7d5b` / `#3f5ba9` | Profils DISC (≥ 3:1 sur blanc) |
| `--fit-strong` / `--fit-strong-bg` | `#1f5a41` / `#e3f1ea` | Badge « Très forte » (6,94:1) |
| `--fit-good` / `--fit-good-bg` | `#2b396b` / `#ebedf2` | Badge « Forte » (9,43:1) |
| `--fit-explore` / `--fit-explore-bg` | `#8a5300` / `#fbefd9` | Badge « À explorer » (5,56:1) |

Nuances générées en OKLCH à teinte constante. Les nuances 600 à 900 de la terre cuite ont été désaturées à la main, pour qu'elles ne tirent pas vers le rouge vif :

| Nuance | `primary` (terre cuite) | `secondary` (indigo) |
| --- | --- | --- |
| 50 | `#fdf5f3` | `#f6f7f9` |
| 100 | `#f9e9e4` | `#ebedf2` |
| 200 | `#f3d2ca` | `#d3d7e3` |
| 300 | `#e9b2a5` | `#b3bace` |
| 400 | `#d98a77` | `#8791b0` |
| 500 | `#b4472f` | `#606d94` |
| 600 | `#9a3b26` | `#42507d` |
| 700 | `#7f3020` | `#2b396b` |
| 800 | `#63261a` | `#1e2a5a` |
| 900 | `#4a1d14` | `#0f1846` |

---

### Task 1: Tokens de couleur et test de contraste

**Files:**
- Create: `test/assets/design_tokens_test.rb`
- Modify: `app/assets/tailwind/application.css` (bloc `:root`, lignes 8-55 ; bloc `@theme inline`, lignes 213-270)

**Interfaces:**
- Produces: les classes Tailwind `bg-highlight`, `text-highlight`, `text-highlight-foreground`, `bg-success`, `text-success`, `bg-warning`, `text-warning`, `bg-disc-d`, `bg-disc-i`, `bg-disc-s`, `bg-disc-c` (et leurs variantes `text-`/`border-`), plus la classe de portée `.surface-dark`. Les Tasks 2 à 4 les utilisent.
- Produces: `bg-fit-strong-bg text-fit-strong`, `bg-fit-good-bg text-fit-good`, `bg-fit-explore-bg text-fit-explore` (badges de niveau) et `font-display` (Space Grotesk). Le plan `2026-12-15-methode-calcul-diagnostic.md` les utilise.

- [ ] **Step 1: Écrire le test qui échoue**

```ruby
# test/assets/design_tokens_test.rb
require "test_helper"

class DesignTokensTest < ActiveSupport::TestCase
  CSS = Rails.root.join("app/assets/tailwind/application.css").read

  def block(selector)
    CSS[/^#{Regexp.escape(selector)}\s*\{(.*?)^\}/m, 1] or flunk("bloc #{selector} introuvable")
  end

  def tokens(selector)
    block(selector).scan(/--([\w-]+):\s*(#[0-9a-fA-F]{6})\s*;/).to_h
  end

  def luminance(hex)
    r, g, b = hex.delete("#").scan(/../).map { |c| c.to_i(16) / 255.0 }
      .map { |c| c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055)**2.4 }
    0.2126 * r + 0.7152 * g + 0.0722 * b
  end

  def contrast(a, b)
    hi, lo = [ luminance(a), luminance(b) ].sort.reverse
    (hi + 0.05) / (lo + 0.05)
  end

  def assert_contrast(fg, bg, min, t = tokens(":root"))
    ratio = contrast(t.fetch(fg), t.fetch(bg))
    assert ratio >= min, "#{fg} sur #{bg} = #{ratio.round(2)}:1, minimum #{min}:1"
  end

  test "la palette indigo et terre cuite est en place" do
    t = tokens(":root")
    assert_equal "#b4472f", t["primary"]
    assert_equal "#1e2a5a", t["secondary"]
    assert_equal "#e8a33d", t["highlight"]
    assert_equal "#f7f3ec", t["background"]
  end

  test "le texte atteint 4,5:1 sur ses fonds" do
    [
      %w[foreground background], %w[foreground card],
      %w[primary background], %w[primary card],
      %w[primary-foreground primary],
      %w[secondary background], %w[secondary-foreground secondary],
      %w[highlight secondary], %w[highlight-foreground highlight],
      %w[muted-foreground muted],
      %w[success card], %w[warning card], %w[destructive card]
    ].each { |fg, bg| assert_contrast(fg, bg, 4.5) }
  end

  test "les couleurs DISC restent visibles (3:1) sur les cartes" do
    %w[disc-d disc-i disc-s disc-c].each { |disc| assert_contrast(disc, "card", 3.0) }
  end

  test "sur fond indigo, la couleur d'accent devient l'ocre" do
    assert_match(/--primary:\s*var\(--highlight\)/, block(".surface-dark"))
    assert_match(/--primary-foreground:\s*var\(--secondary\)/, block(".surface-dark"))
  end

  test "Tailwind expose les nouveaux tokens" do
    theme = block("@theme inline")
    %w[highlight highlight-foreground success warning disc-d disc-i disc-s disc-c
       fit-strong fit-strong-bg fit-good fit-good-bg fit-explore fit-explore-bg].each do |name|
      assert_match(/--color-#{name}:\s*var\(--#{name}\)/, theme)
    end
  end

  test "les badges de niveau atteignent 4,5:1" do
    %w[fit-strong fit-good fit-explore].each { |level| assert_contrast(level, "#{level}-bg", 4.5) }
  end

  test "les polices Inter et Space Grotesk sont en place" do
    assert_match(/--font-sans:\s*"Inter"/, block(":root"))
    assert_match(/--font-display:\s*"Space Grotesk"/, block(":root"))
    assert_match(/--font-display:\s*var\(--font-display\)/, block("@theme inline"))
    layout = Rails.root.join("app/views/layouts/application.html.erb").read
    assert_includes layout, "family=Inter:wght@400;500;600;700&family=Space+Grotesk:wght@500;600;700"
  end
end
```

- [ ] **Step 2: Lancer le test et vérifier qu'il échoue**

Run: `bin/rails test test/assets/design_tokens_test.rb`
Expected: FAIL. `primary` vaut `#e7c873` ; le bloc `.surface-dark` est introuvable ; `--fit-strong` et `--font-display` n'existent pas.

- [ ] **Step 3: Remplacer les valeurs dans `:root`**

Dans `app/assets/tailwind/application.css`, bloc `:root`, remplacer les lignes `--background` à `--sidebar-ring` puis les deux échelles (`--primary-50` à `--primary-900` et `--secondary-50` à `--secondary-900`). Les blocs `--primary-cle*` / `--secondary-cle*`, les polices, le rayon et les ombres restent identiques.

```css
  --background: #f7f3ec;
  --foreground: #171a2b;
  --card: #ffffff;
  --card-foreground: #171a2b;
  --popover: #ffffff;
  --popover-foreground: #171a2b;
  --primary: #b4472f;
  --primary-foreground: #ffffff;
  --secondary: #1e2a5a;
  --secondary-foreground: #ffffff;
  --muted: #1e2a5a;
  --muted-foreground: #ffffff;
  --accent: #1e2a5a;
  --accent-foreground: #ffffff;
  --highlight: #e8a33d;
  --highlight-foreground: #1e2a5a;
  --success: #2f7d5b;
  --warning: #8a5300;
  --destructive: #b42318;
  --destructive-foreground: #ffffff;
  --border: #e6e0d6;
  --input: #e6e0d6;
  --ring: #b4472f;
  --disc-d: #b4472f;
  --disc-i: #a86d14;
  --disc-s: #2f7d5b;
  --disc-c: #3f5ba9;
  --chart-1: #d3d7e3;
  --chart-2: #8791b0;
  --chart-3: #42507d;
  --chart-4: #1e2a5a;
  --chart-5: #b4472f;
  --sidebar: #ffffff;
  --sidebar-foreground: #171a2b;
  --sidebar-primary: #1e2a5a;
  --sidebar-primary-foreground: #ffffff;
  --sidebar-accent: #f7f3ec;
  --sidebar-accent-foreground: #1e2a5a;
  --sidebar-border: #e6e0d6;
  --sidebar-ring: #b4472f;
  /* Terre cuite : couleur d'action */
  --primary-50: #fdf5f3;
  --primary-100: #f9e9e4;
  --primary-200: #f3d2ca;
  --primary-300: #e9b2a5;
  --primary-400: #d98a77;
  --primary-500: #b4472f;
  --primary-600: #9a3b26;
  --primary-700: #7f3020;
  --primary-800: #63261a;
  --primary-900: #4a1d14;

  /* Indigo : couleur de marque */
  --secondary-50: #f6f7f9;
  --secondary-100: #ebedf2;
  --secondary-200: #d3d7e3;
  --secondary-300: #b3bace;
  --secondary-400: #8791b0;
  --secondary-500: #606d94;
  --secondary-600: #42507d;
  --secondary-700: #2b396b;
  --secondary-800: #1e2a5a;
  --secondary-900: #0f1846;
```

- [ ] **Step 4: Ajouter la portée `.surface-dark`**

Juste avant le bloc `.dark {`, ajouter :

```css
/* Fonds indigo : la terre cuite n'y est pas lisible (2,5:1), l'accent passe à l'ocre. */
.surface-dark {
  --primary: var(--highlight);
  --primary-foreground: var(--secondary);
}
```

- [ ] **Step 5: Exposer les nouveaux tokens dans `@theme inline`**

Après la ligne `--color-destructive-foreground: var(--destructive-foreground);`, ajouter :

```css
  --color-highlight: var(--highlight);
  --color-highlight-foreground: var(--highlight-foreground);
  --color-success: var(--success);
  --color-warning: var(--warning);
  --color-disc-d: var(--disc-d);
  --color-disc-i: var(--disc-i);
  --color-disc-s: var(--disc-s);
  --color-disc-c: var(--disc-c);
```

- [ ] **Step 6: Lancer le test et vérifier qu'il passe**

Run: `bin/rails test test/assets/design_tokens_test.rb`
Expected: les 5 premiers tests passent ; les 2 derniers (niveaux, polices) échouent encore jusqu'aux Steps 7 et 8.

- [ ] **Step 7: Polices Space Grotesk et Inter**

Dans `app/views/layouts/application.html.erb`, juste après la ligne `<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>`, ajouter :

```erb
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Space+Grotesk:wght@500;600;700&display=swap" rel="stylesheet">
```

Ajouter la même ligne dans `app/views/layouts/admin.html.erb` et `app/views/layouts/auth.html.erb`, juste avant leur lien `Material+Icons`.

Dans `app/assets/tailwind/application.css`, bloc `:root` (ligne 89), remplacer `--font-sans: Ubuntu Condensed, ui-sans-serif, sans-serif, system-ui;` par :

```css
  --font-sans: "Inter", ui-sans-serif, sans-serif, system-ui;
  --font-display: "Space Grotesk", "Inter", ui-sans-serif, sans-serif;
```

Ne pas toucher à la ligne `--font-sans: Roboto…` du bloc `.dark` (hors périmètre). Dans `@theme inline`, sous `--font-sans: var(--font-sans);`, ajouter `--font-display: var(--font-display);`. À la fin du fichier, ajouter :

```css
@layer base {
  h1, h2, h3 { font-family: var(--font-display); }
}
```

Vérifier que la portée CLE garde sa police : `grep -n "font" app/views/home/cle.html.erb app/views/shared/_cle_header.html.erb`. Si ces vues n'en fixent pas, ajouter `font-family: "Ubuntu Condensed", sans-serif;` au bloc `.primary-cle`.

- [ ] **Step 8: Tokens des badges de niveau**

Dans `:root`, après `--disc-c: #3f5ba9;`, ajouter :

```css
  --fit-strong: #1f5a41;
  --fit-strong-bg: #e3f1ea;
  --fit-good: #2b396b;
  --fit-good-bg: #ebedf2;
  --fit-explore: #8a5300;
  --fit-explore-bg: #fbefd9;
```

Dans `@theme inline`, après `--color-disc-c: var(--disc-c);`, ajouter :

```css
  --color-fit-strong: var(--fit-strong);
  --color-fit-strong-bg: var(--fit-strong-bg);
  --color-fit-good: var(--fit-good);
  --color-fit-good-bg: var(--fit-good-bg);
  --color-fit-explore: var(--fit-explore);
  --color-fit-explore-bg: var(--fit-explore-bg);
```

Run: `bin/rails test test/assets/design_tokens_test.rb`
Expected: PASS, 7 tests, 0 failures.

- [ ] **Step 9: Recompiler Tailwind et vérifier que les classes existent**

Run: `bin/rails tailwindcss:build && grep -c "bg-highlight\|surface-dark" app/assets/builds/tailwind.css`
Expected: un nombre ≥ 1 pour `surface-dark`. `bg-highlight` n'apparaîtra qu'une fois utilisé dans une vue (Task 2).

- [ ] **Step 10: Commit** (sauté : voir Global Constraints)

---

### Task 2: Vues publiques et candidat

**Files:**
- Modify: `app/views/home/index.html.erb` (lignes 8, 44, 47, 59, 62, 126, 242, 262, 287, 306, 346, 349, 395, 408, 469, 472)
- Modify: `app/views/shared/_lp_header.html.erb:1`, `app/views/shared/_lp_footer.html.erb:2`
- Modify: `app/views/careers/index.html.erb:4`, `app/views/careers/index.html.erb:60`
- Modify: `app/views/users/sessions/new.html.erb:1`, `app/views/users/sessions/_verify_otp.html.erb:39`
- Modify: `app/views/legal/privacy.html.erb:7`, `app/views/legal/terms.html.erb:7`
- Modify: `app/views/layouts/error.html.erb:33`
- Modify: `app/views/diagnostics/results.html.erb` (lignes 71, 144, 153), `app/views/diagnostics/pay.html.erb` (ligne 49 + les 2 boutons `bg-primary`), `app/views/onboarding/show.html.erb` (bouton `bg-primary`)
- Modify: `app/assets/tailwind/assessment.css:38`
- Test: `test/assets/hardcoded_colors_test.rb`

**Interfaces:**
- Consumes: `bg-background`, `bg-highlight`, `text-highlight`, `.surface-dark` (Task 1).

- [ ] **Step 1: Écrire le test qui échoue**

```ruby
# test/assets/hardcoded_colors_test.rb
require "test_helper"

class HardcodedColorsTest < ActiveSupport::TestCase
  # Anciennes couleurs de la palette doré et vert, écrites en dur.
  RETIRED = %w[#e7c873 #1f4b43 #14302b #0d2420 #f7f3ec #fbfbfb #D4AF37
               rgba(31,75,67 rgba(231,200,115 rgba(231, 200, 115 rgba(31, 75, 67].freeze
  # CLE : hors périmètre. E-mails : couleurs inline obligatoires, traitées en Task 4.
  EXCLUDED = %w[home/cle.html.erb shared/_cle_header.html.erb layouts/mailer.html.erb
                user_mailer/otp_email.html.erb diagnostic_mailer/incomplete_reminder.html.erb].freeze

  test "aucune vue n'utilise une couleur de l'ancienne palette" do
    files = Dir[Rails.root.join("app/views/**/*.erb")].reject { |f| EXCLUDED.any? { |e| f.end_with?(e) } }
    files += [ Rails.root.join("app/assets/tailwind/assessment.css").to_s ]

    offenders = files.flat_map do |file|
      File.readlines(file).each_with_index.filter_map do |line, i|
        hit = RETIRED.find { |c| line.downcase.include?(c.downcase) }
        "#{file.sub("#{Rails.root}/", "")}:#{i + 1} (#{hit})" if hit
      end
    end

    assert_empty offenders, "Couleurs à remplacer :\n#{offenders.join("\n")}"
  end
end
```

`#f7f3ec` figure dans la liste : écrit en dur, le sable doit passer par `bg-background`, sans quoi il ne suit pas le thème.

- [ ] **Step 2: Lancer le test et vérifier qu'il échoue**

Run: `bin/rails test test/assets/hardcoded_colors_test.rb`
Expected: FAIL avec environ 20 lignes listées (`home/index.html.erb:8 (#f7f3ec)`, etc.).

- [ ] **Step 3: Remplacer les couleurs écrites en dur**

Appliquer exactement ce tableau :

| Avant | Après |
| --- | --- |
| `bg-[#f7f3ec]`, `bg-[#fbfbfb]`, `bg-[#fafafa]` | `bg-background` |
| `bg-[#0d2420]` | `bg-secondary-900` |
| `rgba(31,75,67,` (ombres) | `rgba(30,42,90,` |
| `rgba(231,200,115,` / `rgba(231, 200, 115,` (ombres) | `rgba(180,71,47,` / `rgba(180, 71, 47,` |
| `#e7c873` dans `radial-gradient` / `linear-gradient` (décor) | `var(--highlight)` |
| `hover:shadow-[0_20px_60px_rgba(23…` ligne 408 | conserver la forme, mettre `rgba(30,42,90,0.08)` |

- [ ] **Step 4: Appliquer `.surface-dark` aux fonds indigo**

Ajouter la classe `surface-dark` à chacun de ces conteneurs. Le texte `text-primary`, les bordures `border-primary` et les boutons `bg-primary` qu'ils contiennent passent alors automatiquement à l'ocre :

- `app/views/home/index.html.erb` : lignes 59, 126, 166, 218, 290, 321, 346, 434, 469
- `app/views/shared/_lp_footer.html.erb:2`
- `app/views/careers/index.html.erb:60`
- `app/views/diagnostics/results.html.erb` : lignes 71, 144, 153
- `app/views/diagnostics/pay.html.erb:49`

Exemple, `home/index.html.erb:59` :

```erb
<section id="market" class="surface-dark py-16 md:py-24 bg-secondary text-white relative overflow-hidden">
```

Ne pas l'ajouter dans `home/cle.html.erb` ni dans `shared/_cle_header.html.erb` (portée CLE).

Le **texte** de la page d'accueil (« 72/100 Score global », « Ton profil dominant », « 30 minutes »…) n'est pas traité ici : il dépend de la nouvelle méthode. Voir la Task 9 du plan `2026-12-15-methode-calcul-diagnostic.md`. Ici, on ne change que les couleurs.

- [ ] **Step 5: Corriger le texte posé sur la terre cuite**

Le doré portait du texte sombre ; la terre cuite porte du texte blanc. Lister les cas :

Run: `grep -rnE 'bg-primary[^-/][^"]*text-(secondary|gray-900|slate-900|black)|text-(secondary|gray-900|slate-900|black)[^"]*bg-primary[^-/]' app/views --include=*.erb | grep -v cle`

Dans chaque ligne trouvée (environ 6 : `diagnostics/pay.html.erb` ×2, `home/index.html.erb` ×2, `layouts/error.html.erb` ×1, `onboarding/show.html.erb` ×1), remplacer la classe `text-secondary…` / `text-gray-900` / `text-slate-900` / `text-black` par `text-primary-foreground`. Exception : si la ligne est dans un conteneur `surface-dark` (Step 4), garder `text-secondary`, qui est lisible sur l'ocre.

- [ ] **Step 6: Lancer les tests**

Run: `bin/rails test test/assets/`
Expected: PASS.

- [ ] **Step 7: Vérification visuelle**

Run: `bin/dev`, puis ouvrir et vérifier chaque page : `/`, `/careers`, `/users/sign_in`, `/conditions-generales`, `/onboarding`, un diagnostic aux étapes intérêts, DISC, compétences, validation, paiement et résultats, puis `/404`.
Pour chaque page, contrôler qu'aucun texte terre cuite ne repose sur l'indigo, qu'aucun texte ocre ne repose sur fond clair et que le texte des boutons est blanc sur la terre cuite. Comparer avec les maquettes Claude Design.

- [ ] **Step 8: Commit** (sauté)

---

### Task 3: Back-office

**Files:**
- Modify: `app/views/layouts/admin.html.erb` et les vues `app/views/admin/**` qui contiennent des fonds `bg-secondary` / `bg-secondary-900`

**Interfaces:**
- Consumes: `.surface-dark`, `bg-disc-*`, `bg-success`, `bg-warning` (Task 1).

- [ ] **Step 1: Lister les fonds indigo du back-office**

Run: `grep -rnE 'class="[^"]*bg-(secondary|secondary-800|secondary-900|sidebar-primary)[" ]' app/views/admin app/views/layouts/admin.html.erb`

- [ ] **Step 2: Ajouter `surface-dark` à chaque conteneur trouvé** (même règle que la Task 2, Step 4).

- [ ] **Step 3: Badges de statut des diagnostics**

Dans `app/views/admin/diagnostics/index.html.erb` et `show.html.erb`, les badges de statut utilisent ces classes : `in_progress` → `bg-secondary-100 text-secondary-800`, `pending_payment` → `bg-highlight/20 text-warning`, `paid` / `completed` → `bg-success/10 text-success`.

- [ ] **Step 4: Couleurs DISC dans `_score_overview.html.erb`**

Si la vue affiche les types D, I, S, C, colorer chaque pastille avec `bg-disc-d`, `bg-disc-i`, `bg-disc-s` ou `bg-disc-c`, avec un texte blanc.

- [ ] **Step 5: Lancer la suite admin**

Run: `bin/rails test test/controllers/admin`
Expected: PASS (aucun test ne dépend des classes CSS ; cette étape détecte une erreur ERB).

- [ ] **Step 6: Vérification visuelle** de `/admin`, `/admin/diagnostics` et d'une fiche diagnostic.

- [ ] **Step 7: Commit** (sauté)

---

### Task 4: E-mails

**Files:**
- Modify: `app/views/layouts/mailer.html.erb`, `app/views/user_mailer/otp_email.html.erb`, `app/views/diagnostic_mailer/incomplete_reminder.html.erb`
- Test: `test/mailers/user_mailer_test.rb`

Les e-mails n'utilisent pas le CSS : les couleurs y restent écrites en dur, dans des styles inline.

- [ ] **Step 1: Écrire le test qui échoue** (à ajouter dans `test/mailers/user_mailer_test.rb`)

```ruby
  test "l'e-mail OTP utilise la palette indigo" do
    user = User.create!(email: "palette#{SecureRandom.hex(3)}@test.com", password: "password123")
    user.generate_otp!
    mail = UserMailer.with(user: user).otp_email
    html = mail.html_part ? mail.html_part.body.decoded : mail.body.decoded
    assert_includes html, "#1e2a5a"
    assert_not_includes html.downcase, "#d4af37"
  end

  test "aucun e-mail n'utilise l'ancienne palette" do
    %w[layouts/mailer.html.erb user_mailer/otp_email.html.erb diagnostic_mailer/incomplete_reminder.html.erb].each do |path|
      html = Rails.root.join("app/views", path).read.downcase
      %w[#d4af37 #111827 #f3f4f6].each { |old| assert_not_includes html, old, "#{path} contient #{old}" }
    end
  end
```

- [ ] **Step 2: Lancer le test et vérifier qu'il échoue**

Run: `bin/rails test test/mailers/user_mailer_test.rb`
Expected: FAIL, `#1e2a5a` est absent.

- [ ] **Step 3: Remplacer les couleurs des 3 fichiers**

| Avant | Après | Usage |
| --- | --- | --- |
| `#f3f4f6` (fond de page, bordures) | `#f7f3ec` | sable |
| `#111827` (titres, logo, code OTP) | `#1e2a5a` | indigo |
| `#4b5563` (texte courant) | `#3b4256` | gris indigo, 9,6:1 sur blanc |
| `#6b7280`, `#9ca3af` (texte secondaire) | `#5b6475` | 5,96:1 sur blanc |
| `#f9fafb` (pied, encadré OTP) | `#fbf9f5` | sable clair |
| `#e5e7eb` (bordure) | `#e6e0d6` | |
| `#D4AF37` (bouton) | `#b4472f`, texte `#ffffff` conservé | terre cuite, 5,41:1 |

Dans `layouts/mailer.html.erb:18`, le point après « Insertrix » devient `#b4472f`.

- [ ] **Step 4: Lancer le test**

Run: `bin/rails test test/mailers`
Expected: PASS.

- [ ] **Step 5: Vérification visuelle** par les aperçus : `/rails/mailers/user_mailer/otp_email` (et ceux du mailer de relance s'ils existent dans `test/mailers/previews`).

- [ ] **Step 6: Commit** (sauté)

---

### Task 5: Rapport PDF

**Files:**
- Modify: `app/services/diagnostics/generate_pdf_service.rb` (lignes 9-15 et chaque `fill_color` / `stroke_color` listé ci-dessous)
- Test: `test/services/diagnostics/generate_pdf_service_test.rb`

- [ ] **Step 1: Écrire le test qui échoue** (à ajouter à la fin de la classe de test)

```ruby
  test "la palette du PDF suit les tokens du site" do
    css = Rails.root.join("app/assets/tailwind/application.css").read
    root = css[/^:root\s*\{(.*?)^\}/m, 1]
    token = ->(name) { root[/--#{name}:\s*#([0-9a-fA-F]{6})\s*;/, 1].upcase }

    assert_equal token.("primary"),    Diagnostics::GeneratePdfService::ACCENT
    assert_equal token.("highlight"),  Diagnostics::GeneratePdfService::HIGHLIGHT
    assert_equal token.("secondary"),  Diagnostics::GeneratePdfService::BRAND
    assert_equal token.("background"), Diagnostics::GeneratePdfService::BG_LIGHT
  end
```

- [ ] **Step 2: Lancer le test et vérifier qu'il échoue**

Run: `bin/rails test test/services/diagnostics/generate_pdf_service_test.rb`
Expected: FAIL, `uninitialized constant ... ACCENT`.

- [ ] **Step 3: Remplacer les constantes (lignes 9-15)**

```ruby
    ACCENT     = "B4472F" # Terre cuite : texte d'accent sur fond clair
    HIGHLIGHT  = "E8A33D" # Ocre : accent sur fond indigo, encarts
    BRAND      = "1E2A5A" # Indigo : marque, titres, cartes sombres
    BRAND_DARK = "0F1846"
    TEXT_DARK  = "171A2B"
    TEXT_GRAY  = "5B6475"
    BG_LIGHT   = "F7F3EC" # Sable
    WHITE      = "FFFFFF"
```

- [ ] **Step 4: Remplacer les usages, selon le fond**

`GOLD` disparaît. Selon que le texte est posé sur un fond clair ou indigo :

| Ligne | Contexte | Avant | Après |
| --- | --- | --- | --- |
| 60, 67, 104, 116, 155, 177, 187, 203, 213, 234 | marque | `SECONDARY` | `BRAND` |
| 62 | texte sur pastille indigo | `GOLD` | `HIGHLIGHT` |
| 69 | « STRATÉGIQUE » sur sable | `GOLD` | `ACCENT` |
| 121, 134 | texte sur carte indigo | `GOLD` | `HIGHLIGHT` |
| 198 | fond de l'encart « Axes » (texte indigo dessus) | `GOLD` | `HIGHLIGHT` |
| 210 | `"FDE68A"` (ocre clair) | `"FDE68A"` | `"F8E3BF"` |
| 231 | « PREMIÈRE ACTION RECOMMANDÉE » sur fond clair | `GOLD` | `ACCENT` |
| 95-96 | carte mise en avant | `"FFFBEB"` / `"FEF3C7"` | `"FDF5F3"` / `"F3D2CA"` |
| 101, 104 | texte de la carte mise en avant | `"D97706"` / `"78350F"` | `ACCENT` / `"4A1D14"` |
| 127 | texte secondaire sur indigo | `"D1D5DB"` | `"D3D7E3"` |
| 147, 172 | bordures | `"E5E7EB"` | `"E6E0D6"` |
| 184 | fond de puce | `"F9FAFB"` | `"FBF9F5"` |

Run ensuite : `grep -n "GOLD\|SECONDARY\b\|SECONDARY_DARK" app/services/diagnostics/generate_pdf_service.rb`
Expected: aucune ligne.

- [ ] **Step 5: Lancer les tests**

Run: `bin/rails test test/services/diagnostics/generate_pdf_service_test.rb`
Expected: PASS.

- [ ] **Step 6: Vérification visuelle**

Run: `bin/rails runner 'd = Diagnostic.where.not(primary_career_id: nil).last; Diagnostics::GeneratePdfService.call(d); File.binwrite("tmp/rapport.pdf", d.reload.pdf_report.download)' && open tmp/rapport.pdf`
Comparer avec la maquette Claude Design du rapport.

- [ ] **Step 7: Commit** (sauté)

---

### Task 6: Vérification finale

- [ ] **Step 1: Suite complète**

Run: `bin/rails test`
Expected: PASS, aucun nouvel échec par rapport à `main`.

- [ ] **Step 2: Résidus de l'ancienne palette**

Run: `grep -rniE "e7c873|1f4b43|14302b|0d2420|d4af37" app --include=*.erb --include=*.css --include=*.rb | grep -v cle`
Expected: résultat vide.

- [ ] **Step 3: Logos et images**

Lister `app/assets/images` et `public/` (icônes, favicon, images d'aperçu). Signaler à l'utilisateur ceux qui portent l'ancien doré ou l'ancien vert : ce sont des fichiers graphiques, à refaire côté design.

- [ ] **Step 4: Demander à l'utilisateur s'il veut committer, et comment** (CLAUDE.md).
