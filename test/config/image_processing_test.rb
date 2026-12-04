require "test_helper"
require "vips"

# Fails fast if libvips or ruby-vips is missing from an environment, instead of
# the first image upload failing in production.
class ImageProcessingConfigTest < ActiveSupport::TestCase
  test "Active Storage processes variants with vips" do
    assert_equal :vips, ActiveStorage.variant_processor
  end

  test "mini_magick is not bundled" do
    assert_not Gem.loaded_specs.key?("mini_magick"), "vips is the only image backend; remove mini_magick from the Gemfile"
  end

  test "libvips can resize an image" do
    Tempfile.create([ "source", ".png" ]) do |source|
      Vips::Image.black(40, 20).write_to_file(source.path)

      result = ImageProcessing::Vips.source(source.path).resize_to_limit(10, 10).call

      assert_equal [ 10, 5 ], Vips::Image.new_from_file(result.path).size
    ensure
      result&.close!
    end
  end
end
