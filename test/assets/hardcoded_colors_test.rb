require "test_helper"

class HardcodedColorsTest < ActiveSupport::TestCase
  # Colours of the retired gold and green palette, written inline.
  RETIRED = [ "#e7c873", "#1f4b43", "#14302b", "#0d2420", "#f7f3ec", "#fbfbfb", "#fafafa", "#D4AF37",
              "rgba(31,75,67", "rgba(231,200,115", "rgba(231, 200, 115", "rgba(31, 75, 67" ].freeze
  # CLE: out of scope. E-mails need inline colours and are checked in the mailer tests.
  EXCLUDED = %w[home/cle.html.erb shared/_cle_header.html.erb layouts/mailer.html.erb
                user_mailer/otp_email.html.erb diagnostic_mailer/incomplete_reminder.html.erb].freeze

  test "no view uses a colour of the retired palette" do
    files = Dir[Rails.root.join("app/views/**/*.erb")].reject { |f| EXCLUDED.any? { |e| f.end_with?(e) } }
    files += [ Rails.root.join("app/assets/tailwind/assessment.css").to_s ]
    # Static pages served before Rails boots or for a direct /404 visit.
    files += Dir[Rails.root.join("public/*.html")]

    offenders = files.flat_map do |file|
      File.readlines(file).each_with_index.filter_map do |line, i|
        hit = RETIRED.find { |c| line.downcase.include?(c.downcase) }
        "#{file.sub("#{Rails.root}/", "")}:#{i + 1} (#{hit})" if hit
      end
    end

    assert_empty offenders, "Colours to replace:\n#{offenders.join("\n")}"
  end
end
