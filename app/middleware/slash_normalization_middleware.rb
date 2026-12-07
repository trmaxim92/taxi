# Redirects GET/HEAD page URLs without a trailing slash to the canonical
# slash-terminated URL (301): /tarify -> /tarify/.
#
# Requests with a file extension (assets, robots.txt, sitemap.xml) and
# non-page namespaces (admin, auth, form handlers) are left untouched.
class SlashNormalizationMiddleware
  EXCLUDED_PREFIXES = %w[/admin /users /go /leads /select_city /up].freeze

  def initialize(app)
    @app = app
  end

  def call(env)
    request = Rack::Request.new(env)
    path = request.path

    if normalize?(request, path)
      location = "#{path}/"
      location += "?#{request.query_string}" if request.query_string.present?
      return [ 301, { "Location" => location, "Content-Type" => "text/html" }, [ "Redirecting..." ] ]
    end

    @app.call(env)
  end

  private

  def normalize?(request, path)
    return false unless %w[GET HEAD].include?(request.request_method)
    return false if path == "/" || path.end_with?("/")
    return false if File.extname(path).present?
    return false if EXCLUDED_PREFIXES.any? { |prefix| path == prefix || path.start_with?("#{prefix}/") }

    true
  end
end
