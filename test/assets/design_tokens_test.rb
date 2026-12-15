require "test_helper"

class DesignTokensTest < ActiveSupport::TestCase
  CSS = Rails.root.join("app/assets/tailwind/application.css").read

  def block(selector)
    CSS[/^#{Regexp.escape(selector)}\s*\{(.*?)^\}/m, 1] or flunk("block #{selector} not found")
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
    assert ratio >= min, "#{fg} on #{bg} = #{ratio.round(2)}:1, minimum #{min}:1"
  end

  test "the indigo and terracotta palette is in place" do
    t = tokens(":root")
    assert_equal "#b4472f", t["primary"]
    assert_equal "#1e2a5a", t["secondary"]
    assert_equal "#e8a33d", t["highlight"]
    assert_equal "#f7f3ec", t["background"]
  end

  test "text reaches 4.5:1 on its backgrounds" do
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

  test "DISC colours stay visible (3:1) on cards" do
    %w[disc-d disc-i disc-s disc-c].each { |disc| assert_contrast(disc, "card", 3.0) }
  end

  test "on an indigo background the accent colour becomes ochre" do
    assert_match(/--primary:\s*var\(--highlight\)/, block(".surface-dark"))
    assert_match(/--primary-foreground:\s*var\(--secondary\)/, block(".surface-dark"))
  end

  test "Tailwind exposes the new tokens" do
    theme = block("@theme inline")
    %w[highlight highlight-foreground success warning disc-d disc-i disc-s disc-c
       fit-strong fit-strong-bg fit-good fit-good-bg fit-explore fit-explore-bg].each do |name|
      assert_match(/--color-#{name}:\s*var\(--#{name}\)/, theme)
    end
  end

  test "home page mockup colours are tokens that keep text readable" do
    theme = block("@theme inline")
    %w[secondary-950 highlight-100 ink-700 ink-500 sand-50 sand-200].each do |name|
      assert_match(/--color-#{name}:\s*var\(--#{name}\)/, theme)
    end
    assert_contrast("ink-700", "background", 4.5)
    assert_contrast("ink-500", "background", 4.5)
    assert_contrast("secondary", "highlight-100", 4.5)
    assert_contrast("secondary-200", "secondary-950", 4.5)
  end

  test "fit level badges reach 4.5:1" do
    %w[fit-strong fit-good fit-explore].each { |level| assert_contrast(level, "#{level}-bg", 4.5) }
  end

  test "Inter and Space Grotesk fonts are in place" do
    assert_match(/--font-sans:\s*"Inter"/, block(":root"))
    assert_match(/--font-display:\s*"Space Grotesk"/, block(":root"))
    assert_match(/--font-display:\s*var\(--font-display\)/, block("@theme inline"))
    layout = Rails.root.join("app/views/layouts/application.html.erb").read
    assert_includes layout, "family=Inter:wght@400;500;600;700&family=Space+Grotesk:wght@500;600;700"
  end
end
