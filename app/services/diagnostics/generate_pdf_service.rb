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

    # Text colour of each fit level on a light background (fit-* tokens).
    FIT_TEXT = { "tres_forte" => "1F5A41", "forte" => "2B396B", "a_explorer" => "8A5300" }.freeze
    BORDER   = "E6E0D6"
    MUTED    = "D3D7E3" # secondary-200: secondary text on indigo

    def build(pdf)
      header(pdf)
      pdf.move_down 14

      profile_row(pdf)
      other_tracks_row(pdf)
      pdf.move_down 14

      details_row(pdf)
      pdf.move_down 18

      quote_section(pdf)
      disclaimer(pdf)
    end

    def header(pdf)
      top = pdf.cursor

      # Badge
      pdf.fill_color BRAND
      pdf.fill_rounded_rectangle [ 0, top ], 130, 20, 10
      pdf.fill_color HIGHLIGHT
      pdf.text_box t("badge"), at: [ 0, top ], width: 130, height: 20, align: :center, valign: :center, size: 7, style: :bold

      # Logo
      pdf.formatted_text_box [ { text: "Insertrix", color: BRAND }, { text: ".", color: ACCENT } ],
                             at: [ pdf.bounds.width - 120, top ], width: 120, height: 20, align: :right, valign: :center, size: 15, style: :bold
      pdf.move_down 25

      # Title
      pdf.fill_color BRAND
      pdf.text t("title_line1"), size: 32, style: :bold, leading: -5
      pdf.fill_color ACCENT
      pdf.text t("title_line2"), size: 32, style: :bold

      pdf.fill_color TEXT_GRAY
      pdf.text t("issued_on", date: (@d.completed_at || Time.current).strftime("%d.%m.%Y")), size: 9, style: :bold

      pdf.move_down 16

      # Mini bento info
      y_mini = pdf.cursor
      width_mini = (pdf.bounds.width / 4) - 8

      [
        [ t("participant"), "#{@user.first_name} #{@user.last_name}" ],
        [ t("location"), [ @user.city, @user.country ].filter_map(&:presence).join(", ") ],
        [ t("diploma"), @user.diploma.to_s ],
        [ t("status"), @user.employment_status.to_s, true ]
      ].each_with_index do |(label, value, highlight), i|
        pdf.bounding_box([ i * (width_mini + 10), y_mini ], width: width_mini, height: 45) do
          participant_mini_card(pdf, label, value, highlight: highlight)
        end
      end
      pdf.move_down 6
    end

    def participant_mini_card(pdf, label, value, highlight: false)
      pdf.fill_color highlight ? "FDF5F3" : WHITE
      pdf.stroke_color highlight ? "F3D2CA" : BORDER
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
      height = 200

      # Main career card
      pdf.bounding_box([ 0, y_start ], width: width_main, height: height) do
        pdf.fill_color BRAND
        pdf.fill_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 20
        inner = width_main - 50
        level = @results.fit_level_for(@results.primary)

        pdf.bounding_box([ 25, pdf.bounds.top - 22 ], width: inner, height: height - 44) do
          pdf.fill_color HIGHLIGHT
          pdf.text_box I18n.t("diagnostics.results.pdf_primary"), at: [ 0, pdf.cursor ], width: inner / 2, height: 12, size: 8, style: :bold, character_spacing: 1
          if level
            pdf.text_box I18n.t("diagnostics.results.pdf_fit", level: Diagnostics::FitLevel.label(level).upcase),
                         at: [ inner / 2, pdf.cursor ], width: inner / 2, height: 12, size: 8, style: :bold, character_spacing: 1, align: :right
          end
          pdf.move_down 18
          pdf.fill_color WHITE
          pdf.text_box @results.primary_name.upcase, at: [ 0, pdf.cursor ], width: inner, height: 52, size: 21, style: :bold, leading: -2, overflow: :shrink_to_fit
          pdf.move_down 56
          pdf.fill_color MUTED
          pdf.text_box @results.primary_description, at: [ 0, pdf.cursor ], width: inner, height: 34, size: 8.5, leading: 2, overflow: :shrink_to_fit

          # Bottom of the card: levels, separator, sectors
          if level
            pdf.formatted_text_box sub_levels_fragments(@results.sub_levels_for(@results.primary), MUTED, WHITE),
                                   at: [ 0, 50 ], width: inner, height: 12, size: 8, overflow: :shrink_to_fit
          end
          pdf.stroke_color "3B4778"
          pdf.stroke_horizontal_line 0, inner, at: 34
          if @results.sectors.any?
            pdf.fill_color MUTED
            pdf.text_box t("sectors"), at: [ 0, 26 ], width: inner, height: 10, size: 7, style: :bold, character_spacing: 1
            pdf.fill_color HIGHLIGHT
            pdf.text_box @results.sectors.join(" · ").upcase, at: [ 0, 13 ], width: inner, height: 12, size: 8.5, style: :bold, overflow: :shrink_to_fit
          end
        end
      end

      # Complementary career card
      pdf.bounding_box([ width_main + 20, y_start ], width: width_side, height: height) do
        pdf.fill_color WHITE
        pdf.stroke_color BORDER
        pdf.fill_and_stroke_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 20
        inner = width_side - 40
        level = @results.fit_level_for(@results.secondary)

        pdf.bounding_box([ 20, pdf.bounds.top - 22 ], width: inner, height: height - 44) do
          pdf.fill_color TEXT_GRAY
          pdf.text "#{I18n.t('diagnostics.results.pdf_secondary')}#{' ·' if level}", size: 7, style: :bold, character_spacing: 1
          if level
            pdf.fill_color FIT_TEXT.fetch(level)
            pdf.text I18n.t("diagnostics.results.pdf_fit", level: Diagnostics::FitLevel.label(level).upcase), size: 7, style: :bold, character_spacing: 1
          end
          pdf.move_down 10
          pdf.fill_color BRAND
          pdf.text_box @results.secondary_name.upcase, at: [ 0, pdf.cursor ], width: inner, height: 42, size: 15, style: :bold, leading: -1, overflow: :shrink_to_fit
          pdf.move_down 46
          pdf.fill_color TEXT_GRAY
          pdf.text_box @results.secondary_description, at: [ 0, pdf.cursor ], width: inner, height: 50, size: 8, leading: 2, overflow: :shrink_to_fit

          if level
            subs = @results.sub_levels_for(@results.secondary)
            subs = subs.each_with_index.map { |sub, i| i.zero? ? sub.merge(label: t("affinity_short")) : sub }
            pdf.formatted_text_box sub_levels_fragments(subs, TEXT_GRAY, BRAND),
                                   at: [ 0, 24 ], width: inner, height: 24, size: 7.5, overflow: :shrink_to_fit
          end
        end
      end
      pdf.move_down 14
    end

    # "Label : value · Label : value", values in bold. Built as fragments, so career data is never parsed as markup.
    def sub_levels_fragments(subs, label_color, value_color)
      subs.each_with_index.flat_map do |sub, i|
        [
          ({ text: " · ", color: label_color } if i.positive?),
          { text: "#{sub[:label]} : ", color: label_color },
          { text: sub[:text].downcase, color: value_color, styles: [ :bold ] }
        ].compact
      end
    end

    def other_tracks_row(pdf)
      tracks = @results.other_tracks
      return if tracks.empty?

      fragments = [ { text: "#{I18n.t('diagnostics.results.pdf_other_tracks')}    ", color: TEXT_GRAY, styles: [ :bold ], size: 7, character_spacing: 1 } ]
      tracks.each_with_index do |track, i|
        fragments << { text: "     " } if i.positive?
        fragments << { text: track[:career].title, color: BRAND, styles: [ :bold ] }
        next unless track[:level]

        level_text = Diagnostics::FitLevel.label(track[:level]).downcase
        level_text += ", #{I18n.t('diagnostics.fit_levels.skills_to_develop').downcase}" if track[:level] == "forte"
        # Non-breaking spaces keep a level such as "à explorer" on one line.
        fragments << { text: " · #{level_text.tr(' ', "\u00A0")}", color: track[:level] == "a_explorer" ? FIT_TEXT["a_explorer"] : TEXT_GRAY }
      end

      inner = pdf.bounds.width - 40
      text_height = pdf.height_of_formatted(fragments, width: inner, size: 9, leading: 4)
      box_height = text_height + 24
      top = pdf.cursor
      pdf.fill_color WHITE
      pdf.stroke_color BORDER
      pdf.fill_and_stroke_rounded_rectangle [ 0, top ], pdf.bounds.width, box_height, 14
      pdf.formatted_text_box fragments, at: [ 20, top - 12 ], width: inner, height: text_height + 2, size: 9, leading: 4
      pdf.move_down box_height
    end

    def details_row(pdf)
      y_start = pdf.cursor
      width = (pdf.bounds.width / 2) - 10
      height = 150

      # Strengths
      pdf.bounding_box([ 0, y_start ], width: width, height: height) do
        pdf.fill_color WHITE
        pdf.stroke_color BORDER
        pdf.fill_and_stroke_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 20

        pdf.indent(20) do
          pdf.move_down 15
          pdf.fill_color BRAND
          pdf.text t("forces_title"), size: 13, style: :bold
          pdf.move_down 12

          forces = @results.key_skills.first(4)
          forces = [ t("forces_empty") ] if forces.empty?
          forces.each do |force|
            pdf.fill_color "FBF9F5"
            pdf.fill_rounded_rectangle [ 0, pdf.cursor ], width - 40, 22, 5
            pdf.fill_color BRAND
            pdf.text_box "• #{force.upcase}", at: [ 10, pdf.cursor ], width: width - 60, height: 22, size: 7, style: :bold, valign: :center, overflow: :shrink_to_fit
            pdf.move_down 27
          end
        end
      end

      # Development paths
      pdf.bounding_box([ width + 20, y_start ], width: width, height: height) do
        pdf.fill_color HIGHLIGHT
        pdf.fill_rounded_rectangle [ 0, pdf.bounds.top ], pdf.bounds.width, pdf.bounds.height, 20

        pdf.indent(20) do
          pdf.move_down 15
          pdf.fill_color BRAND
          pdf.text t("axes_title"), size: 13, style: :bold
          pdf.move_down 12

          axes = @results.development_axes.first(3)
          axes = [ t("axes_empty") ] if axes.empty?
          axes.each do |axe|
            pdf.fill_color "F8E3BF" # Light ochre
            pdf.fill_rounded_rectangle [ 0, pdf.cursor ], width - 40, 28, 8
            pdf.bounding_box([ 10, pdf.cursor - 6 ], width: width - 60, height: 18) do
              pdf.fill_color BRAND
              pdf.text_box axe.upcase, at: [ 0, pdf.bounds.top ], width: width - 60, height: 18, size: 7, style: :bold, valign: :center, overflow: :shrink_to_fit
            end
            pdf.move_down 10
          end
        end
      end
    end

    def quote_section(pdf)
      pdf.stroke_color "D1D5DB"
      pdf.stroke_horizontal_line 0, pdf.bounds.width, at: pdf.cursor
      pdf.move_down 16

      return unless @results.first_action

      pdf.fill_color ACCENT
      pdf.text t("first_action"), size: 8, style: :bold, align: :center, character_spacing: 1
      pdf.move_down 6
      pdf.fill_color BRAND
      pdf.text_box @results.first_action, at: [ 0, pdf.cursor ], width: pdf.bounds.width, height: 34, size: 13, style: :bold, align: :center, overflow: :shrink_to_fit
      pdf.move_down 36
    end

    def disclaimer(pdf)
      pdf.move_down 10
      pdf.fill_color TEXT_GRAY
      [ @results.disclaimer, t("ranking_note"), "Insertrix · #{I18n.t('diagnostics.new.title')}" ].each do |line|
        pdf.text line, size: 7, align: :center, leading: 2
      end
    end

    def t(key, **options)
      I18n.t("diagnostics.pdf.#{key}", **options)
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
