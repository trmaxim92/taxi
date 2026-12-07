require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Eda
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    config.time_zone = "Moscow"
    config.i18n.default_locale = :ru
    config.i18n.available_locales = %i[ru en]
    config.middleware.use Rack::Attack
    require_relative "../app/middleware/redirect_middleware"
    require_relative "../app/middleware/slash_normalization_middleware"
    config.middleware.insert_before 0, RedirectMiddleware
    config.middleware.insert_after RedirectMiddleware, SlashNormalizationMiddleware
  end
end

