require "test_helper"

class ApplicationControllerTest < ActiveSupport::TestCase
  def safe(value)
    ApplicationController.new.send(:safe_redirect_path, value)
  end

  test "keeps paths on this site" do
    assert_equal "/diagnostics/new", safe("/diagnostics/new")
    assert_equal "/careers?q=1#top", safe("/careers?q=1#top")
  end

  test "rejects other hosts, full URLs and empty values" do
    [ "//evil.example", "/\\evil.example", "https://evil.example/x", "javascript:alert(1)", "diagnostics", "", nil ].each do |value|
      assert_nil safe(value), "#{value.inspect} should be rejected"
    end
  end
end
