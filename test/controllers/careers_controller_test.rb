require "test_helper"

class CareersControllerTest < ActionDispatch::IntegrationTest
  setup do
    Career.delete_all
    @career_a = Career.create!(
      title: "Analyste des usages",
      description: "Transforme des observations qualitatives en recommandations concrètes.",
      sector: "Études et conseil",
      status: :published,
      academic_field_slug: "socio",
      disc_types: %w[C S]
    )
    @career_b = Career.create!(
      title: "Chargé de communication",
      description: "Conçoit des messages clairs pour différents publics.",
      sector: "Communication",
      status: :published,
      academic_field_slug: "langues",
      disc_types: %w[I]
    )
    Career.create!(title: "Métier en brouillon", status: :draft, academic_field_slug: "geo")
  end

  test "GET index follows the Claude Design careers mockup" do
    get careers_path

    assert_response :success
    assert_select "header[data-controller='mobile-menu']", count: 1
    assert_select "header nav a[aria-current='page']", text: "Carrières", minimum: 1
    assert_select "section#careers h1", text: "Exemples de métiers accessibles après repositionnement"
    assert_select "section#careers article[data-career-card]", count: 2
    assert_select "section#careers article h2", text: @career_a.title
    assert_select "section#careers article span", text: "Sociologie"
    assert_select "section#careers article span.bg-disc-c[title='Consciencieux']", count: 1
    assert_select "section#careers article span.bg-disc-i[title='Influent']", count: 1
    assert_select "a.lp-action-highlight[href*='/users/sign_in'][href*='redirect_to']", text: "Faire mon diagnostic"
    assert_select "section#careers [data-home-motion-target='group'].is-visible [data-motion-item]", count: 2
  end

  test "GET index offers only the fields that have published careers" do
    get careers_path

    assert_select "nav[aria-label='Filtrer par filière'] a", count: 3
    assert_select "nav[aria-label='Filtrer par filière'] a[aria-current='page']", text: "Toutes les filières"
    assert_select "nav[aria-label='Filtrer par filière'] a", text: "Géographie & territoires", count: 0
  end

  test "GET index filters careers by field" do
    get careers_path(field: "langues")

    assert_select "section#careers article[data-career-card]", count: 1
    assert_select "section#careers article h2", text: @career_b.title
    assert_select "nav[aria-label='Filtrer par filière'] a[aria-current='page']", text: "Langues"
  end

  test "GET index ignores an unknown or unpublished field" do
    get careers_path(field: "geo")
    assert_select "section#careers article[data-career-card]", count: 2

    get careers_path(field: [ "langues" ])
    assert_response :success
    assert_select "section#careers article[data-career-card]", count: 2
  end
end
