require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Lantern
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # lib/ holds infrastructure code, all under the Lantern namespace:
    # lib/<area>/<name>.rb defines Lantern::<Area>::<Name>. This replaces
    # `config.autoload_lib`, which would expect a top-level <Area>::<Name>.
    # Add to the ignore list any lib subdirectory that doesn't contain .rb
    # files, or that shouldn't be reloaded or eager loaded.
    Rails.autoloaders.main.push_dir(root.join("lib"), namespace: Lantern)
    Rails.autoloaders.main.ignore(*%w[assets tasks].map { |dir| root.join("lib", dir) })

    # Process Active Storage image variants with libvips. This matches the
    # load_defaults value, but is set explicitly so it stays put. libvips is
    # installed by the Dockerfile, CI, and `brew install vips` locally.
    config.active_storage.variant_processor = :vips

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # Dates and months (e.g. "this month") follow US Eastern time.
    config.time_zone = "Eastern Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
