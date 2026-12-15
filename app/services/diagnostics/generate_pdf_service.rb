# app/services/diagnostics/generate_pdf_service.rb
require "prawn"

Prawn::Fonts::AFM.hide_m17n_warning = true

module Diagnostics
  class GeneratePdfService
    # Colours matching the site palette (app/assets/tailwind/application.css)
    ACCENT     = "B4472F" # Terracotta: accent text on light backgrounds
    HIGHLIGHT  = "E8A33D" # Ochre: accent on indigo backgrounds, call-outs
    BRAND      = "1E2A5A" # Indigo: brand, headings, dark cards
    BRAND_DARK = "0F1846"
    TEXT_DARK  = "171A2B"
    TEXT_GRAY  = "5B6475"
    BG_LIGHT   = "F7F3EC" # Sand
    WHITE      = "FFFFFF"

    def self.call(diagnostic)
      new(diagnostic).call
    end

    def initialize(diagnostic)
      @d       = diagnostic
      @primary = diagnostic.primary_career
      @second  = diagnostic.complementary_career
      @user    = diagnostic.user
      @results = ResultsPresenter.new(diagnostic)
    end

    def call
      # Use A4, no margins (we handle inner padding)
      pdf = Prawn::Document.new(page_size: "A4", margin: [ 40, 40 ])

      # Background color for the whole page
      pdf.canvas do
        pdf.fill_color BG_LIGHT
        pdf.fill_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height
      end

      build(pdf)
      attach(pdf.render)
    end

    private

    def build(pdf)
      header(pdf)
      pdf.move_down 15

      profile_row(pdf)
      pdf.move_down 15

      details_row(pdf)
      other_tracks_row(pdf)
      pdf.move_down 30

      quote_section(pdf)
      disclaimer(pdf)
    end

    def header(pdf)
      # Badge
      pdf.fill_color BRAND
      pdf.fill_rounded_rectangle [ 0, pdf.cursor ], 130, 20, 10
      pdf.fill_color HIGHLIGHT
      pdf.text_box "RAPPORT DE DIAGNOSTIC", at: [ 0, pdf.cursor ], width: 130, height: 20, align: :center, valign: :center, size: 7, style: :bold
      pdf.move_down 25

      # Title
      pdf.fill_color BRAND
      pdf.text "REPOSITIONNEMENT", size: 32, style: :bold, leading: -5
      pdf.fill_color ACCENT
      pdf.text "STRATÉGIQUE", size: 32, style: :bold

      pdf.fill_color TEXT_GRAY
      pdf.text "ÉMIS LE #{@d.completed_at&.strftime("%d.%m.%Y") || Date.current.strftime("%d.%m.%Y")}", size: 9, style: :bold

      pdf.move_down 20

      # Mini bento info
      y_mini = pdf.cursor
      width_mini = (pdf.bounds.width / 4) - 8

      [
        [ "PARTICIPANT", "#{@user.first_name} #{@user.last_name}" ],
        [ "LOCALISATION", "#{@user.city}, #{@user.country}" ],
        [ "DIPLÔME", @user.diploma.to_s ],
        [ "STATUT", @user.employment_status.to_s, true ]
      ].each_with_index do |(label, value, highlight), i|
        pdf.bounding_box([ i * (width_mini + 10), y_mini ], width: width_mini, height: 45) do
          participant_mini_card(pdf, label, value, highlight: highlight)
        end
      end
      pdf.move_down 10
    end

    def participant_mini_card(pdf, label, value, highlight: false)
      pdf.fill_color highlight ? "FDF5F3" : WHITE
      pdf.stroke_color highlight ? "F3D2CA" : "E6E0D6"
      pdf.fill_and_stroke_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 10

      pdf.indent(10) do
        pdf.move_down 10
        pdf.fill_color highlight ? ACCENT : TEXT_GRAY
        pdf.text label, size: 6, style: :bold
        pdf.move_down 2
        pdf.fill_color highlight ? "4A1D14" : BRAND
        pdf.text value.to_s, size: 9, style: :bold, overflow: :shrink_to_fit
      end
    end

    def profile_row(pdf)
      y_start = pdf.cursor
      width_main = (pdf.bounds.width * 0.65) - 10
      width_side = (pdf.bounds.width * 0.35) - 10

      # Dominant Card
      pdf.bounding_box([ 0, y_start ], width: width_main, height: 200) do
        pdf.fill_color BRAND
        pdf.fill_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 20

        pdf.indent(25) do
          pdf.move_down 25
          pdf.fill_color HIGHLIGHT
          level = @results.fit_level_for(@results.primary)
          pdf.text [ I18n.t("diagnostics.results.pdf_primary"), (level && I18n.t("diagnostics.results.pdf_fit", level: Diagnostics::FitLevel.label(level).upcase)) ].compact.join(" · "),
                   size: 8, style: :bold, character_spacing: 1
          if level
            pdf.move_down 4
            pdf.fill_color "D3D7E3"
            pdf.text @results.sub_levels_for(@results.primary).map { |sub| "#{sub[:label]} : #{sub[:text].downcase}" }.join(" · "), size: 8
          end
          pdf.move_down(level ? 8 : 15)
          pdf.fill_color WHITE
          pdf.text_box @results.primary_name.upcase, at: [ 0, pdf.cursor ], width: width_main - 50, height: 55, size: 24, style: :bold, leading: -2, overflow: :shrink_to_fit
          pdf.move_down 60
          pdf.fill_color "D3D7E3"
          pdf.text_box @results.primary_description, at: [ 0, pdf.cursor ], width: width_main - 50, height: 65, size: 9, leading: 4, overflow: :shrink_to_fit
        end

        # Decorative tag footer
        pdf.bounding_box([ 25, 40 ], width: pdf.bounds.width - 50) do
          if @results.sectors.any?
            pdf.fill_color HIGHLIGHT
            pdf.text "SECTEURS ASSOCIÉS", size: 7, style: :bold
            pdf.move_down 5
            pdf.fill_color WHITE
            pdf.text @results.sectors.join(" • ").upcase, size: 8, style: :bold, overflow: :shrink_to_fit
          end
        end
      end

      # Secondary Card
      pdf.bounding_box([ width_main + 20, y_start ], width: width_side, height: 200) do
        pdf.fill_color WHITE
        pdf.fill_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 20
        pdf.stroke_color "E6E0D6"
        pdf.stroke_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 20

        pdf.indent(20) do
          pdf.move_down 20
          pdf.fill_color TEXT_GRAY
          level = @results.fit_level_for(@results.secondary)
          pdf.text [ I18n.t("diagnostics.results.pdf_secondary"), (level && I18n.t("diagnostics.results.pdf_fit", level: Diagnostics::FitLevel.label(level).upcase)) ].compact.join(" · "),
                   size: 7, style: :bold, character_spacing: 1
          pdf.move_down 30
          pdf.fill_color BRAND
          pdf.text_box @results.secondary_name.upcase, at: [ 0, pdf.cursor ], width: width_side - 40, height: 45, size: 18, style: :bold, leading: -1, overflow: :shrink_to_fit
          pdf.move_down 50
          pdf.fill_color TEXT_GRAY
          pdf.text_box @results.secondary_description, at: [ 0, pdf.cursor ], width: width_side - 40, height: 70, size: 8, overflow: :shrink_to_fit
        end
      end
    end

    def details_row(pdf)
      y_start = pdf.cursor
      width = (pdf.bounds.width / 2) - 10

      # Forces
      pdf.bounding_box([ 0, y_start ], width: width, height: 165) do
        pdf.fill_color WHITE
        pdf.fill_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 20
        pdf.stroke_color "E6E0D6"
        pdf.stroke_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 20

        pdf.indent(20) do
          pdf.move_down 15
          pdf.fill_color BRAND
          pdf.text "FORCES PRINCIPALES", size: 14, style: :bold
          pdf.move_down 15

          forces = @results.key_skills.first(4)
          forces = [ "Aucune compétence clé renseignée" ] if forces.empty?
          forces.each do |force|
            pdf.fill_color "FBF9F5"
            pdf.fill_rounded_rectangle [ 0, pdf.cursor ], width - 40, 22, 5
            pdf.indent(10) do
              pdf.fill_color BRAND
              pdf.move_down 7
              pdf.text "• #{force.upcase}", size: 7, style: :bold
            end
            pdf.move_down 4
          end
        end
      end

      # Axes
      pdf.bounding_box([ width + 20, y_start ], width: width, height: 165) do
        pdf.fill_color HIGHLIGHT
        pdf.fill_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 20

        pdf.indent(20) do
          pdf.move_down 15
          pdf.fill_color BRAND
          pdf.text "AXES DE DÉVELOPPEMENT", size: 13, style: :bold
          pdf.move_down 15

          axes = @results.development_axes.first(3)
          axes = [ "Aucun axe renseigné" ] if axes.empty?
          axes.each do |axe|
            pdf.fill_color "F8E3BF" # Light ochre
            pdf.fill_rounded_rectangle [ 0, pdf.cursor ], width - 40, 30, 8
            pdf.indent(10) do
              pdf.fill_color BRAND
              pdf.move_down 10
              pdf.text axe.upcase, size: 7, style: :bold
            end
            pdf.move_down 8
          end
        end
      end
    end

    def quote_section(pdf)
      pdf.move_down 15
      pdf.fill_color "D1D5DB"
      pdf.stroke_horizontal_line 0, pdf.bounds.width, at: pdf.cursor
      pdf.move_down 20

      return unless @results.first_action

      pdf.fill_color ACCENT
      pdf.text "PREMIÈRE ACTION RECOMMANDÉE", size: 8, style: :bold, align: :center
      pdf.move_down 8
      pdf.fill_color BRAND
      pdf.text @results.first_action, size: 13, style: :bold, align: :center, overflow: :shrink_to_fit
    end

    def other_tracks_row(pdf)
      tracks = @results.other_tracks
      return if tracks.empty?

      pdf.move_down 20
      pdf.fill_color TEXT_GRAY
      pdf.text I18n.t("diagnostics.results.pdf_other_tracks"), size: 8, style: :bold, character_spacing: 1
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

    def attach(pdf_string)
      @d.pdf_report.attach(
        io:           StringIO.new(pdf_string),
        filename:     "diagnostic-#{@d.id}.pdf",
        content_type: "application/pdf"
      )
    end
  end
end
